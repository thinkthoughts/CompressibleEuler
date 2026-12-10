"""Independent oracle for RLT-LANYON-001C (written separately from gen_validity.py and rltcorr).

Reads the raw specification text with regular expressions only and renders the Lean text that a
correct generator must produce: the shallow predicate and the deep-embedding constructors.
Supports exactly the published assumption form `(REL SYMBOL NUMBER)`; anything else raises.
"""
import re
from decimal import Decimal
from fractions import Fraction

_LEAN_REL = {'>': '>', '>=': '≥', '<': '<', '<=': '≤'}
_DEEP_REL = {'>': 'gt', '>=': 'ge', '<': 'lt', '<=': 'le'}
_ATOM = re.compile(r'`\(\s*(>=|<=|>|<)\s+([A-Za-z_][A-Za-z0-9_]*)\s+([-+]?\d+(?:\.\d*)?(?:[eE][-+]?\d+)?)\s*\)')


def _symbols(text, key):
    m = re.search(r"'" + key + r"\s+\(list((?:\s+[`'][A-Za-z_][A-Za-z0-9_]*)*)\s*\)", text)
    return re.findall(r"[`']([A-Za-z_][A-Za-z0-9_]*)", m.group(1)) if m else []


def _list_body(text, key):
    m = re.search(r"'" + re.escape(key) + r"\s+\(list\b", text)
    if not m:
        raise ValueError(f'{key} missing')
    i, depth = m.start() + len(key) + 1, 0
    start = text.index('(', i)
    j = start
    while True:
        depth += {'(': 1, ')': -1}.get(text[j], 0); j += 1
        if depth == 0:
            return text[start + len('(list'):j - 1]


def expected(text):
    state, params = _symbols(text, 'state'), _symbols(text, 'parameters')
    out = {}
    for key, name in (('state-assumptions', 'StateValid'), ('parameters-assumptions', 'ParametersValid')):
        body = _list_body(text, key)
        atoms = _ATOM.findall(body)
        if len(atoms) != body.count('`('):
            raise ValueError(f'unsupported assumption syntax in {key}: {body!r}')
        lean, deep = [], []
        for rel, sym, num in atoms:
            grp = 'U' if sym in state else 'P' if sym in params else None
            if grp is None:
                raise ValueError(f'unbound symbol {sym}')
            v = Fraction(num)
            lit = f'({v.numerator} : ℝ)' if v.denominator == 1 else f'(({v.numerator} : ℝ) / {v.denominator})'
            lean.append(f'{grp}.{sym} {_LEAN_REL[rel]} {lit}')
            d = Decimal(num); sign, digits, exp = d.as_tuple()
            mant = int(''.join(map(str, digits))) * (-1 if sign else 1)
            if exp > 0:
                mant, exp = mant * 10 ** exp, 0
            deep.append(f'.{_DEEP_REL[rel]} (.var .{sym}) (.dec ({mant}) {-exp})')
        out[name] = {'lean': ' ∧ '.join(lean) if lean else 'True', 'deep': deep}
    return out
