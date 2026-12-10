"""Assumption-list mutations used by the 001C tests and the Lean stale/fresh check."""
import re


def mutations(text):
    """(label, mutated text) for the assumption lists of one specification."""
    out = []
    st = re.search(r"'state-assumptions \(list[^\n]*\)", text)
    pa = re.search(r"'parameters-assumptions \(list[^\n]*\)", text)
    S, Pm = st.group(0), pa.group(0)
    state = re.findall(r"[`']([a-z_]+)", re.search(r"'state \(list([^)]*)\)", text).group(1))

    def sub(seg, a, b, label):
        if a in seg:
            out.append((label, text.replace(seg, seg.replace(a, b, 1), 1)))
    sub(S, '`(> ', '`(>= ', 'state: strict -> non-strict')
    sub(Pm, '`(> ', '`(>= ', 'parameters: strict -> non-strict')
    first = re.search(r' `\([^)]*\)', S).group(0)
    out.append(('state: first assumption removed', text.replace(S, S.replace(first, '', 1), 1)))
    out.append(('parameters: assumption removed', text.replace(Pm, re.sub(r' `\([^)]*\)', '', Pm), 1)))
    other = next(v for v in state if v != 'rho')
    sub(S, '(> rho ', f'(> {other} ', f'state: rho -> {other}')
    sub(S, ' 0.0)', ' 1.0)', 'state: constant 0.0 -> 1.0')
    lit = re.search(r'(\d+\.\d+)\)', Pm).group(1)
    sub(Pm, f' {lit})', f' {float(lit) + 1:.1f})', f'parameters: constant {lit} -> {float(lit) + 1:.1f}')
    return out
