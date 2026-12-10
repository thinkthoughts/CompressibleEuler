"""Parser for the subset of C11 used by the published kernels.

Handles: `typedef struct { T f; ... } name;` (field order), `static inline` function
definitions with pointer parameters, and straight-line bodies made of
`double v = e;`, struct-local declarations, calls `f(args, &local);`,
assignments `p->a.b = e;` / `l.a = e;`, and `return e;`. Expressions follow ISO C
precedence and left associativity: unary `-` `!` > `*` `/` > `+` `-` > relational
> equality > `&&` > `||`; calls to `sqrt`, `fabs`, `fmax`, `fmin`.
"""
import re
from .ir import ParseError, num_from_token

TOKEN = re.compile(r"\s*(?:(?P<num>(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?)|(?P<id>[A-Za-z_][A-Za-z0-9_]*)|(?P<op>->|&&|\|\||<=|>=|==|!=|[(){};,=*/+\-<>.!&\[\]])|(?P<bad>\S))")
FUNS = {'sqrt': ('sqrt', 1), 'fabs': ('abs', 1), 'fmax': ('max', 2), 'fmin': ('min', 2)}


def tokenize(s):
    s = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S)
    s = re.sub(r'//[^\n]*', ' ', s)
    s = re.sub(r'^\s*#[^\n]*', ' ', s, flags=re.M)
    out, i = [], 0
    while i < len(s):
        m = TOKEN.match(s, i)
        if not m or m.end() == i:
            break
        if m.group('bad'):
            raise ParseError(f'unexpected C character {m.group("bad")!r}')
        i = m.end()
        for k in ('num', 'id', 'op'):
            if m.group(k) is not None:
                out.append((k, m.group(k)))
    return out


class P:
    def __init__(self, toks):
        self.t, self.i = toks, 0

    def peek(self, k=0):
        j = self.i + k
        return self.t[j] if j < len(self.t) else (None, None)

    def take(self, val=None):
        tok = self.peek()
        if val is not None and tok[1] != val:
            raise ParseError(f'expected {val!r}, found {tok[1]!r} at token {self.i}')
        self.i += 1
        return tok

    def expr(self):
        return self.lor()

    def lor(self):
        a = self.land()
        if self.peek()[1] == '||':
            raise ParseError('|| unsupported')
        return a

    def land(self):
        a = self.rel()
        while self.peek()[1] == '&&':
            self.take(); a = ('and', a, self.rel())
        return a

    def rel(self):
        a = self.add()
        while self.peek()[1] in ('<', '>', '<=', '>='):
            op = {'<': 'lt', '>': 'gt', '<=': 'le', '>=': 'ge'}[self.take()[1]]
            a = (op, a, self.add())
        return a

    def add(self):
        a = self.mul()
        while self.peek()[1] in ('+', '-'):
            op = self.take()[1]
            a = ('add' if op == '+' else 'sub', a, self.mul())
        return a

    def mul(self):
        a = self.unary()
        while self.peek()[1] in ('*', '/'):
            op = self.take()[1]
            a = ('mul' if op == '*' else 'div', a, self.unary())
        return a

    def unary(self):
        if self.peek()[1] == '-':
            self.take(); return ('neg', self.unary())
        if self.peek()[1] == '!':
            raise ParseError('! unsupported')
        return self.postfix()

    def postfix(self):
        k, v = self.peek()
        if k == 'num':
            self.take(); return num_from_token(v)
        if k == 'id' and v in FUNS and self.peek(1)[1] == '(':
            self.take(); self.take('(')
            op, ar = FUNS[v]
            args = [self.expr()]
            while self.peek()[1] == ',':
                self.take(); args.append(self.expr())
            self.take(')')
            if len(args) != ar:
                raise ParseError(f'{v} arity')
            return (op, *args)
        if k == 'id':
            self.take()
            name = v
            while self.peek()[1] in ('.', '->'):
                sep = self.take()[1]
                name += sep + self.take()[1]
            return ('var', name)
        if v == '(':
            self.take(); e = self.expr(); self.take(')'); return e
        raise ParseError(f'unexpected C token {v!r}')


def split_functions(text):
    """Yield (return type, name, params text, body text) for each function definition."""
    for m in re.finditer(r'(?:static\s+inline\s+)?\b(void|bool|int|double|[A-Za-z_][A-Za-z0-9_]*)\s*\n?\s*([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*)\)\s*\{', text):
        if m.group(2) in ('if', 'while', 'for', 'switch'):
            continue
        start = m.end(); depth = 1; j = start
        while depth:
            c = text[j]
            depth += (c == '{') - (c == '}'); j += 1
        yield m.group(1), m.group(2), m.group(3), text[start:j - 1]


def parse_file(text):
    out = {'structs': {}, 'functions': {}}
    for m in re.finditer(r'typedef struct \{(.*?)\}\s*([A-Za-z_][A-Za-z0-9_]*)\s*;', text, re.S):
        fields = re.findall(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s+\*?([A-Za-z_][A-Za-z0-9_]*)\s*;', m.group(1), re.M)
        out['structs'][m.group(2)] = fields
    for ret, name, params, body in split_functions(text):
        plist = []
        for prm in [x.strip() for x in params.split(',') if x.strip()]:
            pm = re.match(r'(?:const\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*\*\s*([A-Za-z_][A-Za-z0-9_]*)$', prm)
            if pm:
                plist.append((pm.group(2), pm.group(1)))
            else:
                plist.append((prm.split()[-1], 'value'))
        fn = {'name': name, 'ret': ret, 'params': plist, 'doubles': {}, 'locals': {}, 'calls': [],
              'assign': {}, 'returns': None, 'unsupported': []}
        toks = tokenize(body)
        p = P(toks)
        while p.peek()[1] is not None:
            k, v = p.peek()
            if v == 'double':
                p.take(); var = p.take()[1]; p.take('='); fn['doubles'][var] = p.expr(); p.take(';')
            elif v == 'return':
                p.take(); fn['returns'] = p.expr(); p.take(';')
            elif k == 'id' and p.peek(1)[0] == 'id' and p.peek(2)[1] == ';':
                fn['locals'][p.peek(1)[1]] = v; p.i += 3
            elif k == 'id' and p.peek(1)[1] == '(':
                callee = p.take()[1]; p.take('(')
                args = []
                while p.peek()[1] != ')':
                    a = ''
                    while p.peek()[1] not in (',', ')'):
                        a += p.take()[1]
                    args.append(a)
                    if p.peek()[1] == ',':
                        p.take()
                p.take(')'); p.take(';')
                fn['calls'].append((callee, tuple(args)))
            elif k == 'id':
                lhs = p.take()[1]
                while p.peek()[1] in ('.', '->'):
                    lhs += p.take()[1] + p.take()[1]
                if p.peek()[1] != '=':
                    fn['unsupported'].append(lhs)
                    while p.peek()[1] != ';':
                        p.take()
                    p.take(';'); continue
                p.take('=')
                if p.peek()[0] == 'id' and p.peek(1)[1] == ';' and p.peek()[1] not in FUNS:
                    fn['assign'][lhs] = ('var', p.take()[1]); p.take(';')
                else:
                    fn['assign'][lhs] = p.expr(); p.take(';')
            else:
                raise ParseError(f'unsupported C statement starting {v!r} in {name}')
        out['functions'][name] = fn
    return out
