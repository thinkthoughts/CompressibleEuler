"""Model extraction: binding resolution, kernel pairing, reference inlining."""
import re
from . import racket, lean, cparse
from .ir import ParseError, walk

SIDES = {1: [''], 2: ['L', 'R'], 3: ['L', '', 'R']}
LEAN_GROUP = {'State': 'U', 'Parameters': 'P', 'Coordinates': 'C', 'SpatialGradient': 'D'}
C_GROUP = {'_state': 'U', '_parameters': 'P', '_coordinates': 'C', '_gradient': 'D'}

# Pairing table: (kind, spec section, racket key, lean def template, C function template, scheme?)
# Pairing selects WHICH kernels are compared; correspondence is decided by expression content.
KINDS = [
    ('flux', 'physics', 'fluxes', '{d}FluxExprs', '{m}_{d}_flux'),
    ('wavespeed', 'physics', 'wavespeeds', '{d}WaveSpeedExprs', '{m}_{d}_wavespeed'),
    # Lean names these 'eigenvalues of the flux Jacobian'; the specification and C name them wave
    # speeds. Compared Racket->Lean and Lean->C only (Racket->C is the wavespeed row above).
    ('eigenvalues', 'physics', 'wavespeeds', '{d}FluxJacobianEigenExprs', '{m}_{d}_wavespeed'),
    ('diffusive_flux', 'physics', 'diffusive-fluxes', '{d}DiffusiveFluxExprs', '{m}_{d}_diffusive_flux'),
    ('waves', 'scheme', 'waves', '{d}WaveFamilyExprs', '{m}_{s}_{d}_wave_family'),
    ('speeds', 'scheme', 'speeds', '{d}SpeedFamilyExprs', '{m}_{s}_{d}_speed_family'),
    ('left_reconstruction', 'limiter', 'left-reconstruction', '{d}LeftReconstructionExprs', '{m}_{s}_{d}_left_reconstruction'),
    ('right_reconstruction', 'limiter', 'right-reconstruction', '{d}RightReconstructionExprs', '{m}_{s}_{d}_right_reconstruction'),
    ('left_fluctuation', 'scheme', None, '{d}LeftFluctuationExprs', '{m}_{s}_{d}_left_fluctuation'),
    ('right_fluctuation', 'scheme', None, '{d}RightFluctuationExprs', '{m}_{s}_{d}_right_fluctuation'),
]


def unbound(name):
    return ('unbound', name)


def sides_for(params, groupmap):
    """Positional side assignment among same-group parameters."""
    by = {}
    for nm, g in params:
        if g:
            by.setdefault(g, []).append(nm)
    out = {}
    for g, names in by.items():
        if len(names) not in SIDES:
            raise ParseError(f'unsupported parameter arity {g}:{names}')
        for nm, sd in zip(names, SIDES[len(names)]):
            out[nm] = (g, sd)
    return out


def subst(e, f):
    """Bottom-up rewrite; f returns a replacement or None."""
    r = f(e)
    if r is not None:
        return r
    if e[0] in ('num', 'var', 'bvar', 'ref', 'unbound'):
        return e
    return (e[0],) + tuple(subst(x, f) for x in e[1:])


