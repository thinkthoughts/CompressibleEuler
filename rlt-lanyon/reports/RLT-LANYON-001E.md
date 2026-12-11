# RLT-LANYON-001E — Arbitrary-Direction Hyperbolicity

**Status (2026-12-10):**
- All seven stage questions are PROVED. None is REFUTED or left OPEN in its stated scope. Two 001D OPEN items close: OPEN-D2 (arbitrary direction) and OPEN-D1 (ρ = 0), the latter for the 001D derivative theorems.
- Kernel-checked theorems: 203 new (`RLTDirectional`). Together with 001D's 211, that makes 414 audited theorems, each depending only on `propext`, `Classical.choice` and `Quot.sound`.
- SymPy oracle (a separate evidence class): agrees on all four models, with 70 exact sample cases.
- Lean mutation runs: 7 of 7 PASS (2 controls and 5 mutants).
- Six OPEN items remain (§8).
- Fresh GitHub clone of `7cbf764` with an empty `.lake`: ALL REQUIRED 001E CHECKS PASSED in 39 min (`directional/evidence/verify-001e-fresh-clone-7cbf764.log`). Independent VPS replay: pending.
- Upstream: no issue or PR.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design, Lean proofs, tooling and this report. Disclosed per rlt-fro.now/attribution/.

**Pins:**
- Upstream `a736aa5f8b17efd225c4692404e2442361d06729`, unchanged.
- Branch `rlt-lanyon-001`, starting from `0f96e711046b35201c3caf8632a5aa2fd4e15d07` (001D).
- 001A–001D sources, statements and reports byte-identical; verify-001e.sh checks this.
- The correspondence lakefile gains one appended library, `RLTDirectional`.
- Lean / Mathlib v4.32.0, unchanged.

## 1. Setting

For `n ∈ ℝ^d` (d = 2 or 3), the generated modules `RLTDirectional.<model>` define three objects. All three are built from the unchanged published Jacobians and fluxes, as read field by field in 001D:
- `dirJac C P n U = Σ nᵢ Aᵢ`;
- `dirFluxMap C P n = Σ nᵢ Fᵢ`;
- `proj n U = q = n·u`.

`nsq n = r = n·n` (`RLTDirectional.nsq`), and `nsq_pos_iff` gives `0 < n·n ↔ n ≠ 0`. No statement or definition divides by |n|.

Every result quantifies over all `n : Fin d → ℝ`. Unit, non-unit, axis-aligned, partly zero and zero vectors are therefore all instances. Where a hypothesis `n ≠ 0` appears, it is necessary (§6).

`X` denotes `radicand P U = γp/ρ` (compressible, from 001D) or `vt·vt` (isothermal); `m` is the matrix size.

## 2. Results

| | Compressible 2D (m = 4) | Compressible 3D (m = 5) | Isothermal 2D (m = 3) | Isothermal 3D (m = 4) |
|---|---|---|---|---|
| A(n) = DF(n, ·) | ρ ≠ 0, every n | same | same | same |
| det(A(n) − μI) | `(μ−q)²((μ−q)² − rX)` | `−(μ−q)³((μ−q)² − rX)` | `−(μ−q)((μ−q)² − r vt²)` | `(μ−q)²((μ−q)² − r vt²)` |
| Real eigenbasis, n ≠ 0 | ⇔ X > 0; under `Valid` ⇔ p > 0 | same | ⇔ vt ≠ 0; `Valid` suffices | same |
| n = 0 | A(0) = 0, diagonalizable | same | same | same |
| ρ = 0 (totalised Lean flux) | differentiable at no such state | same | same | same |

**Stage questions:**

| ID | Question | Status | Principal declarations (`RLTDirectional.<model>.`) |
|---|---|---|---|
| Q1 | A(n) is the Fréchet derivative of F(n, ·) | PROVED, ρ ≠ 0, every n | `dir_hasFDerivAt`, `dir_fderiv` |
| Q2 | Conjectured characteristic polynomial | PROVED as stated, from the published matrices | `dir_det` |
| Q3 | Compressible: `Valid`, n ≠ 0 ⇒ (diagonalizable ⇔ p > 0) | PROVED | `dir_diagonalizable_iff_pressure_pos`, `all_directions_iff` |
| Q4 | Isothermal: ρ ≠ 0, n ≠ 0 ⇒ (diagonalizable ⇔ vt ≠ 0); `Valid` suffices | PROVED | `dir_diagonalizable_iff`, `dir_diagonalizable_of_valid` |
| Q5 | A(0) = 0 and is diagonalizable | PROVED, for every state including ρ = 0 | `dir_zero` |
| Q6 | Explicit eigenbasis; advective geometric multiplicity m − 2 | PROVED | `dir_diagonalization`, `dir_eigen_core*`, `eigvecOf*_det`, `dir_advective_eigenvectors`, `shear*_orthogonal` |
| Q7 | 001D OPEN-D1: ρ ≠ 0 necessary for the derivative theorems | PROVED | `{x,y,z}_not_differentiableAt_rho_zero`, `dir_single_*_not_differentiableAt_rho_zero`, `isothermal_euler_1d.x_not_differentiableAt_rho_zero` |

