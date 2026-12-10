"""Read a generated Lean validity predicate back into the 001B IR.

Accepts exactly the shape the generator emits: `True`, or atoms `G.f REL LIT` joined by ` ∧ `,
with G in {U, P}, REL in {>, ≥, <, ≤}, LIT `(n : ℝ)` or `((p : ℝ) / q)`. Anything else is
rejected. The conjunction is folded left, matching the Racket and C IR, so the 001B classifier
can compare the generated Lean text with the specification and with the published C.
"""
import re
from fractions import Fraction

REL = {'>': 'gt', '≥': 'ge', '<': 'lt', '≤': 'le'}
ATOM = re.compile(r'^([UP])\.([A-Za-z_][A-Za-z0-9_]*) (>|≥|<|≤) (\((-?\d+) : ℝ\)|\(\((-?\d+) : ℝ\) / (\d+)\))$')


def read(text):
    text = ' '.join(text.split())
    if text == 'True':
        return None
    acc = None
    for part in text.split(' ∧ '):
        m = ATOM.match(part)
        if not m:
            raise ValueError(f'unrecognised predicate atom {part!r}')
        lit = Fraction(int(m.group(5))) if m.group(5) is not None else Fraction(int(m.group(6)), int(m.group(7)))
        atom = (REL[m.group(3)], ('bvar', m.group(1), '', m.group(2)), ('num', lit, 'int' if lit.denominator == 1 else 'ratio'))
        acc = atom if acc is None else ('and', acc, atom)
    return acc


def extract(lean_text, name):
    m = re.search(r'def ' + name + r' \([UP] : [\w.]+\) : Prop :=\n  (.+)\n', lean_text)
    if not m:
        raise ValueError(f'{name} not found')
    return m.group(1)


def classify(a, b):
    """001B classification, plus: two empty conjunctions (both `True`) are EXACT."""
    from .compare import classify as base
    if a is None and b is None:
        return {'class': 'EXACT', 'status': 'PASS', 'rules': ['empty conjunction']}
    return base(a, b)
