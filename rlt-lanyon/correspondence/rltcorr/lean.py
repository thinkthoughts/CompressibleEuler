"""Parser for the subset of Lean 4 used by the published definitions.

Handles: structure declarations (field order), `noncomputable def` with explicit
binders, `let v := X.f` projections, anonymous-constructor structure literals
`{ f := e ... }`, arithmetic expressions over Real with `+ - * /`, prefix `-`,
`max`, `min`, `abs`, `Real.sqrt`, numeric literals, `(a / b : Real)` ascriptions,
and references `(D args).f.g` to other definitions. Theorem binders are recorded
(name and hypothesis text) so that hypotheses can be inventoried.
Precedence follows Lean 4 core: prefix `-` (75) > `*` `/` (70) > `+` `-` (65),
binary operators left-associative, application tightest.
"""
import re
from fractions import Fraction
from .ir import ParseError, num_from_token

TOKEN = re.compile(r"\s*(?:(?P<num>\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)|(?P<id>[A-Za-z_][A-Za-z0-9_']*(?:\.[A-Za-z_][A-Za-z0-9_']*)*)|(?P<op>:=|[(){}:+\-*/.,≠≥≤<>=∧∨∃])|(?P<bad>\S))")
FUNS = {'max': ('max', 2), 'min': ('min', 2), 'abs': ('abs', 1), 'Real.sqrt': ('sqrt', 1)}
TOPLEVEL = re.compile(r'^(noncomputable def|def|theorem|lemma|structure|namespace|end|open|set_option|import|example|instance|abbrev)\b')


def tokenize(s):
    s = re.sub(r'/-.*?-/', ' ', s, flags=re.S)
    s = re.sub(r'--[^\n]*', ' ', s)
    out, i = [], 0
    while i < len(s):
        m = TOKEN.match(s, i)
        if not m or m.end() == i:
            break
        if m.group('bad'):
            raise ParseError(f'unexpected Lean character {m.group("bad")!r}')
        i = m.end()
        for k in ('num', 'id', 'op'):
            if m.group(k) is not None:
                out.append((k, m.group(k)))
    return out


class P:
    def __init__(self, toks, notes):
        self.t, self.i, self.notes = toks, 0, notes

    def peek(self, k=0):
        j = self.i + k
        return self.t[j] if j < len(self.t) else (None, None)

    def take(self, val=None):
        tok = self.peek()
        if val is not None and tok[1] != val:
            raise ParseError(f'expected {val!r}, found {tok[1]!r}')
        self.i += 1
        return tok

    def at_field(self):
        return self.peek()[0] == 'id' and self.peek(1)[1] == ':='

    # expressions -------------------------------------------------------
    def expr(self):
        a = self.term()
        while self.peek()[1] in ('+', '-') and not self.at_field():
            op = self.take()[1]
            a = ('add' if op == '+' else 'sub', a, self.term())
        return a

    def term(self):
        a = self.unary()
        while self.peek()[1] in ('*', '/'):
            op = self.take()[1]
            a = ('mul' if op == '*' else 'div', a, self.unary())
        return a

    def unary(self):
        if self.peek()[1] == '-':
            self.take()
            return ('neg', self.unary())
        return self.app()

    def app(self):
        k, v = self.peek()
        if k == 'id' and v in FUNS:
            self.take()
            op, ar = FUNS[v]
            args = [self.atom() for _ in range(ar)]
            return (op, *args)
        if (k == 'id' and '.' not in v and v != 'let' and self.peek(1)[0] == 'id' and self.peek(1)[1] != 'let'
                and self.peek(2)[1] != ':='):
            # reference application D a b c (arguments are identifiers)
            self.take(); args = []
            while (self.peek()[0] == 'id' and self.peek(1)[1] != ':=' and self.peek()[1] not in FUNS
                   and self.peek()[1] != 'let'):
                args.append(self.take()[1])
            return ('ref', v, tuple(args), ())
        return self.atom()

    def atom(self):
        k, v = self.peek()
        if k == 'num':
            self.take(); return num_from_token(v)
        if k == 'id':
            self.take(); return ('var', v)
        if v == '(':
            self.take()
            e = self.expr()
            if self.peek()[1] == ':':
                self.take()
                ty = []
                while self.peek()[1] != ')':
                    ty.append(self.take()[1])
                if ty != ['Real']:
                    raise ParseError(f'unsupported ascription {ty}')
                if e[0] == 'div' and e[1][0] == 'num' and e[2][0] == 'num' and e[1][2] == 'int' and e[2][2] == 'int':
                    e = ('num', e[1][1] / e[2][1], 'ratio')
                    self.notes.add('N2')
            self.take(')')
            if self.peek()[1] == '.' and e[0] == 'ref':
                self.take('.')
                path = tuple(self.take()[1].split('.'))
                e = ('ref', e[1], e[2], path)
            return e
        raise ParseError(f'unexpected Lean token {v!r}')

    # structure literal ---------------------------------------------------
    def value(self, path, out):
        if self.peek()[1] == '{':
            self.take('{')
            order = []
            while self.peek()[1] != '}':
                name = self.take()[1]
                self.take(':=')
                order.append(name)
                self.value(path + (name,), out)
            self.take('}')
            out.setdefault('__order__', {})[path] = order
        else:
            out[path] = self.expr()


