"""Reader and subset evaluator for the published Racket specifications.

The specifications are data built with #lang racket forms. This module implements
exactly the forms they use -- define, hash, list, let, quote, quasiquote/unquote,
symbols, numbers, strings -- with Racket's evaluation rules for those forms, and
rejects anything else. Evaluation yields the same s-expression values that Racket
would compute; quasiquoted expression templates are then converted to IR.
"""
from .ir import ParseError, num_from_token


class Sym(str):
    pass


class Num(str):
    pass


class Str(str):
    pass


def tokenize(text):
    toks, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c in ' \t\r\n':
            i += 1
        elif c == ';':
            while i < n and text[i] != '\n':
                i += 1
        elif text.startswith('#lang', i):
            while i < n and text[i] != '\n':
                i += 1
        elif c in '()[]':
            toks.append('(' if c in '([' else ')'); i += 1
        elif c in "'`,":
            toks.append(c); i += 1
        elif c == '"':
            j = text.index('"', i + 1)
            toks.append(Str(text[i + 1:j])); i = j + 1
        else:
            j = i
            while j < n and text[j] not in ' \t\r\n()[];"\'`,':
                j += 1
            tok = text[i:j]
            try:
                float(tok)
                toks.append(Num(tok))
            except ValueError:
                toks.append(Sym(tok))
            i = j
    return toks


QUOTES = {"'": 'quote', '`': 'quasiquote', ',': 'unquote'}


def read_all(text):
    toks = tokenize(text)
    pos = 0

    def read():
        nonlocal pos
        if pos >= len(toks):
            raise ParseError('unexpected end of Racket input')
        t = toks[pos]; pos += 1
        if isinstance(t, Str):
            return t
        if t == '(':
            out = []
            while True:
                if pos >= len(toks):
                    raise ParseError('unclosed list')
                if toks[pos] == ')':
                    pos += 1
                    return out
                out.append(read())
        if t == ')':
            raise ParseError('unexpected )')
        if t in QUOTES and not isinstance(t, (Sym, Num)) or (isinstance(t, Sym) and t in QUOTES):
            return [Sym(QUOTES[t]), read()]
        return t
    forms = []
    while pos < len(toks):
        forms.append(read())
    return forms


TRACE = []   # (name, value) of every let binding evaluated, in order


def _qq(d, env):
    if isinstance(d, list):
        if d and d[0] == 'unquote':
            return evaluate(d[1], env)
        return [_qq(x, env) for x in d]
    return d


def evaluate(e, env):
    if isinstance(e, Str) or isinstance(e, Num):
        return e
    if isinstance(e, Sym):
        if e in env:
            return env[e]
        raise ParseError(f'unbound Racket identifier {e}')
    if not isinstance(e, list) or not e:
        raise ParseError(f'unsupported Racket form {e!r}')
    head = e[0]
    if head == 'quote':
        return e[1]
    if head == 'quasiquote':
        return _qq(e[1], env)
    if head == 'list':
        return [evaluate(x, env) for x in e[1:]]
    if head == 'hash':
        args = [evaluate(x, env) for x in e[1:]]
        if len(args) % 2:
            raise ParseError('hash needs key/value pairs')
        return {str(args[i]): args[i + 1] for i in range(0, len(args), 2)}
    if head == 'let':
        new = dict(env)
        for b in e[1]:
            new[b[0]] = evaluate(b[1], env)   # let (not let*): bindings see the outer env
            TRACE.append((str(b[0]), new[b[0]]))
        val = None
        for body in e[2:]:
            val = evaluate(body, new)
        return val
    raise ParseError(f'unsupported Racket form head {head}')


def load(text):
    """Return {defined name: value} for all top-level defines."""
    out = {}
    TRACE.clear()
    for f in read_all(text):
        if isinstance(f, list) and f and f[0] == 'define':
            out[str(f[1])] = evaluate(f[2], {})
        else:
            raise ParseError(f'unsupported top-level form {f!r}')
    return out


OPS = {'+': 'add', '-': 'sub', '*': 'mul', '/': 'div', 'max': 'max', 'min': 'min',
       '>': 'gt', '>=': 'ge', '<': 'lt', '<=': 'le'}
UN = {'sqrt': 'sqrt', 'abs': 'abs'}


def to_ir(d, notes):
    """Convert an evaluated s-expression datum to IR. `notes` collects rule firings."""
    if isinstance(d, Num):
        return num_from_token(d)
    if isinstance(d, Sym):
        return ('var', str(d))
    if not isinstance(d, list) or not d:
        raise ParseError(f'unsupported expression datum {d!r}')
    h = str(d[0]); args = [to_ir(x, notes) for x in d[1:]]
    if h == '-' and len(args) == 1:
        return ('neg', args[0])
    if h in UN and len(args) == 1:
        return (UN[h], args[0])
    if h == 'and':
        if len(args) < 2:
            raise ParseError('and arity')
        acc = args[0]
        for a in args[1:]:
            acc = ('and', acc, a)
        return acc
    if h in OPS and len(args) >= 2:
        if len(args) > 2:
            notes.add('N4')        # n-ary -> left-nested binary
        acc = (OPS[h], args[0], args[1])
        for a in args[2:]:
            acc = (OPS[h], acc, a)
        return acc
    raise ParseError(f'unsupported Racket operator {h}/{len(args)}')
