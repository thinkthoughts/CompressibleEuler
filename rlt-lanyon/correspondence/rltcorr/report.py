"""Build the machine-readable correspondence report for one model."""
import hashlib
from . import model as M
from .compare import classify, hazards
from .ir import show, size, normalized, walk
from .compare import walk_any

DIRS = ['x', 'y', 'z']

RULES = {
    'N0': 'Parse each language by its own grammar and precedence (Racket: subset evaluator; Lean 4: prefix - > * / > + -, left-assoc; C11: ISO precedence, left-assoc).',
    'N1': 'Binding resolution: every identifier is resolved through its binding chain to (group, side, field). Racket: declared state/parameters/coordinates plus the _L/_R suffix convention (assumption A1). Lean: let v := X.f with X a binder of type State/Parameters/Coordinates; sides assigned by binder position. C: double v = X->f with X a pointer parameter; sides by parameter position. Fields are checked against the declared structures. Racket let/unquote and Lean/C references to other kernels are inlined by substitution.',
    'N2': 'Literal normalization: numeric literals compared by exact rational value of their source spelling; Lean (a / b : Real) with integer a, b read as the rational a/b. Literal class changes are recorded per comparison.',
    'N3': 'Operator vocabulary: Racket + - * / sqrt abs max min > ; Lean + - * / Real.sqrt abs max min ; C + - * / sqrt fabs fmax fmin > && map to one IR operator each. Mapping is by name; numeric semantics are reported separately and never inferred from the mapping.',
    'N4': 'Racket n-ary arithmetic folded left into binary nodes (records when it fires).',
}
EXCLUDED = ['commutativity', 'associativity', 'distributivity', 'constant folding beyond N2', 'algebraic simplification of any kind']