# ---------------------------------------------------------------- Racket
class Spec:
    def __init__(self, text):
        self.defs = racket.load(text)
        self.trace = list(racket.TRACE)
        phys = [v for v in self.defs.values() if 'state' in v]
        if len(phys) != 1:
            raise ParseError('expected one physics definition')
        self.phys = phys[0]
        self.model = str(self.phys['name']).replace('-', '_')
        self.state = [str(s) for s in self.phys['state']]
        self.params = [str(s) for s in self.phys['parameters']]
        self.coords = [str(s) for s in self.phys['coordinates']]
        self.scheme = next(v for v in self.defs.values() if 'waves' in v)
        self.limiter = next(v for v in self.defs.values() if 'left-reconstruction' in v)
        self.scheme_name = str(self.scheme['name']).replace('-', '_')
        self.limiter_name = str(self.limiter['name']).replace('-', '_')

    def resolve(self, e):
        def f(n):
            if n[0] != 'var':
                return None
            v = n[1]
            for grp, names in (('P', self.params), ('U', self.state), ('C', self.coords)):
                if v in names:
                    return ('bvar', grp, '', v)
                for sd in ('L', 'R'):
                    if v.endswith('_' + sd) and v[:-2] in names:
                        return ('bvar', grp, sd, v[:-2])
            return unbound(v)
        return subst(e, f)

    def section(self, which):
        return {'physics': self.phys, 'scheme': self.scheme, 'limiter': self.limiter}[which]

    def components(self, which, key, d_index):
        """{index path: IR} for direction d_index of a spec section."""
        val = self.section(which)[key][d_index]
        out = {}

        def rec(v, path):
            if isinstance(v, list) and v and isinstance(v[0], list) and key in ('waves',):
                for i, x in enumerate(v):
                    rec(x, path + (i,))
            elif isinstance(v, list) and not (v and isinstance(v[0], racket.Sym) and not isinstance(v[0], racket.Num)
                                               and str(v[0]) in racket.OPS.keys() | racket.UN.keys() | {'and'}):
                for i, x in enumerate(v):
                    notes = set()
                    out[path + (i,)] = (self.resolve(racket.to_ir(x, notes)), sorted(notes))
            else:
                notes = set()
                out[path] = (self.resolve(racket.to_ir(v, notes)), sorted(notes))
        rec(val, ())
        return out

    def assumptions(self, key):
        notes = set()
        irs = [self.resolve(racket.to_ir(x, notes)) for x in self.phys[key]]
        if not irs:
            return None
        acc = irs[0]
        for a in irs[1:]:
            acc = ('and', acc, a)
        return acc


# ---------------------------------------------------------------- Lean
class LeanModel:
    def __init__(self, text, model):
        self.f = lean.parse_file(text)
        self.model = model

    def struct_fields(self, ns, ty):
        for key in (f'{ns}.{ty}', f'{self.model}.{ty}'):
            if key in self.f['structures']:
                return [n for n, _ in self.f['structures'][key]]
        return None

    def find(self, ns, name):
        for key in (f'{ns}.{name}', f'{self.model}.{name}'):
            if key in self.f['defs']:
                return key, self.f['defs'][key]
        return None, None

    def kernel(self, ns, name, depth=0):
        """Canonical outputs {index path: IR} of a definition, references inlined."""
        key, d = self.find(ns, name)
        if d is None:
            return None
        pg = [(nm, LEAN_GROUP.get(ty)) for nm, ty in d['params']]
        side = sides_for(pg, LEAN_GROUP)
        fields_of = {LEAN_GROUP[ty]: self.struct_fields(d['ns'], ty) for _, ty in d['params'] if ty in LEAN_GROUP}

        def proj(text):
            if '.' not in text:
                return None
            obj, fld = text.split('.', 1)
            if obj not in side:
                return None
            g, sd = side[obj]
            if fields_of.get(g) is not None and fld not in fields_of[g]:
                return unbound(text)
            return ('bvar', g, sd, fld)

        lets = {}
        for v, e in d['lets'].items():
            r = proj(e[1]) if e[0] == 'var' else None
            if r is None:
                raise ParseError(f'unsupported let {v} in {name}')
            lets[v] = r

        def f(n):
            if n[0] == 'var':
                return lets.get(n[1]) or proj(n[1]) or unbound(n[1])
            if n[0] == 'ref':
                if depth > 3:
                    raise ParseError('reference depth')
                callee_key, callee = self.find(d['ns'], n[1])
                if callee is None:
                    return unbound(n[1])
                if len(n[2]) != len(callee['params']):
                    raise ParseError(f'arity mismatch calling {n[1]}')
                remap = {}
                cside = sides_for([(nm, LEAN_GROUP.get(ty)) for nm, ty in callee['params']], LEAN_GROUP)
                for (cp, _), arg in zip(callee['params'], n[2]):
                    if arg not in side or cp not in cside:
                        raise ParseError(f'unsupported argument {arg}')
                    remap[cside[cp]] = side[arg]
                sub = self.kernel(callee['ns'], n[1], depth + 1)
                ipath = self.index_path(callee, n[3])
                body = sub['outputs'].get(ipath)
                if body is None:
                    return unbound(f'{n[1]}.{".".join(n[3])}')
                return subst(body, lambda m: ('bvar',) + remap.get((m[1], m[2]), (m[1], m[2])) + (m[3],) if m[0] == 'bvar' else None)
            return None

        outs = {}
        for path, e in d['outputs'].items():
            if path == '__order__':
                continue
            outs[self.index_path(d, path)] = subst(e, f)
        return {'key': key, 'outputs': outs, 'notes': d['notes'], 'params': d['params'],
                'names': {self.index_path(d, p): '.'.join(p) for p in d['outputs'] if p != '__order__'}}

    def index_path(self, d, path):
        ty = d['ret']
        idx = []
        for name in path:
            fields = self.f['structures'].get(f"{d['ns']}.{ty}") or self.f['structures'].get(f"{self.model}.{ty}")
            if fields is None:
                raise ParseError(f'unknown structure {ty}')
            names = [n for n, _ in fields]
            if name not in names:
                raise ParseError(f'{name} not a field of {ty}')
            i = names.index(name)
            idx.append(i); ty = fields[i][1]
        return tuple(idx)


