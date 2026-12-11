"""RLT-LANYON-001E generator: arbitrary-direction hyperbolicity modules for the 2D/3D Euler models.

Writes statements and tactic scripts only; the Lean kernel checks every theorem. The directional
Jacobian is `n 0 • xJac + n 1 • yJac (+ n 2 • zJac)`, where `xJac` etc. are the 001D readings of the
unchanged upstream `xFluxJacobianExprs` etc. SymPy is used for two pieces of bookkeeping that the
kernel re-proves: the closed form of `det R` for each eigenvector matrix, and the column signs
relating the directional eigenbasis at a coordinate axis to the 001D basis.

Usage: python3 -I gen_directional.py [--check]
"""
import os
import sys

import sympy as sp

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'RLTDirectional')
DIRS = ['x', 'y', 'z']
HEADER_OPTS = ('set_option linter.unusedSimpArgs false\n'
               'set_option linter.unusedTactic false\n'
               'set_option linter.unreachableTactic false\n'
               'set_option linter.unnecessarySimpa false\n'
               'set_option linter.unusedVariables false\n'
               'set_option linter.unnecessarySeqFocus false\n'
               'set_option maxHeartbeats 8000000\n')

# shear (transverse) vectors t with t · n = 0; variant k needs n k ≠ 0 for independence
SHEARS = {
    2: {0: [('-n1', 'n0')]},
    3: {0: [('-n1', 'n0', '0'), ('-n2', '0', 'n0')],
        1: [('n1', '-n0', '0'), ('0', '-n2', 'n1')],
        2: [('n2', '0', '-n0'), ('0', 'n2', '-n1')]},
}


def fields(kind, dim):
    return ['rho'] + ['momx', 'momy', 'momz'][:dim] + (['energy'] if kind == 'compressible' else [])


def lean_det(m):
    return {3: 'Matrix.det_fin_three', 4: 'det_fin_four', 5: 'det_fin_five'}[m]


def lean_sum(m):
    return {2: 'Fin.sum_univ_two', 3: 'Fin.sum_univ_three', 4: 'Fin.sum_univ_four', 5: 'Fin.sum_univ_five'}[m]


def anon(xs):
    return xs[0] if len(xs) == 1 else '⟨' + ', '.join(xs) + '⟩'


def nvars(dim):
    return [sp.Symbol(f'n{j}') for j in range(dim)]


def columns(kind, dim, variant, n, u, s, r, q, H=None, ke=None):
    """Directional eigenvectors: acoustic ∓, [entropy], shears, acoustic ±; s² = r X, r = n·n."""
    def acoustic(sg):
        col = [1] + [u[j] + sg * s / r * n[j] for j in range(dim)]
        if kind == 'compressible':
            col.append(H + sg * s / r * q)
        return col
    cols = [acoustic(-1)]
    if kind == 'compressible':
        cols.append([1] + list(u) + [ke])
    for t in SHEARS[dim][variant]:
        tv = [sp.sympify(x.replace('n', 'n')) if x == '0' else sp.sympify(x) for x in t]
        tv = [e.subs({sp.Symbol(f'n{j}'): n[j] for j in range(dim)}) for e in tv]
        col = [0] + tv
        if kind == 'compressible':
            col.append(sum(a * b for a, b in zip(tv, u)))
        cols.append(col)
    cols.append(acoustic(1))
    return cols


def sym_setup(kind, dim, variant):
    n = nvars(dim)
    u = sp.symbols('u0:%d' % dim)
    s, g, rho = sp.symbols('s g rho')
    r = sum(x * x for x in n)
    q = sum(a * b for a, b in zip(n, u))
    if kind == 'compressible':
        ke = sum(x * x for x in u) / 2
        p = rho * s ** 2 / (g * r)
        H = (rho * ke + p / (g - 1) + p) / rho
        return n, u, s, g, r, q, columns(kind, dim, variant, n, u, s, r, q, H, ke)
    return n, u, s, g, r, q, columns(kind, dim, variant, n, u, s, r, q)


def det_target(kind, dim, variant):
    """(sign, needs_nk): det R = sign · 2 [n_k] s³/((γ-1) r) (compressible) or sign · 2 [n_k] s (isothermal)."""
    n, u, s, g, r, q, cols = sym_setup(kind, dim, variant)
    R = sp.Matrix(cols).T
    nk = n[variant] if dim == 3 else 1
    base = 2 * nk * s ** 3 / ((g - 1) * r) if kind == 'compressible' else 2 * nk * s
    ratio = sp.simplify(R.det() / base)
    assert ratio in (1, -1), (kind, dim, variant, ratio)
    return int(ratio)


def axis_signs(kind, dim, variant, axis):
    """Column signs c with dirEigvec(e_axis) = (001D axis eigvec) · diag(c)."""
    n, u, s, g, r, q, cols = sym_setup(kind, dim, variant)
    sub = {n[j]: (1 if j == axis else 0) for j in range(dim)}
    # 001D columns for this axis
    m = len(cols)
    d_cols = []
    def ac(sg):
        col = [1] + [u[j] + (sg * s if j == axis else 0) for j in range(dim)]
        if kind == 'compressible':
            ke = sum(x * x for x in u) / 2
            rho = sp.Symbol('rho')
            p = rho * s ** 2 / g
            H = (rho * ke + p / (g - 1) + p) / rho
            col.append(H + sg * u[axis] * s)
        return col
    d_cols.append(ac(-1))
    if kind == 'compressible':
        d_cols.append([1] + list(u) + [sum(x * x for x in u) / 2])
    for t in range(dim):
        if t == axis:
            continue
        col = [0] + [1 if j == t else 0 for j in range(dim)]
        if kind == 'compressible':
            col.append(u[t])
        d_cols.append(col)
    d_cols.append(ac(1))
    signs = []
    for c1, c2 in zip(cols, d_cols):
        c1 = [sp.simplify(sp.sympify(x).subs(sub)) for x in c1]
        for sg in (1, -1):
            if all(sp.simplify(a - sg * b) == 0 for a, b in zip(c1, c2)):
                signs.append(sg)
                break
        else:
            return None
    assert len(signs) == m
    return signs


