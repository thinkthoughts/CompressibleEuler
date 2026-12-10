"""Executable reference semantics for one IR, one evaluator per host language.

lean_real    Lean/Mathlib on ℝ: total functions, x / 0 = 0, Real.sqrt x = 0 for x < 0.
             Evaluated in exact rationals where possible; a non-square sqrt falls back to a
             binary64 approximation and the result is flagged 'approx'.
c_ieee       ISO C / IEEE-754 binary64, round-to-nearest, no contraction: x / 0 -> ±inf or NaN,
             sqrt(x < 0) -> NaN, fmax/fmin return the non-NaN operand.
racket_flo   Racket flonum arithmetic (the spec's literals are flonums): IEEE binary64 for
             + - * /, but (sqrt x) of a negative flonum returns a complex number and
             max/min propagate NaN. Emulated here; flagged 'complex' when a complex value arises.
"""
import math
from fractions import Fraction

NAN = float('nan')


class Complex(Exception):
    pass


def _isqrt_exact(q):
    if q < 0:
        return None
    n, d = q.numerator, q.denominator
    rn, rd = math.isqrt(n), math.isqrt(d)
    return Fraction(rn, rd) if rn * rn == n and rd * rd == d else None


def lean_real(e, env, flags):
    k = e[0]
    if k == 'num':
        return e[1]
    if k == 'bvar':
        return Fraction(env[e[1:]])
    a = lean_real(e[1], env, flags)
    if k == 'neg':
        return -a
    if k == 'abs':
        return abs(a)
    if k == 'sqrt':
        if isinstance(a, Fraction) and a <= 0:
            return Fraction(0)
        if isinstance(a, float) and a <= 0:
            return 0.0
        ex = _isqrt_exact(a) if isinstance(a, Fraction) else None
        if ex is not None:
            return ex
        flags.add('approx')
        # 20-significant-digit rational approximation via integer square root (no float overflow)
        n, d = a.numerator, a.denominator
        scale = 10 ** 40
        return Fraction(math.isqrt(n * d * scale), d * 10 ** 20)
    b = lean_real(e[2], env, flags)
    if isinstance(a, float) or isinstance(b, float):
        a, b = float(a), float(b)
    if k == 'add':
        return a + b
    if k == 'sub':
        return a - b
    if k == 'mul':
        return a * b
    if k == 'div':
        return (Fraction(0) if isinstance(a, Fraction) else 0.0) if b == 0 else a / b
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
    raise ValueError(k)


def _ieee_div(a, b):
    if b == 0.0:
        if a == 0.0 or math.isnan(a):
            return NAN
        return math.copysign(math.inf, a) * math.copysign(1.0, b)
    return a / b


def c_ieee(e, env, flags=None):
    k = e[0]
    if k == 'num':
        return float(e[1])
    if k == 'bvar':
        return float(env[e[1:]])
    a = c_ieee(e[1], env, flags)
    if k == 'neg':
        return -a
    if k == 'abs':
        return math.fabs(a)
    if k == 'sqrt':
        return NAN if (a < 0 or math.isnan(a)) else math.sqrt(a)
    b = c_ieee(e[2], env, flags)
    if k == 'add':
        return a + b
    if k == 'sub':
        return a - b
    if k == 'mul':
        return a * b
    if k == 'div':
        return _ieee_div(a, b)
    if k in ('max', 'min'):
        if math.isnan(a):
            return b
        if math.isnan(b):
            return a
        return (max if k == 'max' else min)(a, b)
    if k == 'gt':
        return a > b
    if k == 'ge':
        return a >= b
    if k == 'lt':
        return a < b
    if k == 'le':
        return a <= b
    if k == 'and':
        return bool(a) and bool(b)
    raise ValueError(k)


def racket_flo(e, env, flags):
    k = e[0]
    if k == 'num':
        return float(e[1])
    if k == 'bvar':
        return float(env[e[1:]])
    a = racket_flo(e[1], env, flags)
    if k == 'neg':
        return -a
    if k == 'abs':
        return math.fabs(a)
    if k == 'sqrt':
        if a < 0:
            flags.add('complex')
            raise Complex
        return math.sqrt(a) if not math.isnan(a) else NAN
    b = racket_flo(e[2], env, flags)
    if k == 'add':
        return a + b
    if k == 'sub':
        return a - b
    if k == 'mul':
        return a * b
    if k == 'div':
        return _ieee_div(a, b)
    if k in ('max', 'min'):
        if math.isnan(a) or math.isnan(b):
            return NAN
        return (max if k == 'max' else min)(a, b)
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
    raise ValueError(k)


def evaluate_all(e, env):
    out = {}
    fl = set()
    try:
        v = lean_real(e, env, fl)
        out['lean_real'] = {'value': str(v) if isinstance(v, (Fraction, bool)) else repr(v), 'flags': sorted(fl)}
    except Exception as ex:  # noqa: BLE001
        out['lean_real'] = {'error': repr(ex)}
    out['c_ieee'] = {'value': repr(c_ieee(e, env))}
    fl = set()
    try:
        out['racket_flonum'] = {'value': repr(racket_flo(e, env, fl)), 'flags': sorted(fl)}
    except Complex:
        out['racket_flonum'] = {'value': 'complex (non-real)', 'flags': sorted(fl)}
    return out