**What is proved, conditional, refuted and open:**
- **Unconditional theorems, given only ρ ≠ 0:** Q1, Q2, the roots, and the degenerate-case factorisation.
- **Conditional theorems with exact necessary-and-sufficient hypotheses:** Q3, Q4 and Q6.
- **Counterexamples:** §5 and §6.
- **Open problems:** §8.

## 3. Characteristic polynomial and multiplicities

`dir_det` proves the conjectured formula for every n and every state with ρ ≠ 0. The proof expands the Leibniz determinant of the actual `n₀A_x + n₁A_y (+ n₂A_z)`, using 001D's `det_fin_four` and `det_fin_five`. No general Euler identity is assumed.

**Multiplicities:**
- `dir_roots`: `q ∓ √(rX)` and `q` are roots for every n.
- `dir_det_split_iff`: for n ≠ 0, the polynomial equals `(−1)^m (μ − (q−s))(μ − q)^{m−2}(μ − (q+s))`, with `s = √(rX)`, exactly when X ≥ 0.
- `dir_acoustic_separated_iff`: for n ≠ 0, the acoustic roots are simple, `q − s < q < q + s`, exactly when X > 0.
- `dir_det_degenerate`: when `rX = 0` (n = 0, X = 0, or both), the polynomial is `(−1)^m (μ − q)^m`, a single root of multiplicity m.

**Oracle finding (not Lean-proved; OPEN-E3).** At n ≠ 0 and X = 0, the geometric multiplicity of q is m − 2 for the compressible models and m − 1 for the isothermal models. The first version of the oracle predicted m − 1 for all four; the compressible samples refuted that. The Lean results cover non-diagonalizability at X = 0, which needs no geometric count.

## 4. Eigenbasis and its relation to 001D

**Construction.** `eigvecOf*` is stated over atoms u, H, ke, s and N = n·n. Its columns follow the order `q − s, q, …, q, q + s`:
- **Acoustic:** `(N, N u ∓ s n, N H ∓ s q)`. These are the usual normalized vectors multiplied by N, so no fraction s/N appears.
- **Entropy:** `(1, u, |u|²/2)`, compressible only.
- **Shear:** `(0, t, t·u)` for transverse vectors t with `t·n = 0` (`shear*_orthogonal`).

**Shear vectors and zero components.**
- **2D:** `t = (−n₁, n₀)`.
- **3D:** two transverse vectors from one of three variants, chosen by a nonzero component of n:
  - variant 0 (n₀ ≠ 0): `(−n₁, n₀, 0)` and `(−n₂, 0, n₀)`;
  - variant 1 (n₁ ≠ 0): `(n₁, −n₀, 0)` and `(0, −n₂, n₁)`;
  - variant 2 (n₂ ≠ 0): `(n₂, 0, −n₀)` and `(0, n₂, −n₁)`.

  `dir_diagonalization` does the case split, so directions with vanishing components, such as `(0, 0, −3)` or `(0, 2, −1)`, are covered without special treatment.

**Determinant (a polynomial identity over the atoms):** `det R = σ · 2 N [nₖ] s (H − ke) (n·n)`, or `σ · 2 N [nₖ] s (n·n)` for the isothermal models.
- `H_sub_ke` gives `H − ke = X/(γ − 1)`.
- `det R ≠ 0` then follows from n ≠ 0, nₖ ≠ 0 and X > 0.
- The hypotheses γ ≠ 0 and γ ≠ 1 come from X > 0 (`gamma_ne_of_radicand_pos`, 001D).

**Eigen-equations and the advective eigenspace.**
- Each column eigen-equation is its own theorem (`dir_col*_j`).
- `mul_diagonal_of_cols` assembles them into `A(n) R = R diag(…)`.
- `dir_advective_eigenvectors` extracts the m − 2 advective columns and proves them linearly independent eigenvectors for q (`subfamily_linearIndependent`). The geometric multiplicity therefore equals the algebraic multiplicity.