def lean_expr(e):
    txt = sp.sstr(e).replace('**', '^')
    for j in range(3):
        txt = txt.replace(f'n{j}', f'n {j}')
    return txt


def matrix_lit(rows):
    return '!![' + ';\n     '.join(', '.join(r) for r in rows) + ']'


def emit(kind, dim):
    model = f'{kind}_euler_{dim}d'
    Model = f'{kind.capitalize()}Euler{dim}D'
    F = fields(kind, dim)
    m = len(F)
    c = '1' if m % 2 == 0 else '(-1)'
    kp = m - 2
    D = DIRS[:dim]
    X = 'radicand P U' if kind == 'compressible' else 'P.vt * P.vt'
    Pg = '⟨g⟩' if kind == 'compressible' else '⟨vt⟩'
    mv = [f'm{j}' for j in range(dim)]
    Ufields = ['r'] + mv + (['E'] if kind == 'compressible' else [])
    Ulit = '⟨' + ', '.join(Ufields) + '⟩'
    nsq_expl = ' + '.join(f'n {j} * n {j}' for j in range(dim))
    q = ' + '.join(f'n {j} * (U.{F[1 + j]} / U.rho)' for j in range(dim))
    qq = ' + '.join(f'n {j} * ({F[1 + j]} / rho)' for j in range(dim))
    out = []
    w = out.append
    w(f'import RLTHyperbolicity.{Model}\nimport RLTDirectional.Generic\n')
    w(HEADER_OPTS)
    w(f'''/-!
# RLT-LANYON-001E — `{model}`: hyperbolicity in an arbitrary direction

Generated by `rlt-lanyon/directional/gen_directional.py`; do not edit.

`dirJac C P n U = {' + '.join(f'n {j} • {D[j]}Jac C P U' for j in range(dim))}` is built from the unchanged
published Jacobians (read field by field in 001D). `n` ranges over all of `Fin {dim} → ℝ`: unit,
non-unit, axis-aligned, partly zero and zero vectors are all instances. `proj n U = n · u`,
`nsq n = n · n`; no statement divides by `|n|`.
-/

namespace RLTDirectional.{model}

open _root_.{model} Matrix RLTHyperbolicity RLTDirectional RLTHyperbolicity.{model}
open RLTValidity.{model} (Valid StateValid ParametersValid)

/-- Directional flux `F(n, ·) = Σ nᵢ Fᵢ`, a linear combination of the published coordinate fluxes. -/
noncomputable def dirFluxMap (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (v : Fin {m} → ℝ) :
    Fin {m} → ℝ :=
  {' + '.join(f'n {j} • {D[j]}FluxMap C P v' for j in range(dim))}

/-- Directional Jacobian `A(n) = Σ nᵢ Aᵢ` of the published Jacobians. -/
noncomputable def dirJac (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) :
    Matrix (Fin {m}) (Fin {m}) ℝ :=
  {' + '.join(f'n {j} • {D[j]}Jac C P U' for j in range(dim))}

/-- Projected velocity `q = n · u`. -/
noncomputable def proj (n : Fin {dim} → ℝ) (U : State) : ℝ := {q}

''')
    # 1. derivative
    hs_d = '\n'.join(f'  have h{j} := ({D[j]}_hasFDerivAt_state C P U hr).const_smul (n {j})' for j in range(dim))
    sumh = 'h0' + ''.join(f').add h{j}' for j in range(1, dim))
    sumh = '(' * (dim - 1) + sumh
    w(f'''/-! ## 1. Directional flux and its derivative -/

/-- **Derivative.** For `ρ ≠ 0` and every `n`, `A(n)` is the Fréchet derivative of `F(n, ·)`;
composed from the 001D coordinate theorems `{{x,y,z}}_hasFDerivAt_state` (no pressure hypothesis). -/
theorem dir_hasFDerivAt (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0) :
    HasFDerivAt (dirFluxMap C P n) (matCLM (dirJac C P n U)) (ofState U) := by
{hs_d}
  have h := {sumh}
  have e1 : dirFluxMap C P n = fun v => {' + '.join(f'n {j} • {D[j]}FluxMap C P v' for j in range(dim))} := rfl
  have e2 : matCLM (dirJac C P n U) = {' + '.join(f'n {j} • matCLM ({D[j]}Jac C P U)' for j in range(dim))} := by
    simp only [dirJac, matCLM_add, matCLM_smul]
  rw [e1, e2]; exact h

theorem dir_fderiv (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0) :
    fderiv ℝ (dirFluxMap C P n) (ofState U) = matCLM (dirJac C P n U) :=
  (dir_hasFDerivAt C P n U hr).fderiv

/-! ## Coordinate axes and the zero direction -/
''')
    for j in range(dim):
        w(f'''
theorem dirJac_single_{D[j]} (C : Coordinates) (P : Parameters) (U : State) :
    dirJac C P (Pi.single {j} 1) U = {D[j]}Jac C P U := by
  simp [dirJac, Pi.single_apply]

theorem dirFluxMap_single_{D[j]} (C : Coordinates) (P : Parameters) :
    dirFluxMap C P (Pi.single {j} 1) = {D[j]}FluxMap C P := by
  funext v; simp [dirFluxMap, Pi.single_apply]

theorem proj_single_{D[j]} (U : State) : proj (Pi.single {j} 1) U = U.{F[1 + j]} / U.rho := by
  simp [proj, Pi.single_apply]
''')
    w(f'''
/-- **Zero direction.** `A(0) = 0` and `F(0, ·) = 0` for every state and parameter (no hypothesis on
`ρ`, pressure or `vt`), so `A(0)` is real-diagonalizable. -/
theorem dir_zero (C : Coordinates) (P : Parameters) (U : State) :
    dirJac C P 0 U = 0 ∧ dirFluxMap C P 0 = 0 ∧ RealDiagonalizable (dirJac C P 0 U) := by
  have h : dirJac C P 0 U = 0 := by simp [dirJac]
  refine ⟨h, by funext v; simp [dirFluxMap], ?_⟩
  rw [h]; exact zero_realDiagonalizable

/-- `A(n)` is a scalar matrix only for `n = 0` (row 0 of `A(n)` is `(0, n)`). -/
theorem dir_ne_smul_one (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hn : n ≠ 0) (c : ℝ) :
    dirJac C P n U ≠ c • (1 : Matrix (Fin {m}) (Fin {m}) ℝ) := by
  intro h
''')
    for j in range(dim):
        w(f'''  have h{j} : n {j} = 0 := by
    have := congrFun (congrFun h 0) {j + 1}
    norm_num [dirJac, {', '.join(f'{d}Jac, {d}FluxJacobianExprs' for d in D)}, Matrix.one_apply,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two, Matrix.cons_val_three,
      Matrix.cons_val_four, Matrix.head_cons] at this
    (try simp (config := {{decide := true}}) at this); linarith
''')
    w(f'''  apply hn
  funext j
  fin_cases j
  exacts [{', '.join(f'h{j}' for j in range(dim))}]
''')
    # 2. characteristic polynomial
    X_unf = 'radicand, pressure' if kind == 'compressible' else ''
    w(f'''
/-! ## 2. Characteristic polynomial -/

/-- **Characteristic polynomial** for every `n` and every state with `ρ ≠ 0`:
`det (A(n) - μ I) = {c} (μ - q)^{kp} ((μ - q)² - (n·n) X)`, proved from the published matrices. -/
theorem dir_det (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (μ : ℝ) (hr : U.rho ≠ 0) :
    (dirJac C P n U - μ • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det =
      {c} * (μ - proj n U) ^ {kp} * ((μ - proj n U) ^ 2 - nsq n * ({X})) := by
  obtain ⟨{', '.join(Ufields)}⟩ := U
  simp only at hr ⊢
  rw [{lean_det(m)}]
  simp [dirJac, {', '.join(f'{d}Jac, {d}FluxJacobianExprs' for d in D)}, proj, nsq, {lean_sum(dim)}{(', ' + X_unf) if X_unf else ''}]
  norm_num
  field_simp
  ring

/-- **Roots** for every `n` and `ρ ≠ 0`: `q ∓ √((n·n) X)` and `q` (when `(n·n) X < 0` the acoustic
expressions collapse to `q`, itself a root). -/
theorem dir_roots (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0) :
    (dirJac C P n U - (proj n U - √(nsq n * ({X}))) • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det = 0 ∧
    (dirJac C P n U - proj n U • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det = 0 ∧
    (dirJac C P n U - (proj n U + √(nsq n * ({X}))) • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det = 0 := by
  refine ⟨?_, ?_, ?_⟩ <;> rw [dir_det C P n U _ hr]
  · exact root_minus _ _ _ _ (by norm_num)
  · exact root_center _ _ _ _ (by norm_num)
  · exact root_plus _ _ _ _ (by norm_num)

/-- **Multiplicities, `n ≠ 0`.** The polynomial splits as
`{c} (μ - (q - s)) (μ - q)^{kp} (μ - (q + s))`, `s = √((n·n) X)`, exactly when `X ≥ 0`. -/
theorem dir_det_split_iff (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0)
    (hn : n ≠ 0) :
    (∀ μ, (dirJac C P n U - μ • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det =
      {c} * (μ - (proj n U - √(nsq n * ({X})))) * (μ - proj n U) ^ {kp} * (μ - (proj n U + √(nsq n * ({X}))))) ↔
      0 ≤ {X} := by
  have key := charpoly_split_iff {c} (proj n U) (nsq n * ({X})) {kp} (by norm_num)
  have hpos := (nsq_pos_iff n).2 hn
  rw [← (mul_nonneg_iff_of_pos_left hpos : 0 ≤ nsq n * ({X}) ↔ _)]
  constructor
  · intro h; apply key.1; intro μ; rw [← dir_det C P n U μ hr, h μ]
  · intro hX μ; rw [dir_det C P n U μ hr, key.2 hX μ]

/-- **Degenerate case** `(n·n) X = 0` (includes `n = 0`): a single root `q` of multiplicity {m}. -/
theorem dir_det_degenerate (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0)
    (h0 : nsq n * ({X}) = 0) (μ : ℝ) :
    (dirJac C P n U - μ • (1 : Matrix (Fin {m}) (Fin {m}) ℝ)).det = {c} * (μ - proj n U) ^ {m} := by
  rw [dir_det C P n U μ hr, h0]; ring

/-- For `n ≠ 0`, the acoustic roots are separated from `q` exactly when `X > 0`. -/
theorem dir_acoustic_separated_iff (n : Fin {dim} → ℝ) (U : State) (P : Parameters) (hn : n ≠ 0) :
    (proj n U - √(nsq n * ({X})) < proj n U ∧ proj n U < proj n U + √(nsq n * ({X}))) ↔ 0 < {X} := by
  have hpos := (nsq_pos_iff n).2 hn
  rw [← (mul_pos_iff_of_pos_left hpos : 0 < nsq n * ({X}) ↔ _)]
  constructor
  · rintro ⟨h, -⟩; exact Real.sqrt_pos.mp (by linarith)
  · intro h; have := Real.sqrt_pos.mpr h; constructor <;> linarith
''')
    # 4. eigenvectors: atom-level matrix, per-column eigen-equations, atom-level determinant
    variants = [0] if dim == 2 else [0, 1, 2]
    uvec = '![' + ', '.join(f'U.{F[1 + j]} / U.rho' for j in range(dim)) + ']'
    if kind == 'compressible':
        w(f"""
/-- `H - ke = X / (γ - 1)` with `H = (E + p)/ρ`, `ke = |u|²/2`. -/
theorem H_sub_ke (P : Parameters) (U : State) (hr : U.rho ≠ 0) (hg1 : P.gas_gamma - 1 ≠ 0) :
    (U.energy + pressure P U) / U.rho - ({' + '.join(f'(U.{F[1 + j]} / U.rho) * (U.{F[1 + j]} / U.rho)' for j in range(dim))}) / 2 =
      radicand P U / (P.gas_gamma - 1) := by
  simp only [radicand, pressure]
  field_simp
  ring
""")
    for k in variants:
        suf = '' if dim == 2 else str(k)
        w(f'@@FILE:Eigen{suf}@@')
        nn = [sp.Symbol(f'n{j}') for j in range(dim)]
        uu = [sp.Symbol(f'u{j}') for j in range(dim)]
        sS, NN, HH, KE = sp.symbols('s N H ke')
        qv = sum(a * b for a, b in zip(nn, uu))
        def acol(sg):
            c_ = [NN] + [NN * uu[j] + sg * sS * nn[j] for j in range(dim)]
            if kind == 'compressible':
                c_.append(NN * HH + sg * sS * qv)
            return c_
        cl = [acol(-1)]
        if kind == 'compressible':
            cl.append([1] + uu + [KE])
        for t in SHEARS[dim][k]:
            tv = [sp.sympify(x) for x in t]
            c_ = [0] + tv
            if kind == 'compressible':
                c_.append(sum(a * b for a, b in zip(tv, uu)))
            cl.append(c_)
        cl.append(acol(1))
        def L(e):
            txt = sp.sstr(sp.expand(e)).replace('**', '^')
            for j in range(dim):
                txt = txt.replace(f'n{j}', f'n {j}').replace(f'u{j}', f'u {j}')
            return txt
        rows = [[L(cl[c][i]) for c in range(m)] for i in range(m)]
        Rdet = sp.factor(sp.Matrix(cl).T.det())
        sign = det_target(kind, dim, k)
        nk = f'n {k} * ' if dim == 3 else ''
        sumsq = ' + '.join(f'n {j} * n {j}' for j in range(dim))
        if kind == 'compressible':
            atom_args, atom_bind = '(u : Fin {dim} → ℝ) (H ke s N : ℝ) (n : Fin {dim} → ℝ)'.format(dim=dim), 'u H ke s N n'
            det_rhs = f'{sign} * 2 * N * {nk}s * (H - ke) * ({sumsq})'
            chk = sp.simplify(Rdet - sign * 2 * NN * (nn[k] if dim == 3 else 1) * sS * (HH - KE) * sum(x * x for x in nn))
        else:
            atom_args, atom_bind = '(u : Fin {dim} → ℝ) (s N : ℝ) (n : Fin {dim} → ℝ)'.format(dim=dim), 'u s N n'
            det_rhs = f'{sign} * 2 * N * {nk}s * ({sumsq})'
            chk = sp.simplify(Rdet - sign * 2 * NN * (nn[k] if dim == 3 else 1) * sS * sum(x * x for x in nn))
        assert chk == 0, (kind, dim, k, Rdet)
        ke_txt = '(' + ' + '.join(f'(U.{F[1 + j]} / U.rho) * (U.{F[1 + j]} / U.rho)' for j in range(dim)) + ') / 2'
        if kind == 'compressible':
            call = f'eigvecOf{suf} {uvec} ((U.energy + pressure P U) / U.rho) ({ke_txt}) s (nsq n) n'
        else:
            call = f'eigvecOf{suf} {uvec} s (nsq n) n'
        w(f"""
/-! ## 4. Directional eigenbasis{'' if dim == 2 else f' (variant {k}: independent when `n {k} ≠ 0`)'} -/

/-- Eigenvector matrix over atoms (`N` stands for `n·n`, `s` for the acoustic speed `|n| c`). Columns:
acoustic `∓` scaled by `N` (so no division by `N`), {'entropy, ' if kind == 'compressible' else ''}shear columns with
transverse `t` (`t · n = 0`), acoustic `±`. -/
def eigvecOf{suf} {atom_args} : Matrix (Fin {m}) (Fin {m}) ℝ :=
  {matrix_lit(rows)}

/-- Determinant over atoms (a polynomial identity). -/
theorem eigvecOf{suf}_det {atom_args} :
    (eigvecOf{suf} {atom_bind}).det = {det_rhs} := by
  rw [{lean_det(m)}]
  simp [eigvecOf{suf}]
  ring

/-- The transverse vectors of this variant are orthogonal to `n`. -/
theorem shear{suf}_orthogonal (n : Fin {dim} → ℝ) :
    {' ∧ '.join('(' + ' + '.join(f'({L(sp.sympify(t[j]))}) * n {j}' for j in range(dim)) + ') = 0' for t in SHEARS[dim][k])} := by
  {'refine ⟨?_, ?_⟩ <;> ring' if len(SHEARS[dim][k]) > 1 else 'ring'}

/-- The directional eigenvector matrix: atoms instantiated at the state, `N = n·n`. -/
noncomputable def dirEigvec{suf} (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (s : ℝ) :
    Matrix (Fin {m}) (Fin {m}) ℝ :=
  {call}
""")
        diag_full = '![' + ', '.join([f'proj n {Ulit} - s'] + [f'proj n {Ulit}'] * (m - 2) + [f'proj n {Ulit} + s']) + ']'
        hyps_c = '(hg : g ≠ 0) (hg1 : g - 1 ≠ 0) ' if kind == 'compressible' else ''
        Pg_ = '⟨g⟩' if kind == 'compressible' else '⟨vt⟩'
        args = (f"(g r {' '.join(mv)} E s : ℝ)" if kind == 'compressible' else f"(vt r {' '.join(mv)} s : ℝ)")
        hsX = f'radicand ⟨g⟩ {Ulit}' if kind == 'compressible' else 'vt * vt'
        if kind == 'compressible':
            pre_c = f"""  have hE : E = ({' + '.join(f'm{j} * m{j}' for j in range(dim))}) / (2 * r) +
      r * s ^ 2 / (g * (g - 1) * nsq n) := by
    simp only [radicand, pressure] at hs
    field_simp at hs ⊢
    first | linear_combination (-1 : ℝ) * hs | linear_combination hs | linarith
  subst hE
"""
            extra = 'pressure, '
        else:
            pre_c = """  have hv : vt * vt = s ^ 2 / nsq n := by rw [hs]; field_simp
  have hv2 : vt ^ 2 = s ^ 2 / nsq n := by rw [sq, hv]
"""
            extra = 'hv, hv2, '
        for c_ in range(m):
            w(f"""
theorem dir_col{suf}_{c_} (C : Coordinates) {args} (n : Fin {dim} → ℝ) (hr : r ≠ 0) {hyps_c}(hn : nsq n ≠ 0)
    (hs : s ^ 2 = nsq n * ({hsX})) :
    dirJac C {Pg_} n {Ulit} *ᵥ (fun i => dirEigvec{suf} {Pg_} n {Ulit} s i {c_}) =
      ({diag_full} {c_}) • (fun i => dirEigvec{suf} {Pg_} n {Ulit} s i {c_}) := by
{pre_c}  ext i
  fin_cases i <;>
    simp [Matrix.mulVec, dotProduct, {lean_sum(m)}, dirJac, {', '.join(f'{d}Jac, {d}FluxJacobianExprs' for d in D)},
      dirEigvec{suf}, eigvecOf{suf}, proj, {extra}{lean_sum(dim)}] <;>
    norm_num <;> field_simp <;> (try simp only [nsq, {lean_sum(dim)}]) <;> ring
""")
        hke = (f"(({'E'} + pressure ⟨g⟩ {Ulit}) / r - ({' + '.join(f'(m{j} / r) * (m{j} / r)' for j in range(dim))}) / 2)"
               if kind == 'compressible' else '')
        det_full = (f'{sign} * 2 * nsq n * {nk}s * {hke} * nsq n' if kind == 'compressible'
                    else f'{sign} * 2 * nsq n * {nk}s * nsq n')
        w(f"""
/-- Eigenbasis identity `J R = R diag(q - s, q, …, q + s)` with abstract `s`, `s² = (n·n) X`, and the
determinant of `R`. -/
theorem dir_eigen_core{suf} (C : Coordinates) {args} (n : Fin {dim} → ℝ) (hr : r ≠ 0) {hyps_c}(hn : nsq n ≠ 0)
    (hs : s ^ 2 = nsq n * ({hsX})) :
    dirJac C {Pg_} n {Ulit} * dirEigvec{suf} {Pg_} n {Ulit} s =
      dirEigvec{suf} {Pg_} n {Ulit} s * Matrix.diagonal {diag_full} ∧
    (dirEigvec{suf} {Pg_} n {Ulit} s).det = {det_full} := by
  refine ⟨mul_diagonal_of_cols fun j => ?_, ?_⟩
  · fin_cases j
    exacts [{', '.join(f"dir_col{suf}_{c_} C {'g' if kind == 'compressible' else 'vt'} r {' '.join(mv)}{' E' if kind == 'compressible' else ''} s n hr {'hg hg1 ' if kind == 'compressible' else ''}hn hs" for c_ in range(m))}]
  · rw [dirEigvec{suf}, eigvecOf{suf}_det]
    simp only [nsq, {lean_sum(dim)}]
    try ring
""")
    # diagonalization (∃ R)
    w('@@FILE:Basis@@')
    diag_p = '![' + ', '.join(['proj n U - √(nsq n * (' + X + '))'] + ['proj n U'] * (m - 2) +
                              ['proj n U + √(nsq n * (' + X + '))']) + ']'
    if kind == 'compressible':
        pre = f'''  obtain ⟨hg, hg1⟩ := gamma_ne_of_radicand_pos P U hX
  have hpos := (nsq_pos_iff n).2 hn
  have hs := Real.sq_sqrt (mul_pos hpos hX).le
  have hspos := Real.sqrt_pos.mpr (mul_pos hpos hX)
  obtain ⟨{', '.join(Ufields)}⟩ := U
  obtain ⟨g⟩ := P
'''
        core_args = lambda suf: f'dir_eigen_core{suf} C g r {" ".join(mv)} E _ n hr hg hg1 hpos.ne\' hs'
        nz = lambda extra: (f'have hk := H_sub_ke ⟨g⟩ {Ulit} hr hg1; simp only at hk; rw [hk]; '
                            f'simp [hg1, hspos.ne\', hpos.ne\', hX.ne\'{extra}]')
        hX_t = '(hX : 0 < radicand P U)'
    else:
        pre = f'''  have hpos := (nsq_pos_iff n).2 hn
  have hX : 0 < P.vt * P.vt := mul_self_pos.mpr hv
  have hs := Real.sq_sqrt (mul_pos hpos hX).le
  have hspos := Real.sqrt_pos.mpr (mul_pos hpos hX)
  obtain ⟨{', '.join(Ufields)}⟩ := U
  obtain ⟨vt⟩ := P
'''
        core_args = lambda suf: f'dir_eigen_core{suf} C vt r {" ".join(mv)} _ n hr hpos.ne\' hs'
        nz = lambda extra: f'simp [hspos.ne\', hpos.ne\'{extra}]'
        hX_t = '(hv : P.vt ≠ 0)'
    if dim == 2:
        body = f'''  obtain ⟨h1, h2⟩ := {core_args('')}
  exact ⟨_, h1, by rw [h2]; {nz('')}⟩'''
    else:
        body = f'''  by_cases k0 : n 0 ≠ 0
  · obtain ⟨h1, h2⟩ := {core_args('0')}
    exact ⟨_, h1, by rw [h2]; {nz(', k0')}⟩
  by_cases k1 : n 1 ≠ 0
  · obtain ⟨h1, h2⟩ := {core_args('1')}
    exact ⟨_, h1, by rw [h2]; {nz(', k1')}⟩
  have k2 : n 2 ≠ 0 := by
    intro h; apply hn; funext i; fin_cases i <;> simp_all
  obtain ⟨h1, h2⟩ := {core_args('2')}
  exact ⟨_, h1, by rw [h2]; {nz(', k2')}⟩'''
    w(f'''
/-- **Complete real eigenbasis** for `n ≠ 0`, `ρ ≠ 0` and {'`X > 0`' if kind == 'compressible' else '`vt ≠ 0`'}{'' if dim == 2 else ' (variant chosen by a nonzero component of `n`)'}. -/
theorem dir_diagonalization (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State) (hr : U.rho ≠ 0)
    (hn : n ≠ 0) {hX_t} :
    ∃ R : Matrix (Fin {m}) (Fin {m}) ℝ, dirJac C P n U * R = R * Matrix.diagonal {diag_p} ∧ R.det ≠ 0 := by
{pre}{body}

/-- The advective eigenvalue `q` has geometric multiplicity {m - 2} (= its algebraic multiplicity):
{m - 2} linearly independent eigenvectors{'' if kind == 'isothermal' else ' (entropy and shear)'}. -/
theorem dir_advective_eigenvectors (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State)
    (hr : U.rho ≠ 0) (hn : n ≠ 0) {hX_t} :
    ∃ w : Fin {m - 2} → (Fin {m} → ℝ), LinearIndependent ℝ w ∧ ∀ j, dirJac C P n U *ᵥ w j = proj n U • w j := by
  obtain ⟨R, hJR, hR⟩ := dir_diagonalization C P n U hr hn {'hX' if kind == 'compressible' else 'hv'}
  let f : Fin {m - 2} → Fin {m} := fun j => ⟨j.1 + 1, by omega⟩
  have hf : Function.Injective f := by
    intro a b h; ext; simpa [f] using congrArg Fin.val h
  refine ⟨fun j => fun i => R i (f j), subfamily_linearIndependent hR f hf, fun j => ?_⟩
  have := mulVec_col_of_mul_eq hJR (f j)
  rw [this]
  congr 1
  fin_cases j <;> rfl

/-- **Criterion for `n ≠ 0`, `ρ ≠ 0`:** `A(n)` is real-diagonalizable iff {'`X > 0`' if kind == 'compressible' else '`vt ≠ 0`'}. -/
theorem dir_diagonalizable_iff (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State)
    (hr : U.rho ≠ 0) (hn : n ≠ 0) :
    RealDiagonalizable (dirJac C P n U) ↔ {'0 < radicand P U' if kind == 'compressible' else 'P.vt ≠ 0'} := by
  have hpos := (nsq_pos_iff n).2 hn
  have h := diagonalizable_iff_of_charpoly (by norm_num) (fun μ => dir_det C P n U μ hr)
    (dir_ne_smul_one C P n U hn _) (fun hX => by
      {"have hX' : 0 < radicand P U := (mul_pos_iff_of_pos_left hpos).1 hX" if kind == 'compressible' else "have hX' : P.vt ≠ 0 := by intro h0; rw [h0] at hX; simp at hX"}
      obtain ⟨R, h1, h2⟩ := dir_diagonalization C P n U hr hn hX'
      exact realDiagonalizable_of_eigenbasis h2 h1)
  rw [h]
  {'exact mul_pos_iff_of_pos_left hpos' if kind == 'compressible' else 'rw [mul_pos_iff_of_pos_left hpos]; exact mul_self_pos'}
''')
    if kind == 'compressible':
        w(f'''
/-- **Under the generated `Valid`, for `n ≠ 0`:** `A(n)` is real-diagonalizable iff `p > 0`. -/
theorem dir_diagonalizable_iff_pressure_pos (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State)
    (h : Valid P U) (hn : n ≠ 0) :
    RealDiagonalizable (dirJac C P n U) ↔ 0 < pressure P U := by
  rw [dir_diagonalizable_iff C P n U ((valid_iff P U).1 h).1.1.ne' hn, radicand_pos_iff P U h]

/-- Under `Valid`: every direction has a real eigenbasis iff `p > 0` (the zero direction always does). -/
theorem all_directions_iff (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    (∀ n, RealDiagonalizable (dirJac C P n U)) ↔ 0 < pressure P U := by
  constructor
  · intro hall
    exact (dir_diagonalizable_iff_pressure_pos C P (Pi.single 0 1) U h (by simp)).1 (hall _)
  · intro hp n
    by_cases hn : n = 0
    · subst hn; exact (dir_zero C P U).2.2
    · exact (dir_diagonalizable_iff_pressure_pos C P n U h hn).2 hp

/-- Consistency with 001D: on a coordinate axis the directional criterion is the 001D criterion. -/
theorem dir_criterion_recovers_001D (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    {' ∧ '.join(f'((RealDiagonalizable (dirJac C P (Pi.single {j} 1) U) ↔ 0 < pressure P U) ↔ (RealDiagonalizable ({D[j]}Jac C P U) ↔ 0 < pressure P U))' for j in range(dim))} := by
  exact {anon([f'by rw [dirJac_single_{d}]' for d in D])}
''')
        Ub = lambda E: '⟨' + ', '.join(['1', '2'] + ['0'] * (dim - 1) + [E]) + '⟩'
        Cz = '⟨' + ', '.join(['0'] * dim) + '⟩'
        for tag, E, pv, rel in (('neg', '1', '-2 / 5', 'negative'), ('zero', '2', '0', 'zero')):
            w(f'''
/-- **{rel.capitalize()}-pressure boundary** (`ρ = 1`, `m = (2, 0…)`, `E = {E}`, `γ = 7/5`, `p = {pv}`): `Valid`, no real
eigenbasis in **any** nonzero direction, while `A(0) = 0` is diagonalizable. -/
theorem witness_{tag}_pressure :
    Valid ⟨7 / 5⟩ {Ub(E)} ∧ pressure ⟨7 / 5⟩ {Ub(E)} = {pv} ∧
    (∀ n, n ≠ 0 → ¬ RealDiagonalizable (dirJac {Cz} ⟨7 / 5⟩ n {Ub(E)})) ∧
    RealDiagonalizable (dirJac {Cz} ⟨7 / 5⟩ 0 {Ub(E)}) := by
  have hv : Valid ⟨7 / 5⟩ {Ub(E)} := by simp only [Valid, StateValid, ParametersValid]; norm_num
  have hp : pressure ⟨7 / 5⟩ {Ub(E)} = {pv} := by norm_num [pressure]
  refine ⟨hv, hp, fun n hn hd => ?_, (dir_zero _ _ _).2.2⟩
  have := (dir_diagonalizable_iff_pressure_pos _ _ n _ hv hn).1 hd
  rw [hp] at this; norm_num at this
''')
        w(f'''
/-- **Positive-pressure witness** (`E = 3`, `p = 2/5`): a real eigenbasis in every direction. -/
theorem witness_pos_pressure :
    Valid ⟨7 / 5⟩ {Ub('3')} ∧ pressure ⟨7 / 5⟩ {Ub('3')} = 2 / 5 ∧
    ∀ n, RealDiagonalizable (dirJac {Cz} ⟨7 / 5⟩ n {Ub('3')}) := by
  have hv : Valid ⟨7 / 5⟩ {Ub('3')} := by simp only [Valid, StateValid, ParametersValid]; norm_num
  have hp : pressure ⟨7 / 5⟩ {Ub('3')} = 2 / 5 := by norm_num [pressure]
  exact ⟨hv, hp, (all_directions_iff _ _ _ hv).2 (by rw [hp]; norm_num)⟩
''')
    else:
        Ub = '⟨' + ', '.join(['1', '2'] + ['0'] * (dim - 1)) + '⟩'
        Cz = '⟨' + ', '.join(['0'] * dim) + '⟩'
        w(f'''
/-- Under the generated `Valid`, every direction (including `n = 0`) has a real eigenbasis. -/
theorem dir_diagonalizable_of_valid (C : Coordinates) (P : Parameters) (n : Fin {dim} → ℝ) (U : State)
    (h : Valid P U) : RealDiagonalizable (dirJac C P n U) := by
  by_cases hn : n = 0
  · subst hn; exact (dir_zero C P U).2.2
  · exact (dir_diagonalizable_iff C P n U ((valid_iff P U).1 h).1.ne' hn).2 ((valid_iff P U).1 h).2.ne'

/-- **`vt = 0` boundary:** no real eigenbasis in any nonzero direction; `A(0) = 0` still diagonalizable. -/
theorem witness_vt_zero :
    (∀ n, n ≠ 0 → ¬ RealDiagonalizable (dirJac {Cz} ⟨0⟩ n {Ub})) ∧ RealDiagonalizable (dirJac {Cz} ⟨0⟩ 0 {Ub}) :=
  ⟨fun n hn hd => (dir_diagonalizable_iff _ _ n _ (by norm_num) hn).1 hd rfl, (dir_zero _ _ _).2.2⟩
''')
    # eigenbasis at the axes vs 001D
    for j in range(dim):
        var = 0 if dim == 2 else j
        suf = '' if dim == 2 else str(var)
        signs = axis_signs(kind, dim, var, j)
        assert signs is not None, (kind, dim, var, j)
        dg = '![' + ', '.join(str(x) for x in signs) + ']'
        w(f'''
/-- On the `{D[j]}` axis the directional eigenbasis{'' if dim == 2 else f' (variant {var})'} is the 001D `{D[j]}Eigvec` up to column signs {dg}. -/
theorem dirEigvec{suf}_single_{D[j]} (P : Parameters) (U : State) (s : ℝ) :
    dirEigvec{suf} P (Pi.single {j} 1) U s = {D[j]}Eigvec P U s * Matrix.diagonal {dg} := by
  ext a b
  fin_cases a <;> fin_cases b <;>
    simp [dirEigvec{suf}, eigvecOf{suf}, {D[j]}Eigvec, proj, nsq, Pi.single_apply, {lean_sum(dim)}, Matrix.mul_diagonal] <;> ring
''')
    # rho = 0
    w('@@FILE:RhoZero@@')
    w('''
/-! ## ρ = 0: the totalised Lean flux

On its intended domain (`ρ > 0`, or `ρ ≠ 0`) the published flux is a rational map. Lean evaluates
`x / 0 = 0`, so the definitions also give a *totalised* function on all of `Fin m → ℝ`. The
theorems below concern that totalised Lean function: its transverse momentum component
`m_d m_t / ρ` is discontinuous at **every** state with `ρ = 0`, so the coordinate flux, and hence
the directional flux along that axis, is differentiable at no such state. The hypothesis `ρ ≠ 0`
in the derivative theorems therefore cannot be dropped. -/
''')
    for j in range(dim):
        d = D[j]
        t = 1 if j == 0 else 0
        ci = t + 1           # flux component index of m_t
        dj, tj = j + 1, t + 1   # state indices of m_d, m_t
        def stv(vals):
            return '⟨' + ', '.join(vals) + '⟩'
        def state(rho, md, mt):
            vals = ['0'] * m
            vals[0] = rho
            for jj in range(dim):
                vals[1 + jj] = f'U.{F[1 + jj]}'
            vals[dj] = md
            vals[tj] = mt
            if kind == 'compressible':
                vals[-1] = 'U.energy'
            return stv(vals)
        w(f'''
theorem {d}_not_differentiableAt_rho_zero (C : Coordinates) (P : Parameters) (U : State) (h0 : U.rho = 0) :
    ¬ DifferentiableAt ℝ ({d}FluxMap C P) (ofState U) := by
  intro hd
  have hc : ContinuousAt (fun v => {d}FluxMap C P v {ci}) (ofState U) :=
    (continuous_apply {ci}).continuousAt.comp hd.continuousAt
  have hcont : ∀ g : ℝ → State, (∀ i, Continuous fun t => ofState (g t) i) → ContinuousAt (fun t => ofState (g t)) 0 :=
    fun g hg => (continuous_pi hg).continuousAt
  by_cases ha : U.{F[dj]} = 0 <;> by_cases hb : U.{F[tj]} = 0
  · -- m_d = m_t = 0: along (t², …, t, …, t, …) the component is 1, its value at ρ = 0 is 0
    refine not_continuousAt_of_curve _ (fun t => ofState {state('t ^ 2', 't', 't')}) _ (fun _ => 1)
      (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> fun_prop) (by funext i; fin_cases i <;> simp [ofState, h0, ha, hb])
      continuousAt_const (by simp [{d}FluxMap, {d}FluxExprs, ha, hb, h0]) (fun t ht => ?_) hc
    have := ht.ne'; simp [{d}FluxMap, {d}FluxExprs]; field_simp
  · -- m_d = 0, m_t ≠ 0: along (t², …, t, …) the component times t tends to m_t
    refine not_continuousAt_of_curve_mul _ (fun t => ofState {state('t ^ 2', 't', f'U.{F[tj]}')}) _ (fun t => t)
      (fun _ => U.{F[tj]}) (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> fun_prop)
      (by funext i; fin_cases i <;> simp [ofState, h0, ha]) continuousAt_id rfl continuousAt_const hb (fun t ht => ?_) hc
    have := ht.ne'; simp [{d}FluxMap, {d}FluxExprs]; field_simp
  · -- m_d ≠ 0, m_t = 0
    refine not_continuousAt_of_curve_mul _ (fun t => ofState {state('t ^ 2', f'U.{F[dj]}', 't')}) _ (fun t => t)
      (fun _ => U.{F[dj]}) (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> fun_prop)
      (by funext i; fin_cases i <;> simp [ofState, h0, hb]) continuousAt_id rfl continuousAt_const ha (fun t ht => ?_) hc
    have := ht.ne'; simp [{d}FluxMap, {d}FluxExprs]; field_simp
  · -- m_d ≠ 0, m_t ≠ 0: along (t, …) the component times t is m_d m_t
    refine not_continuousAt_of_curve_mul _ (fun t => ofState {state('t', f'U.{F[dj]}', f'U.{F[tj]}')}) _ (fun t => t)
      (fun _ => U.{F[dj]} * U.{F[tj]}) (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> fun_prop)
      (by funext i; fin_cases i <;> simp [ofState, h0]) continuousAt_id rfl continuousAt_const (mul_ne_zero ha hb) (fun t ht => ?_) hc
    have := ht.ne'; simp [{d}FluxMap, {d}FluxExprs]; field_simp

/-- The directional flux along the `{d}` axis inherits this: `ρ ≠ 0` cannot be dropped from `dir_hasFDerivAt`. -/
theorem dir_single_{d}_not_differentiableAt_rho_zero (C : Coordinates) (P : Parameters) (U : State) (h0 : U.rho = 0) :
    ¬ DifferentiableAt ℝ (dirFluxMap C P (Pi.single {j} 1)) (ofState U) := by
  rw [dirFluxMap_single_{d}]; exact {d}_not_differentiableAt_rho_zero C P U h0
''')
    return split_files(''.join(out), model, Model, dim)


