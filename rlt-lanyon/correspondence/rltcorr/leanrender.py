"""Render Racket-derived IR as Lean 4 terms over the upstream binders.

Used to have the Lean kernel itself confirm Racket -> Lean correspondence:
`(D binders).f = <rendered Racket IR>` is checked by `rfl` alone (definitional
equality decided by the Lean kernel). The rendering spells every literal by exact value: integers as
`(n : ℝ)`, non-integers as `((p : ℝ) / (q : ℝ))`.
"""
from fractions import Fraction

OPS = {'add': '+', 'sub': '-', 'mul': '*', 'div': '/'}


def render(e, binder):
    k = e[0]
    if k == 'num':
        v = e[1]
        if v.denominator == 1:
            return f'({v.numerator} : ℝ)' if v >= 0 else f'(-({-v.numerator} : ℝ))'
        return f'(({v.numerator} : ℝ) / ({v.denominator} : ℝ))'
    if k == 'bvar':
        return f'{binder[(e[1], e[2])]}.{e[3]}'
    if k in OPS:
        return f'({render(e[1], binder)} {OPS[k]} {render(e[2], binder)})'
    if k == 'neg':
        return f'(-{render(e[1], binder)})'
    if k == 'sqrt':
        return f'(Real.sqrt {render(e[1], binder)})'
    if k == 'abs':
        return f'(abs {render(e[1], binder)})'
    if k in ('max', 'min'):
        return f'({k} {render(e[1], binder)} {render(e[2], binder)})'
    raise ValueError(k)