**Relation to 001D.**
- `dirJac_single_{x,y,z}`, `dirFluxMap_single_*` and `proj_single_*` reduce the directional objects to 001D's on each axis.
- `dirEigvec*_single_*` shows the directional eigenbasis on an axis equals 001D's `xEigvec`/`yEigvec`/`zEigvec` up to a column-sign diagonal. The sign is −1 on the shear column on the y axis of both 2D models, and +1 everywhere else.
- `dir_criterion_recovers_001D` shows the directional criterion specialises to the 001D criterion.

## 5. Pressure and vt boundaries (Lean witnesses)

**Compressible**, at ρ = 1, m = (2, 0, …), γ = 7/5:

| Witness | E | p | Result |
|---|---|---|---|
| `witness_pos_pressure` | 3 | 2/5 | `Valid`; real eigenbasis in every direction |
| `witness_neg_pressure` | 1 | −2/5 | `Valid`; no real eigenbasis for any n ≠ 0; A(0) diagonalizable |
| `witness_zero_pressure` | 2 | 0 | `Valid`; no real eigenbasis for any n ≠ 0; A(0) diagonalizable |

**Isothermal:** `witness_vt_zero` (vt = 0, ρ = 1) has no real eigenbasis for any n ≠ 0, while A(0) is diagonalizable.

The general theorems cover every n ≠ 0, not only sampled directions.

## 6. Refutations of the unqualified criteria (`Refutations.lean`)

- `C2/C3.criterion_needs_nonzero_direction`: without n ≠ 0, "diagonalizable ⇔ p > 0" fails, because A(0) is diagonalizable at p = −2/5.
- `I2/I3.criterion_needs_nonzero_direction`: the isothermal criterion fails the same way at vt = 0.
- `I2.rho_ne_zero_not_sufficient` (n = (3, −4), non-unit) and `I3.rho_ne_zero_not_sufficient` (n = (0, 0, −3), with zero components): ρ ≠ 0 and n ≠ 0 do not suffice without vt ≠ 0.

## 7. ρ = 0 (001D OPEN-D1)

**Two objects need distinguishing.**
- On its intended domain, the published flux is a rational map; ρ = 0 lies outside that domain. No claim is made about the rational map there.
- Lean evaluates `x/0 = 0`, so the published definitions also define a *totalised* function on all of `Fin m → ℝ`. The theorems in this section concern that function. They do not rely on Lean's convention to manufacture differentiability; they show its absence.

**Result.** The transverse momentum component `m_d m_t / ρ` of each coordinate flux is discontinuous at every state with ρ = 0, for every parameter value. Each case uses an explicit curve:
- `m_d m_t ≠ 0`: along `(t, …)`, the component times t equals `m_d m_t`.
- One of `m_d`, `m_t` is zero: along `(t², …, t, …)`, the component times t equals the nonzero momentum.
- Both are zero: along `(t², t, t, …)`, the component equals 1, while its value at ρ = 0 is 0.

The generic lemmas are `not_continuousAt_of_curve_mul` and `not_continuousAt_of_curve`.

**Consequences:**
- `{x,y,z}_not_differentiableAt_rho_zero` holds for all 10 multidimensional directions.
- `isothermal_euler_1d.x_not_differentiableAt_rho_zero` uses the momentum flux `m(m/ρ) + ρvt²` with curves `(t, m)` and `(t², t)`.
- `dir_single_*_not_differentiableAt_rho_zero` gives the same result for the directional flux along each axis.

The hypothesis ρ ≠ 0 therefore cannot be dropped from any 001D derivative theorem or from `dir_hasFDerivAt`.

**Still open:**
- **Non-axis directions (OPEN-E1):** the directional flux at a non-axis n ≠ 0 mixes components, so the single-component argument does not transfer directly.
- **Compressible 1D (OPEN-E2):** the 001A flux has no transverse component, and the γ-dependent cancellations need a case split. It lies outside the 001D theorems.

## 8. Evidence, coverage and OPEN items

**SymPy oracle** (`oracle_directional.py`; `report/oracle-directional.json`). Using the 001B reader, it checks three things:
- **E1:** A(n) equals the SymPy Jacobian of F(n, ·), with n symbolic.
- **E2:** the conjectured characteristic polynomial, with n and the state symbolic.
- **E3:** 70 exact cases spanning coordinate unit vectors, non-axis unit vectors (3/5, 4/5) and (1/3, 2/3, 2/3), non-unit (3, −4) and (1, −2, 2), partly zero (0, 2), (0, 2, −1) and (0, 0, −3), and the zero vector. They cover p > 0, p = 0 and p < 0, and vt = 1 and vt = 0. Each case compares eigenvalues, algebraic and geometric multiplicities, and diagonalizability against the prediction.

