"""Pairwise classification of IR expressions.

Classes (status in brackets):
  EXACT              [PASS]  identical IR, literal classes included
  NORMALIZED         [PASS]  identical after rule N2 (literals compared by exact value)
  EQUIV_CANDIDATE    [OPEN]  structurally different; agreement on a bounded seeded
                             probe; mathematical equivalence requires proof
  MISMATCH           [FAIL]  structurally different and the probe separates them
  UNBOUND            [FAIL]  an identifier fails binding resolution
  MISSING            [OPEN]  present in one representation only
"""
import math, random
from fractions import Fraction
from .ir import normalized, walk, first_difference, show

PASS_CLASSES = {'EXACT', 'NORMALIZED'}
STATUS = {'EXACT': 'PASS', 'NORMALIZED': 'PASS', 'EQUIV_CANDIDATE': 'OPEN', 'MISSING': 'OPEN',
          'MISMATCH': 'FAIL', 'UNBOUND': 'FAIL'}
PROBE_POINTS = 64
PROBE_SEED = 20261210


def unbound_names(e):
    return sorted({m[1] for m in walk_any(e) if m[0] == 'unbound'})


def walk_any(e):
    yield e
    if e[0] not in ('num', 'var', 'bvar', 'ref', 'unbound'):
        for x in e[1:]:
            yield from walk_any(x)


def literal_diffs(a, b):
    """Literal pairs whose value agrees but whose source class differs (N2 firings)."""
    out = set()

    def rec(x, y):
        if x[0] == 'num' and y[0] == 'num':
            if x[1] == y[1] and x[2] != y[2]:
                out.add(f'{show(x)}:{x[2]}~{y[2]}')
            return
        if x[0] == y[0] and len(x) == len(y) and x[0] not in ('var', 'bvar', 'unbound', 'ref'):
            for i in range(1, len(x)):
                rec(x[i], y[i])
    rec(a, b)
    return sorted(out)


def _eval(e, env):
    k = e[0]
    if k == 'num':
        return e[1]
    if k == 'bvar':
        return env[e[1:]]
    a = _eval(e[1], env)
    if k == 'neg':
        return -a
    if k == 'abs':
        return abs(a)
    if k == 'sqrt':
        if a < 0:
            raise ArithmeticError
        return Fraction(math.sqrt(a))
    b = _eval(e[2], env)
    if k == 'add':
        return a + b
    if k == 'sub':
        return a - b
    if k == 'mul':
        return a * b
    if k == 'div':
        if b == 0:
            raise ArithmeticError
        return a / b
    if k == 'max':
        return max(a, b)
    if k == 'min':
        return min(a, b)
    if k == 'gt':
        return a > b
    if k == 'ge':
        return a >= b
    if k == 'lt':
        return a < b
    if k == 'le':
        return a <= b
    if k == 'and':
        return a and b
    raise ArithmeticError


def probe(a, b):
    """Bounded seeded probe: exact rationals except sqrt (float, tolerance 1e-9)."""
    vars_ = sorted({m[1:] for e in (a, b) for m in walk_any(e) if m[0] == 'bvar'})
    rng = random.Random(PROBE_SEED)
    has_sqrt = any(m[0] == 'sqrt' for e in (a, b) for m in walk_any(e))
    agree = tested = 0
    for _ in range(PROBE_POINTS * 4):
        if tested >= PROBE_POINTS:
            break
        # values drawn from {0, ±small integers, ±rationals}: boundary points separate > from >=
        env = {v: rng.choice([Fraction(0), Fraction(rng.randint(-3, 3)),
                              Fraction(rng.randint(-4000, 4000), rng.randint(1, 97)),
                              Fraction(rng.randint(1, 4000), rng.randint(1, 97))]) for v in vars_}
        try:
            x, y = _eval(a, env), _eval(b, env)
        except ArithmeticError:
            continue
        tested += 1
        same = (abs(float(x) - float(y)) <= 1e-9 * max(1.0, abs(float(x)))) if has_sqrt else (x == y)
        if not same:
            return {'tested': tested, 'agree': agree, 'separated': True,
                    'witness': {'/'.join(v): str(env[v]) for v in vars_}}
        agree += 1
    return {'tested': tested, 'agree': agree, 'separated': False}


def classify(a, b):
    if a is None or b is None:
        return {'class': 'MISSING', 'status': 'OPEN'}
    ub = unbound_names(a) + unbound_names(b)
    if ub:
        return {'class': 'UNBOUND', 'status': 'FAIL', 'unbound': sorted(set(ub))}
    if a == b:
        return {'class': 'EXACT', 'status': 'PASS', 'rules': ['N0', 'N1', 'N3']}
    if normalized(a) == normalized(b):
        return {'class': 'NORMALIZED', 'status': 'PASS', 'rules': ['N0', 'N1', 'N2', 'N3'],
                'literal_normalizations': literal_diffs(a, b)}
    pr = probe(a, b)
    diff = first_difference(normalized(a), normalized(b))
    if pr['separated'] or pr['tested'] == 0:
        return {'class': 'MISMATCH', 'status': 'FAIL', 'first_difference': diff, 'probe': pr}
    return {'class': 'EQUIV_CANDIDATE', 'status': 'OPEN', 'first_difference': diff, 'probe': pr}


def hazards(e):
    """Operations whose value depends on the numeric semantics of the host language."""
    out = {'division': [], 'sqrt': [], 'max_min': 0, 'abs': 0, 'comparison': 0}
    seen_d, seen_s = set(), set()
    for m in walk_any(e):
        if m[0] == 'div':
            s = show(m[2])
            if s not in seen_d:
                seen_d.add(s); out['division'].append(s)
        elif m[0] == 'sqrt':
            s = show(m[1])
            if s not in seen_s:
                seen_s.add(s); out['sqrt'].append(s)
        elif m[0] in ('max', 'min'):
            out['max_min'] += 1
        elif m[0] == 'abs':
            out['abs'] += 1
        elif m[0] in ('gt', 'ge', 'lt', 'le'):
            out['comparison'] += 1
    return out