# ---------------------------------------------------------------- C
class CModel:
    def __init__(self, text, model):
        self.f = cparse.parse_file(text)
        self.model = model

    def group(self, ty):
        for suf, g in C_GROUP.items():
            if ty.endswith(suf) and ty.startswith(self.model):
                return g
        return None

    def kernel(self, name, depth=0):
        fn = self.f['functions'].get(name)
        if fn is None:
            return None
        pg = [(nm, self.group(ty)) for nm, ty in fn['params']]
        side = sides_for(pg, C_GROUP)
        outp = [(nm, ty) for nm, ty in fn['params'] if self.group(ty) is None]
        fields_of = {self.group(ty): [n for _, n in self.f['structs'].get(ty, [])] for _, ty in fn['params'] if self.group(ty)}

        def proj(text):
            if '->' not in text:
                return None
            obj, fld = text.split('->', 1)
            if obj not in side:
                return None
            g, sd = side[obj]
            if fld not in fields_of.get(g, []):
                return unbound(text)
            return ('bvar', g, sd, fld)

        doubles = {}
        for v, e in fn['doubles'].items():
            r = proj(e[1]) if e[0] == 'var' else None
            if r is None:
                raise ParseError(f'unsupported local double {v} in {name}')
            doubles[v] = r
        # locals filled by calls
        filled = {}
        for callee, args in fn['calls']:
            if not args or not args[-1].startswith('&'):
                raise ParseError(f'unsupported call {callee}')
            local = args[-1][1:]
            cfn = self.f['functions'][callee]
            cside = sides_for([(nm, self.group(ty)) for nm, ty in cfn['params']], C_GROUP)
            remap = {}
            for (cp, _), arg in zip(cfn['params'][:-1], args[:-1]):
                if arg not in side:
                    raise ParseError(f'unsupported argument {arg}')
                remap[cside[cp]] = side[arg]
            sub = self.kernel(callee, depth + 1)
            filled[local] = (sub, remap, cfn)

        def f(n):
            if n[0] != 'var':
                return None
            t = n[1]
            if t in doubles:
                return doubles[t]
            r = proj(t)
            if r:
                return r
            head = t.split('.')[0]
            if head in filled:
                sub, remap, cfn = filled[head]
                ipath = self.index_path(cfn, tuple(t.split('.')[1:]))
                body = sub['outputs'].get(ipath)
                if body is None:
                    return unbound(t)
                return subst(body, lambda m: ('bvar',) + remap.get((m[1], m[2]), (m[1], m[2])) + (m[3],) if m[0] == 'bvar' else None)
            return unbound(t)

        outs, names = {}, {}
        if outp:
            oname, oty = outp[-1]
            for lhs, e in fn['assign'].items():
                if not lhs.startswith(oname + '->'):
                    raise ParseError(f'assignment to {lhs} in {name}')
                path = tuple(lhs[len(oname) + 2:].split('.'))
                ip = self.index_path(fn, path)
                outs[ip] = subst(e, f); names[ip] = '.'.join(path)
        ret = subst(fn['returns'], f) if fn['returns'] is not None and fn['ret'] == 'bool' else None
        return {'key': name, 'outputs': outs, 'names': names, 'returns': ret, 'params': fn['params']}

    def index_path(self, fn, path):
        oty = [ty for nm, ty in fn['params'] if self.group(ty) is None][-1]
        idx = []; ty = oty
        for name in path:
            fields = self.f['structs'].get(ty)
            if fields is None:
                raise ParseError(f'unknown C struct {ty}')
            names = [n for _, n in fields]
            if name not in names:
                raise ParseError(f'{name} not a field of {ty}')
            i = names.index(name); idx.append(i); ty = fields[i][0]
        return tuple(idx)