def sha(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def comp(a_name, a, b_name, b, item, idx, extra=None):
    r = classify(a, b)
    rec = {'item': item, 'component': list(idx), 'pair': f'{a_name}->{b_name}', **r}
    if r['status'] == 'PASS':
        rec['ir_size'] = size(a)
    if extra:
        rec.update(extra)
    return rec


def contains(hay, needle):
    return any(m == needle for m in walk_any(hay))


def build(model_name, rkt_path, lean_path, c_path, label=None):
    spec = M.Spec(open(rkt_path).read())
    L = M.LeanModel(open(lean_path).read(), spec.model)
    C = M.CModel(open(c_path).read(), spec.model)
    model = spec.model
    res = {'model': model_name, 'label': label or model_name,
           'sources': {'racket': {'path': rkt_path, 'sha256': sha(rkt_path)},
                       'lean': {'path': lean_path, 'sha256': sha(lean_path)},
                       'c': {'path': c_path, 'sha256': sha(c_path)}},
           'declarations': [], 'comparisons': [], 'semantics': [], 'validity': {}, 'pressure': [],
           'unmatched': {}, 'errors': []}
    if model != model_name:
        res['errors'].append(f'specification name {model} differs from file model {model_name}')

    # declarations: ordered field lists
    for grp, rk, lty, cty in (('state', spec.state, 'State', f'{model}_state'),
                              ('parameters', spec.params, 'Parameters', f'{model}_parameters'),
                              ('coordinates', spec.coords, 'Coordinates', f'{model}_coordinates')):
        lf = L.struct_fields(model, lty)
        cf = [n for _, n in C.f['structs'].get(cty, [])]
        lt = sorted({t for _, t in L.f['structures'].get(f'{model}.{lty}', [])})
        ct = sorted({t for t, _ in C.f['structs'].get(cty, [])})
        st = 'PASS' if rk == lf == cf else 'FAIL'
        res['declarations'].append({'item': grp, 'racket': rk, 'lean': lf, 'c': cf, 'lean_types': lt,
                                    'c_types': ct, 'status': st})

    dims = len(spec.coords)
    store = {}
    used_lean, used_c = set(), set()
    for kind, section, rkey, ltmpl, ctmpl in M.KINDS:
        scheme = spec.limiter_name if section == 'limiter' else spec.scheme_name
        ns = model if section == 'physics' else f'{model}_{scheme}'
        for di in range(dims):
            d = DIRS[di]
            item = f'{kind}[{d}]'
            lname = ltmpl.format(d=d)
            cname = ctmpl.format(m=model, s=scheme, d=d)
            try:
                lk = L.kernel(ns, lname)
            except Exception as ex:   # noqa: BLE001  record, do not hide
                lk = None; res['errors'].append(f'lean {ns}.{lname}: {ex}')
            try:
                ck = C.kernel(cname)
            except Exception as ex:   # noqa: BLE001
                ck = None; res['errors'].append(f'c {cname}: {ex}')
            if lk:
                used_lean.add(lk['key'])
            if ck:
                used_c.add(cname)
            rk = None
            if rkey is not None:
                try:
                    rk = spec.components(section, rkey, di)
                except Exception as ex:   # noqa: BLE001
                    res['errors'].append(f'racket {rkey}[{d}]: {ex}')
            idxs = set()
            for k in (rk or {}, (lk or {}).get('outputs', {}), (ck or {}).get('outputs', {})):
                idxs |= set(k)
            for idx in sorted(idxs):
                r_ir = rk[idx][0] if rk and idx in rk else None
                l_ir = lk['outputs'].get(idx) if lk else None
                c_ir = ck['outputs'].get(idx) if ck else None
                store[(item, idx)] = (r_ir, l_ir, c_ir)
                names = {'lean_field': (lk or {}).get('names', {}).get(idx), 'c_field': (ck or {}).get('names', {}).get(idx)}
                if rkey is not None:
                    rnotes = rk[idx][1] if rk and idx in rk else []
                    for other, o_ir in (('lean', l_ir), ('c', c_ir)):
                        rec = comp('racket', r_ir, other, o_ir, item, idx, names)
                        if 'rules' in rec and rnotes:
                            rec['rules'] = sorted(set(rec['rules']) | set(rnotes))
                        res['comparisons'].append(rec)
                res['comparisons'].append(comp('lean', l_ir, 'c', c_ir, item, idx, names))
                ref = c_ir if c_ir is not None else l_ir
                if ref is not None and l_ir is not None and c_ir is not None and normalized(l_ir) == normalized(c_ir):
                    res['semantics'].append({'item': item, 'component': list(idx), 'hazards': hazards(ref),
                                             'symbolic': 'PASS', 'ieee754_equivalence': 'OPEN'})

    # validity predicates
    for key, cfn in (('state-assumptions', f'{model}_state_valid'), ('parameters-assumptions', f'{model}_parameters_valid')):
        r_ir = spec.assumptions(key)
        ck = C.kernel(cfn)
        used_c.add(cfn)
        c_ir = ck['returns'] if ck else None
        rec = comp('racket', r_ir, 'c', c_ir, key, ())
        res['comparisons'].append(rec)
        res['comparisons'].append({'item': key, 'component': [], 'pair': 'racket->lean', 'class': 'MISSING', 'status': 'OPEN',
                                   'note': 'no Lean definition or theorem hypothesis carries this condition'})
        res['validity'][key] = {'racket': show(r_ir) if r_ir else None, 'c': show(c_ir) if c_ir else None}
    res['validity']['lean_theorem_hypotheses'] = {t['name']: t['hypotheses'] for t in L.f['theorems'] if t['hypotheses']}
    res['validity']['lean_theorems'] = len(L.f['theorems'])

    # named pressure templates (named only in Racket; inlined in Lean and C)
    from . import racket as RK
    seen = set()
    for name, val in spec.trace:
        if name not in ('p', 'p_L', 'p_R') or not isinstance(val, list):
            continue
        p_ir = normalized(spec.resolve(RK.to_ir(val, set())))
        if show(p_ir) in seen:
            continue
        seen.add(show(p_ir))
        uses = [(it, idx) for (it, idx), (r_ir, _, _) in store.items() if r_ir is not None and contains(normalized(r_ir), p_ir)]
        ok_l = all(store[u][1] is not None and contains(normalized(store[u][1]), p_ir) for u in uses)
        ok_c = all(store[u][2] is not None and contains(normalized(store[u][2]), p_ir) for u in uses)
        res['pressure'].append({'binding': name, 'ir': show(p_ir), 'racket_components_using': len(uses),
                                'present_in_lean_counterparts': ok_l, 'present_in_c_counterparts': ok_c,
                                'status': 'PASS' if uses and ok_l and ok_c else 'OPEN'})

    # unmatched inventory
    lean_defs = set(L.f['defs'])
    agg = {k for k, d in L.f['defs'].items() if all(isinstance(v, tuple) and v[0] == 'ref' for p, v in d['outputs'].items() if p != '__order__')}
    res['unmatched']['lean_only'] = sorted(lean_defs - used_lean - agg)
    res['unmatched']['lean_aggregators'] = sorted(agg)
    cf = set(C.f['functions'])
    res['unmatched']['c_only'] = sorted(cf - used_c)
    res['summary'] = summarize(res)
    return res


def summarize(res):
    s = {}
    for c in res['comparisons']:
        k = (c['pair'], c['status'])
        s[f'{k[0]}:{k[1]}'] = s.get(f'{k[0]}:{k[1]}', 0) + 1
    s['declarations'] = {d['item']: d['status'] for d in res['declarations']}
    s['errors'] = len(res['errors'])
    s['fail'] = sum(1 for c in res['comparisons'] if c['status'] == 'FAIL') + sum(1 for d in res['declarations'] if d['status'] == 'FAIL') + len(res['errors'])
    return s
