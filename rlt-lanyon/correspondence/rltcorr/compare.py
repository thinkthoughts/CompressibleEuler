"""Pairwise classification of IR expressions.

Evidence classes (status in brackets):
  EXACT       [PASS]  identical IR after N0, N1, N3 (and N4 where it fires), literal classes included
  NORMALIZED  [PASS]  identical after the literal rule N2 as well
  PROVED      [PASS]  relation established by a separately identified, kernel-checked formal proof
                      (assigned by report.py from a fixed registry, never by this module)
  MISMATCH    [FAIL]  mechanically demonstrated disagreement:
                        STRUCTURAL          IRs differ and the bounded probe exhibits a separating point
                        UNBOUND_IDENTIFIER  an identifier fails binding resolution against the declared structures
  OPEN        [OPEN]  UNPROVED_EQUIVALENCE (IRs differ, probe finds no separating point),
                      PROBE_INCONCLUSIVE (no evaluable probe point), MISSING_COUNTERPART,
                      UNSUPPORTED_SYNTAX (a front end rejected the source), UNMATCHED (one-sided object)
"""
import math, random
from fractions import Fraction
from .ir import normalized, walk, first_difference, show

PASS_CLASSES = {'EXACT', 'NORMALIZED', 'PROVED'}
STATUS = {'EXACT': 'PASS', 'NORMALIZED': 'PASS', 'PROVED': 'PASS', 'MISMATCH': 'FAIL', 'OPEN': 'OPEN'}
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
    """Bounded seeded probe over real partial functions.

    Two deterministic phases of up to 64 evaluable points each: signed values including zero
    (boundaries), then physically shaped values (rho > 0, large energy, 1 < gamma <= 2) so that
    square roots are defined and terms inside max/min can attain the extremum. Exact rationals
    (sqrt via binary64, tolerance 1e-9). A point separates the expressions when both are defined
    and differ ('value'), or when exactly one is defined ('domain': division by zero or the
    square root of a negative on one side only). Points where neither is defined are skipped.
    Agreement on every tested point never yields PASS (only OPEN).
    """
    vars_ = sorted({m[1:] for e in (a, b) for m in walk_any(e) if m[0] == 'bvar'})
    rng = random.Random(PROBE_SEED)
    has_sqrt = any(m[0] == 'sqrt' for e in (a, b) for m in walk_any(e))

    def signed():
        return {v: rng.choice([Fraction(0), Fraction(rng.randint(-3, 3)),
                               Fraction(rng.randint(-4000, 4000), rng.randint(1, 97)),
                               Fraction(rng.randint(1, 4000), rng.randint(1, 97))]) for v in vars_}

    def shaped():
        env = {}
        for v in vars_:
            f = v[2]
            if f in ('rho', 'vt'):
                env[v] = Fraction(rng.randint(1, 400), rng.randint(1, 40))
            elif f == 'energy':
                env[v] = Fraction(rng.randint(2000, 90000), rng.randint(1, 7))
            elif f == 'gas_gamma':
                env[v] = 1 + Fraction(rng.randint(1, 100), 100)
            else:
                env[v] = Fraction(rng.randint(-400, 400), rng.randint(1, 40))
        return env

    def value(e, env):
        try:
            return _eval(e, env)
        except ArithmeticError:
            return None

    agree = tested = 0
    for phase, gen in (('signed', signed), ('shaped', shaped)):
        phase_tested = 0
        for _ in range(PROBE_POINTS * 4):
            if phase_tested >= PROBE_POINTS:
                break
            env = gen()
            xa, xb = value(a, env), value(b, env)
            if xa is None and xb is None:
                continue
            witness = {'/'.join(v): str(env[v]) for v in vars_}
            if (xa is None) != (xb is None):
                return {'tested': tested + 1, 'agree': agree, 'separated': True, 'kind': 'domain',
                        'phase': phase, 'witness': witness}
            tested += 1; phase_tested += 1
            same = (abs(float(xa) - float(xb)) <= 1e-9 * max(1.0, abs(float(xa)))) if has_sqrt else (xa == xb)
            if not same:
                return {'tested': tested, 'agree': agree, 'separated': True, 'kind': 'value',
                        'phase': phase, 'witness': witness}
            agree += 1
    return {'tested': tested, 'agree': agree, 'separated': False}


def classify(a, b, a_unsupported=False, b_unsupported=False):
    if a_unsupported or b_unsupported:
        return {'class': 'OPEN', 'reason': 'UNSUPPORTED_SYNTAX', 'status': 'OPEN'}
    if a is None or b is None:
        return {'class': 'OPEN', 'reason': 'MISSING_COUNTERPART', 'status': 'OPEN'}
    ub = unbound_names(a) + unbound_names(b)
    if ub:
        return {'class': 'MISMATCH', 'reason': 'UNBOUND_IDENTIFIER', 'status': 'FAIL', 'unbound': sorted(set(ub))}
    if a == b:
        return {'class': 'EXACT', 'status': 'PASS', 'rules': ['N0', 'N1', 'N3']}
    if normalized(a) == normalized(b):
        return {'class': 'NORMALIZED', 'status': 'PASS', 'rules': ['N0', 'N1', 'N2', 'N3'],
                'literal_normalizations': literal_diffs(a, b)}
    pr = probe(a, b)
    diff = first_difference(normalized(a), normalized(b))
    if pr['separated']:
        return {'class': 'MISMATCH', 'reason': 'STRUCTURAL', 'status': 'FAIL', 'first_difference': diff, 'probe': pr}
    if pr['tested'] == 0:
        return {'class': 'OPEN', 'reason': 'PROBE_INCONCLUSIVE', 'status': 'OPEN', 'first_difference': diff, 'probe': pr}
    return {'class': 'OPEN', 'reason': 'UNPROVED_EQUIVALENCE', 'status': 'OPEN', 'first_difference': diff, 'probe': pr}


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