def split_files(text, model, Model, dim):
    import re as _re
    segs = _re.split(r'@@FILE:(\w+)@@', text)
    core = segs[0]
    opens = '\n'.join(l for l in core.split('\n') if l.startswith('open '))
    files = {f'{Model}.lean': core + f'\nend RLTDirectional.{model}\n'}
    eigen = []
    for name, body in zip(segs[1::2], segs[2::2]):
        if name.startswith('Eigen'):
            imports = f'import RLTDirectional.{Model}\n'
            eigen.append(f'RLTDirectional.{Model}{name}')
        elif name == 'Basis':
            imports = ''.join(f'import {e}\n' for e in eigen)
        else:
            imports = f'import RLTDirectional.{Model}\n'
        doc = (f'/-! RLT-LANYON-001E, `{model}`, part `{name}`. Generated by `gen_directional.py`; do not edit.\n'
               f'Split from the model module to bound per-process memory. -/\n\n')
        files[f'{Model}{name}.lean'] = (imports + HEADER_OPTS + doc + f'namespace RLTDirectional.{model}\n\n'
                                        + opens + '\n' + body + f'\nend RLTDirectional.{model}\n')
    return files


TARGETS = {
    'IsothermalEuler2D.lean': lambda: emit('isothermal', 2),
    'IsothermalEuler3D.lean': lambda: emit('isothermal', 3),
    'CompressibleEuler2D.lean': lambda: emit('compressible', 2),
    'CompressibleEuler3D.lean': lambda: emit('compressible', 3),
}


def main():
    check = '--check' in sys.argv
    bad = 0
    texts = {}
    for f in TARGETS.values():
        texts.update(f())
    for fn, text in texts.items():
        path = os.path.join(OUT, fn)
        if check:
            same = os.path.exists(path) and open(path).read() == text
            print(f'{fn}: {"identical" if same else "DIFFERS"}')
            bad += not same
        else:
            open(path, 'w').write(text)
            print(f'wrote {fn}')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
