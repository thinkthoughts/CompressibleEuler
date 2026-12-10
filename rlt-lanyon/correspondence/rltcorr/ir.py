"""Common intermediate representation (IR).

Nodes are tuples:
  ('num', Fraction, kind)      kind: 'int' | 'dec' | 'ratio'   (source literal class)
  ('var', name)                source-level variable name (before binding resolution)
  ('bvar', group, side, field) resolved variable: group in {U,P,C}, side in {L,'',R}
  ('neg', a)
  ('add'|'sub'|'mul'|'div'|'max'|'min', a, b)
  ('sqrt'|'abs', a)
  ('gt'|'ge'|'lt'|'le', a, b)
  ('and', a, b)
  ('ref', name, args, path)    unresolved reference to another definition's output
"""
from fractions import Fraction

BINARY = {'add', 'sub', 'mul', 'div', 'max', 'min', 'gt', 'ge', 'lt', 'le', 'and'}
UNARY = {'neg', 'sqrt', 'abs'}


class ParseError(Exception):
    pass


def num_from_token(tok):
    """Exact rational value and literal class of a decimal/integer token."""
    t = tok.lower()
    if any(c in t for c in '.e'):
        return ('num', Fraction(tok), 'dec')
    return ('num', Fraction(int(tok)), 'int')


def strict_key(n):
    """Literal-sensitive form: literal class kept (exact structural equality)."""
    return n


def normalized(n):
    """Rule N2: literals compared by exact rational value only."""
    if n[0] == 'num':
        return ('num', n[1])
    return tuple(normalized(x) if isinstance(x, tuple) else x for x in n)


def walk(n):
    yield n
    if n[0] in BINARY:
        yield from walk(n[1]); yield from walk(n[2])
    elif n[0] in UNARY:
        yield from walk(n[1])


def size(n):
    return sum(1 for _ in walk(n))


def ops_used(n):
    return sorted({m[0] for m in walk(n) if m[0] not in ('num', 'var', 'bvar')})


def literals(n):
    return [m for m in walk(n) if m[0] == 'num']


def free_vars(n):
    return sorted({m[1:] if m[0] == 'bvar' else (m[1],) for m in walk(n) if m[0] in ('var', 'bvar')})


SYM = {'add': '+', 'sub': '-', 'mul': '*', 'div': '/', 'gt': '>', 'ge': '>=', 'lt': '<', 'le': '<=', 'and': '&&'}


def show(n):
    k = n[0]
    if k == 'num':
        v = n[1]
        return str(v.numerator) if v.denominator == 1 else f"{v.numerator}/{v.denominator}"
    if k == 'var':
        return n[1]
    if k == 'bvar':
        return f"{n[3]}{'_' + n[2] if n[2] else ''}" if n[1] != 'P' else n[3]
    if k in SYM:
        return f"({show(n[1])} {SYM[k]} {show(n[2])})"
    if k in ('max', 'min'):
        return f"{k}({show(n[1])}, {show(n[2])})"
    if k == 'neg':
        return f"-{show(n[1])}"
    if k in ('sqrt', 'abs'):
        return f"{k}({show(n[1])})"
    if k == 'ref':
        return f"<{n[1]}{list(n[3])}>"
    return repr(n)


def first_difference(a, b, path=()):
    """Locate the first structural difference between two IR trees."""
    if a == b:
        return None
    if a[0] != b[0] or len(a) != len(b) or a[0] in ('num', 'var', 'bvar', 'ref'):
        return {'path': list(path), 'left': show(a), 'right': show(b)}
    for i in range(1, len(a)):
        if isinstance(a[i], tuple) and a[i] != b[i]:
            return first_difference(a[i], b[i], path + (i,))
    return {'path': list(path), 'left': show(a), 'right': show(b)}