def segments(text):
    """Split a Lean file into (namespace, header line, text) top-level segments."""
    lines = text.split('\n')
    segs, cur, ns = [], None, []
    for ln in lines:
        m = TOPLEVEL.match(ln)
        if m:
            kw = m.group(1)
            if cur:
                segs.append(cur)
            cur = None
            if kw == 'namespace':
                ns.append(ln.split()[1])
            elif kw == 'end':
                if ns:
                    ns.pop()
            elif kw in ('noncomputable def', 'def', 'theorem', 'lemma', 'structure'):
                cur = ['.'.join(ns), kw, [ln]]
        elif cur:
            cur[2].append(ln)
    if cur:
        segs.append(cur)
    return [(a, b, '\n'.join(c)) for a, b, c in segs]


BINDER = re.compile(r'\(([A-Za-z_][A-Za-z0-9_ ]*?)\s*:\s*([A-Za-z_][A-Za-z0-9_.]*)\)')


def parse_file(text):
    """Return {'structures': {ns.name: [fields]}, 'defs': {ns.name: def}, 'theorems': [...]}."""
    out = {'structures': {}, 'defs': {}, 'theorems': []}
    for ns, kw, seg in segments(text):
        if kw == 'structure':
            name = seg.split()[1]
            fields = re.findall(r'^\s+([A-Za-z_][A-Za-z0-9_]*)\s*:\s*([A-Za-z0-9_.]+)\s*$', seg, re.M)
            out['structures'][f'{ns}.{name}'] = fields
        elif kw in ('noncomputable def', 'def'):
            head, _, body = seg.partition(':=\n')
            if not body:
                head, _, body = seg.partition(':=')
            m = re.match(r'(?:noncomputable )?def\s+(\S+)(.*)', head, re.S)
            name, rest = m.group(1), m.group(2)
            sig, _, ret = rest.rpartition(':')
            params = []
            for names, ty in BINDER.findall(sig):
                for nm in names.split():
                    params.append((nm, ty))
            notes = set()
            toks = tokenize(body)
            p = P(toks, notes)
            lets = {}
            while p.peek()[1] == 'let':
                p.take('let'); v = p.take()[1]; p.take(':=')
                lets[v] = p.expr()
            outputs = {}
            p.value((), outputs)
            if p.i != len(toks):
                raise ParseError(f'trailing tokens in {name}: {toks[p.i:p.i+5]}')
            out['defs'][f'{ns}.{name}'] = {'name': name, 'ns': ns, 'params': params, 'ret': ret.strip(),
                                           'lets': lets, 'outputs': outputs, 'notes': sorted(notes)}
        else:
            m = re.match(r'(?:theorem|lemma)\s+(\S+)', seg)
            sig = seg.split(':= by')[0]
            hyps = re.findall(r'\((\w+)\s*:\s*\(', sig)
            out['theorems'].append({'name': f'{ns}.{m.group(1)}', 'hypotheses': hyps,
                                    'binders': [b[0] for b in BINDER.findall(sig)]})
    return out