All agree, after the m − 2 correction in §3.

**Mutations** (`mutation_check.py`; `report/mutations-001e.json`). Each run assembles the generated parts of one model into a scratch file, applies one textual change to a 001E definition, and records which theorems Lean rejects. A theorem counts as rejected if it errors or depends on `sorryAx`.

| Run | Change | Rejected (selected) | Still accepted (selected) |
|---|---|---|---|
| control c2d | none | 0 of 34 | all |
| Jacobian coefficient | `n₁A_y` → `n₁A_x` | derivative, det, roots, all columns, criterion (22) | `dir_zero`, x-axis reduction, `eigvecOf_det`, `H_sub_ke` |
| projected velocity | q uses u_x for the y component | det, roots, all columns, criterion, `proj_single_y` (18) | derivative, `dir_ne_smul_one`, `eigvecOf_det` |
| shear vector | t = (n₁, n₀) | shear column, `eigvecOf_det`, y-axis relation, criterion (12) | other three columns, det, derivative |
| acoustic scaling | `s n` → `N s n` in the ∓ column | that column, `eigvecOf_det`, criterion (11) | other columns, det |
| control i3d | none | 0 of 25 | all |
| duplicated shear, i3d variant 0 | second shear vector = first | `eigvecOf0_det`, `dir_eigen_core0` (2) | all four column eigen-equations, det |

The last run is the independence check: the columns stay eigenvectors, and only the determinant, and hence the basis claim, is rejected.

**Coverage** (`report/coverage-001e.json`):
- questions: 7 PROVED;
- property cells: 40 PASS (10 per model);
- refutations: 6 PASS;
- oracle cases: 70 agree;
- mutation runs: 7 PASS;
- FAIL: 0.

| OPEN | Class | Item |
|---|---|---|
| OPEN-E1 | mathematical | ρ = 0 for the directional flux at a non-axis n ≠ 0 |
| OPEN-E2 | mathematical | ρ = 0 for the compressible 1D flux of 001A |
| OPEN-E3 | mathematical (oracle-only) | Geometric multiplicity of q at X = 0 (m − 2 compressible, m − 1 isothermal) |
| OPEN-E4 | by design | IEEE-754 / published C behaviour |
| OPEN-E5 | by design | Physical validation |
| OPEN-E6 | process | Independent VPS replay of 001E |

## 9. Reproduction

```
bash rlt-lanyon/scripts/verify-001e.sh                    # required checks
bash rlt-lanyon/scripts/verify-001e.sh --full-regression  # also verify-001b/c/d.sh
```

| Stage | What it checks |
|---|---|
| [S] | Upstream, 001A, 001B/001C and 001D byte identity; lakefile append-only |
| [F] | No forbidden constructs |
| [G] | Both generators reproduce their committed output |
| [O] | Both oracles reproduce their reports |
| [K] | Builds; the directional parts are built one module per process |
| [A] | Axiom audit of 414 theorems |
| [R] | 001B/001C test suites |
| [M] | Mutation runs reproduced |
| [C] | Coverage report reproduced, and the matrix printed |

**Memory.** The generator splits each model into core, eigenbasis-variant, basis and ρ = 0 modules. The compressible 3D module, compiled as one file, exceeded the 7 GB workspace limit; the split modules each compile in under 2 minutes.

**Runs:**
- Development run: ALL REQUIRED 001E CHECKS PASSED in 7 min 25 s (`directional/evidence/verify-001e-dev.log`).
- Fresh-clone replay of `7cbf764` from an empty `.lake` (Mathlib from cache): ALL REQUIRED 001E CHECKS PASSED in 39 min 0 s (`directional/evidence/verify-001e-fresh-clone-7cbf764.log`). `7cbf764` contains all 001E code. The commit after it adds only this log and the status lines in this report.

## 10. Recommended next stage

**RLT-LANYON-001F — degenerate Jordan structure (OPEN-E3).** The aim is to prove the oracle's finding in Lean. At n ≠ 0 and X = 0, the q-eigenspace has dimension exactly m − 2 for the compressible models and m − 1 for the isothermal models, and the Jordan form follows.

Together with OPEN-E1, this would complete the mathematical picture of where the published Euler systems lose hyperbolicity, before any floating-point stage.
