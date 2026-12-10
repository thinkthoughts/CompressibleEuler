# RLT-LANYON-001D — Multidimensional Hyperbolicity

**Status (2026-12-10):**
- All five mathematical obligations left OPEN by 001C are PROVED; none is REFUTED.
- Ten additional derivative obligations, one per multidimensional coordinate direction, are PROVED. They are counted separately below.
- Kernel-checked theorems: 211, each depending only on `propext`, `Classical.choice` and `Quot.sound`. There are 12 kernel-checked refutations of stronger or weaker variants.
- SymPy oracle (a separate evidence class): agrees on all 11 directions of the six models.
- Lean mutation runs: 9 of 9 PASS (1 control and 8 mutants of published definitions).
- Fresh GitHub clone of `51644f1` with an empty `.lake`: ALL REQUIRED 001D CHECKS PASSED in 20 min 13 s (`hyperbolicity/evidence/verify-001d-fresh-clone-51644f1.log`). Independent VPS replay: pending.
- Upstream: no issue or PR.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design, Lean proofs, tooling and this report. Disclosed per rlt-fro.now/attribution/.

**Pins:**
- Upstream `a736aa5f8b17efd225c4692404e2442361d06729`, unchanged.
- Branch `rlt-lanyon-001`, starting from 001C at `2b7d23d`.
- 001A files byte-identical to `7fbadde`.
- 001B/001C sources, generated modules and reports byte-identical to `2b7d23d`. The single exception is `correspondence/lean/lakefile.toml`, which gains one appended library (`RLTHyperbolicity`); verify-001d.sh checks the prefix byte for byte.
- Lean / Mathlib v4.32.0, the toolchain of 001A–001C.

## 1. Results

Throughout:
- `J` is the published flux Jacobian for one coordinate direction.
- `u` is the momentum in that direction divided by ρ.
- `X` is the radicand under `Real.sqrt` in the published speeds, `X = γ p / ρ`.
- `p = (γ − 1)(E − ½|m|²/ρ)`.

Every statement concerns the upstream definitions themselves. The Jacobian matrices are read field by field from `xFluxJacobianExprs`, `yFluxJacobianExprs` and `zFluxJacobianExprs`, and the speeds are the published `lambdaN` fields.

| Model, directions | Derivative | Published speeds are eigenvalues | Characteristic polynomial | Real eigenbasis | Exact criterion |
|---|---|---|---|---|---|
| compressible 2D (x, y) | ρ ≠ 0 | every ρ ≠ 0 | `(μ−u)²((μ−u)²−X)`; equals `∏(μ−λᵢ)` ⇔ X ≥ 0 | ρ ≠ 0, X > 0 | ρ ≠ 0: diagonalizable ⇔ X > 0. Under `Valid`: ⇔ p > 0 |
| compressible 3D (x, y, z) | ρ ≠ 0 | every ρ ≠ 0 | `−(μ−u)³((μ−u)²−X)`; equals `−∏(μ−λᵢ)` ⇔ X ≥ 0 | ρ ≠ 0, X > 0 | same as 2D |
| isothermal 1D (x) | ρ ≠ 0 (new) | from 001C | from 001C | ρ ≠ 0, vt ≠ 0 | ρ ≠ 0: ⇔ vt ≠ 0. `Valid` suffices |
| isothermal 2D (x, y) | ρ ≠ 0 | every ρ ≠ 0 | `−∏(μ−λᵢ)` | ρ ≠ 0, vt ≠ 0 | ρ ≠ 0: ⇔ vt ≠ 0. `Valid` suffices |
| isothermal 3D (x, y, z) | ρ ≠ 0 | every ρ ≠ 0 | `∏(μ−λᵢ)` (u double) | ρ ≠ 0, vt ≠ 0 | ρ ≠ 0: ⇔ vt ≠ 0. `Valid` suffices |

**Answer to the compressible question (objective 2.5).** Under the generated `Valid`, positive pressure is both necessary and sufficient for real diagonalizability, in every direction of both models. This is `{x,y,z}_diagonalizable_iff_pressure_pos`, combined per model in `all_directions_diagonalizable_iff`.

**Two kernel-checked witnesses show the condition is sharp:**
- `Valid` with p = −2/5 (ρ = 1, momentum 2 along the direction, E = 1, γ = 7/5) has no real eigenbasis.
- `Valid` with p = 0 (E = 2) has no real eigenbasis either.

The result matches 001C's compressible 1D finding, now for all six compressible directions.

**Strict hyperbolicity is a separate property from real diagonalizability.**
- Every multidimensional published list repeats `u` (`{d}_repeated`), so pairwise-distinct speeds hold at no state (`Refutations.*.never_strictly_hyperbolic`).
- Repeated speeds coexist with a complete eigenbasis: `Refutations.C2.diagonalizable_with_repeated_speeds` gives a `Valid` state with p > 0 whose Jacobian is diagonalizable, with λ₂ = λ₃.
- The property that holds exactly when p > 0 is separation of the acoustic speeds from the advection speed: λ₁ < λ₂ and λₙ₋₁ < λₙ (`{d}_acoustic_separated_iff`).

**Two further findings about the published definitions:**
- The published speeds are always roots of the characteristic polynomial, for every ρ ≠ 0 and not only for admissible states (`{d}_roots`). When X < 0, Lean's `Real.sqrt` returns 0, the published acoustic speeds collapse to `u`, and `u` is a root of multiplicity at least n − 2. Read as a complete list *with multiplicity*, the published list is correct exactly when X ≥ 0 (`{d}_det_eq_prod_iff`; refutation `Refutations.C2.factorisation_needs_nonneg_radicand`).
- The published wave-speed estimates `mu1 … mun` coincide definitionally with the eigenvalue lists in all ten directions (`{d}_mu_eq_lambda`). The hyperbolicity results therefore apply to the speeds that the published schemes use.

## 2. The five original obligations

| 001C item | Model | Status | Principal declarations |
|---|---|---|---|
| 001C-OPEN-M1: Jacobian = derivative of the flux | isothermal 1D | PROVED | `RLTHyperbolicity.isothermal_euler_1d.x_hasFDerivAt`, `x_fderiv`, `x_hyperbolic_of_valid`, `x_diagonalizable_iff` |
| 001C-OPEN-M2: listed eigenvalues; diagonalizability under Valid and p > 0 | compressible 2D | PROVED (necessary and sufficient) | `{x,y}_roots`, `{x,y}_det`, `{x,y}_diagonalizable_iff_pressure_pos`, `all_directions_diagonalizable_iff` |
| 001C-OPEN-M3: same | compressible 3D | PROVED (necessary and sufficient) | `{x,y,z}_…`, `all_directions_diagonalizable_iff` |
| 001C-OPEN-M4: listed eigenvalues; diagonalizability | isothermal 2D | PROVED | `{x,y}_roots`, `{x,y}_det`, `{x,y}_diagonalizable_of_valid`, `all_directions_diagonalizable` |
| 001C-OPEN-M5: same | isothermal 3D | PROVED | `{x,y,z}_…`, `all_directions_diagonalizable` |

**Isothermal 1D connection.** The derivative is stated for 001C's `RLTValidity.Admissibility.IsothermalEuler1D.jacMatrix`, unchanged. `x_hyperbolic_of_valid` then combines four results under `Valid`:
- the derivative proved here;
- 001C's `charEq_iff` (the real roots are exactly the published speeds);
- 001C's `strictly_ordered`;
- 001C's diagonalization.

**Additional derivative obligations (counted separately).** The meaning of each multidimensional Jacobian also needed its own derivative theorem. `{d}_hasFDerivAt` is proved for all 10 directions, with ρ ≠ 0 as the only hypothesis.

## 3. Statement fidelity

Every direction `d` of every model carries the same family of theorems. Generated modules state them field by field against the upstream names. "Substantive" means the proof does real mathematical work; "definitional" means the statement holds by `rfl` from the upstream definitions.

| Declaration (`RLTHyperbolicity.<model>.`) | Upstream definitions used | Property | Hypotheses | Kind |
|---|---|---|---|---|
| `d_hasFDerivAt`, `d_hasFDerivAt_state`, `d_fderiv` | `dFluxExprs`, `dFluxJacobianExprs` | Jacobian = Fréchet derivative of the flux on `Fin n → ℝ` | ρ ≠ 0 | substantive |
| `d_det` | `dFluxJacobianExprs` (and `dFluxJacobianEigenExprs` for isothermal) | `det(J − μI)` factored for all μ | ρ ≠ 0 | substantive |
| `d_det_eq_prod_iff` (compressible) | `dFluxJacobianExprs`, `dFluxJacobianEigenExprs` | the characteristic polynomial equals `c∏(μ−λᵢ)` over the published list ⇔ X ≥ 0 | ρ ≠ 0 | substantive |
| `d_roots` | both | each published λᵢ solves `det(J − λᵢI) = 0` | ρ ≠ 0 | substantive |
| `d_eigen_core` / `d_eigen` | `dFluxJacobianExprs` | `J R = R diag(…)` with an explicit `R`; `det R = ±2s³/(γ−1)` (compressible) or `±2vt` (isothermal) | ρ ≠ 0, γ ≠ 0, γ ≠ 1, s² = X (compressible) | substantive |
| `d_diagonalization`, `d_eigenpairs` | both | complete real eigenbasis for the published speeds; each column is a nonzero eigenvector | ρ ≠ 0, X > 0 (compressible); ρ ≠ 0, vt ≠ 0 (isothermal) | substantive |
| `d_diagonalizable_iff` | `dFluxJacobianExprs` | `RealDiagonalizable J ⇔ X > 0` (compressible) or `⇔ vt ≠ 0` (isothermal) | ρ ≠ 0 | substantive |
| `d_diagonalizable_iff_pressure_pos` | + generated `Valid` | `⇔ p > 0` | `Valid` | substantive |
| `d_diagonalizable_of_valid` (isothermal) | + generated `Valid` | eigenbasis | `Valid` | substantive |
| `d_acoustic_separated_iff` / `d_ordered` | `dFluxJacobianEigenExprs`, `Valid` | acoustic separation ⇔ p > 0 / holds under `Valid` | `Valid` | substantive |
| `d_valid_not_diagonalizable`, `d_valid_zero_pressure_not_diagonalizable`, `d_vt_zero_not_diagonalizable` | all | counterexamples at explicit states | none | substantive |
| `d_lambda_eq`, `d_mu_eq_lambda`, `d_repeated` | `dFluxJacobianEigenExprs`, `dWaveSpeedExprs` | published speeds are `u ∓ √X` and `u`; μ = λ; repeated entries | none | definitional |

**Hypotheses and fidelity:**
- `RealDiagonalizable A` means `∃ R d, IsUnit R.det ∧ A R = R diag(d)`, as in 001C.
- Every hypothesis in the table is necessary for the statement as written, except ρ ≠ 0 in the derivative theorems. That necessity is OPEN-D1 (§7).
- The hypotheses γ ≠ 0 and γ ≠ 1 appear only in `d_eigen_core`. `d_diagonalization` derives them from X > 0 (`gamma_ne_of_radicand_pos`).
- No statement was weakened to complete a proof.
- The only definitions introduced are reading aids stated in upstream terms: `pressure`, `radicand`, `dJac`, `dFluxMap`, `dEigvec`, `toState` and `ofState`. `d_lambda_eq` proves by `rfl` that `radicand` is exactly the published radicand.

**Eigenvectors.** The columns follow the order of the published list:
- The acoustic columns `(1, u ∓ s eₖ, H ∓ uₖ s)`.
- One entropy column `(1, u, |u|²/2)`.
- One shear column `(0, eₜ, uₜ)` for each transverse t.
- Isothermal models drop the energy row and the entropy column.

`det R = 2s³/(γ − 1) · σ` with σ = ±1 per direction. The generator takes σ from SymPy, and the kernel proves each value.

## 4. Reuse (`RLTHyperbolicity/Generic.lean`, `Det.lean`)

The multidimensional algebra is carried by dimension-generic lemmas, so the model files are instantiations:
- **Diagonalizability:** `RealDiagonalizable`, `diag_entry_is_root`, `not_diagonalizable_of_unique_root`, `det_sub_smul_of_diagonalization`, `eigenpairs_of_diagonalization`.
- **Characteristic polynomial:** `root_minus`, `root_center` and `root_plus` (the published speeds are roots for any sign of X); `charpoly_split_iff`; and `diagonalizable_iff_of_charpoly`. The last is the whole compressible and isothermal criterion in one statement, for any `Fin n` and any multiplicity k.
- **Derivatives:** `rowCLM`, `matCLM`, `hasFDerivAt_matCLM_of_rows`, a Fréchet quotient rule, and the `rlt_fderiv` tactic. The tactic assembles `HasFDerivAt` for any rational expression in the coordinates; the derivative is then identified with the published row by `congr_fderiv`.
- **Determinants:** `det_fin_four` and `det_fin_five`, Leibniz expansions that extend Mathlib's `det_fin_two` and `det_fin_three`.

**Generation.** `gen_hyperbolicity.py` writes the four multidimensional modules and `Det.lean` (statements and tactic scripts only). verify-001d.sh regenerates them and requires byte equality. Isothermal 1D (`IsothermalEuler1D.lean`) and the refutations are hand-written.

## 5. Adversarial evidence

**Refutations** (`Refutations.lean`, 12 theorems). Each negates a plausible variant of a positive result:
- dropping p > 0;
- weakening p > 0 to p ≥ 0;
- strict hyperbolicity;
- "repeated speeds imply defective eigenvectors";
- factorisation for every ρ ≠ 0;
- dropping vt ≠ 0 for the isothermal models.

**Mutations of published definitions** (`mutation_check.py`; results in `report/mutations-001d.json`).
- **Setup:** each run inlines the upstream structures and definitions of one model under a fresh namespace, with one textual change, followed by the generated 001D theorems with their proof scripts unchanged.
- **What counts as rejected:** a theorem that errors, or that depends on `sorryAx` through a failed lemma.
- **Requirements:** each mutant lists theorems that must be rejected and theorems that must still check. Both lists are enforced.

| Run | Change | Rejected (Lean) | Still accepted |
|---|---|---|---|
| control (compressible 2D) | none | 0 of 29 | all 29 |
| Jacobian entry, compressible 2D x | ∂F_mx/∂E: `γ−1` → `γ−2` | x derivative, det, eigenbasis, roots, criterion (10) | all y theorems, `x_lambda_eq` |
| flux only, compressible 2D x | `F_my = mx·my/ρ` → `/(2ρ)` | x derivative only (3) | x det, eigenbasis, roots; all y |
| eigenvalue, compressible 2D y | λ₄ uses `2√X` | `y_lambda_eq`, roots, eigenbasis, factorisation, criterion (7) | y det, derivative, eigen core |
| repeated eigenvalue, compressible 2D x | λ₃ := v | x list, roots, eigenbasis, factorisation (8) | x det, derivative; y roots |
| wave speed, compressible 2D x | μ₁ uses `2√X` | `x_mu_eq_lambda` only (1) | roots, diagonalization |
| Jacobian entry, compressible 3D z | ∂F_ρ/∂m_z: 1 → 2 | z derivative, det, eigenbasis, roots, criterion (10) | x and y det and eigenbasis |
| Jacobian entry, isothermal 2D y | `vt²` → `2vt²` | y derivative, det, eigen, roots, criterion (9) | all x theorems |
| eigenvalue, isothermal 3D x | λ₂ := v | x det, roots, eigen, criterion (8) | x derivative; y and z |

The flux-only run is the key control for the derivative theorems. It breaks exactly the derivative link and leaves every Jacobian-only property intact. This shows that `d_hasFDerivAt` ties the published flux to the published Jacobian, and that the algebraic results are about the published Jacobian.

## 6. Independent symbolic oracle (separate evidence class)

`oracle_sympy.py` reads the upstream Lean definitions through the 001B reader and checks five things with SymPy, independently of the Lean proofs:
- **D1:** each Jacobian equals the SymPy derivative of the flux (exact rational functions).
- **D2:** `det(J − μI) = (−1)ⁿ(μ−u)ⁿ⁻²((μ−u)² − X)`.
- **D3:** each listed speed is a root.
- **D4:** algebraic multiplicities match the list.
- **D5:** geometric multiplicities at sampled states with X > 0, X = 0 and X < 0.

All 11 directions of the six models pass. At X = 0 the geometric multiplicity of `u` is n − 2 against algebraic multiplicity n. At X < 0 two eigenvalues are non-real. Both observations agree with the Lean criterion.

The oracle output is committed (`report/oracle-sympy.json`), and verify-001d.sh reproduces it byte for byte. Oracle results are kept outside the Lean evidence counts.

## 7. Coverage and OPEN items

`report/coverage-001d.json` holds the machine-readable record:
- 5 of 5 original obligations PROVED;
- 10 of 10 additional derivative obligations PROVED;
- 70 property cells PASS (7 per direction × 10 directions);
- 12 refutations PASS;
- 9 of 9 mutation runs PASS;
- FAIL 0.

The report script rejects any registry entry that names a declaration absent from the sources.

| OPEN | Class | Item |
|---|---|---|
| OPEN-D1 | mathematical, additional | Necessity of ρ ≠ 0 for the derivative theorems (non-differentiability of the flux at ρ = 0). |
| OPEN-D2 | mathematical, additional | Hyperbolicity in an arbitrary direction n: real diagonalizability of `n_x A_x + n_y A_y (+ n_z A_z)`. Only coordinate directions are covered. |
| OPEN-D3 | by design | IEEE-754 / published C behaviour of the Jacobians and speeds (an RLT-FP-type stage). |
| OPEN-D4 | by design | Physical validation. |
| OPEN-D5 | process | Independent VPS replay of 001D. |

## 8. Reproduction

```
bash rlt-lanyon/scripts/verify-001d.sh                    # required checks
bash rlt-lanyon/scripts/verify-001d.sh --full-regression  # also re-runs verify-001b.sh and verify-001c.sh
```

| Stage | What it checks |
|---|---|
| [S] | Upstream byte identity; 001A identity with `7fbadde`; 001B/001C identity with `2b7d23d`; lakefile append-only |
| [F] | No `sorry`, `admit`, `axiom`, `native_decide`, `implemented_by`, `extern` or `unsafe` |
| [G] | Generator output identical to the committed modules |
| [O] | SymPy oracle reproduced |
| [K] | Builds `RLTLanyon`, `RLTValidity` and `RLTHyperbolicity` with no warnings or errors; axiom audit of all 211 theorems |
| [R] | The 27 Python tests of 001B/001C |
| [M] | Mutation runs reproduced |
| [C] | Coverage report reproduced, and the PASS/FAIL/OPEN matrix printed |

**Determinant expansions.** `Det.lean` uses `simp (config := {decide := true})` to evaluate concrete `Fin.succAbove` indices. This is kernel `decide`, not `native_decide`.

**Runs:**
- Development run: ALL REQUIRED 001D CHECKS PASSED in about 7 minutes with modules already built (`hyperbolicity/evidence/verify-001d-dev.log`).
- Fresh-clone replay of `51644f1` from an empty `.lake` (Mathlib from cache): ALL REQUIRED 001D CHECKS PASSED in 20 min 13 s (`hyperbolicity/evidence/verify-001d-fresh-clone-51644f1.log`). `51644f1` is the code commit; the commit that follows adds only this report, the README section and the logs.

## 9. Recommended next stage

**RLT-LANYON-001E — directional hyperbolicity (OPEN-D2).** The aim is to prove that for every unit vector n, the combination `n·A = Σ nᵢ Aᵢ` of the published Jacobians has the factored characteristic polynomial `(μ − n·u)ⁿ⁻²((μ − n·u)² − X)`. Under `Valid`, `n·A` would then be real-diagonalizable exactly when p > 0. This is the standard definition of hyperbolicity for a multidimensional system, and the published C schemes rely on it for rotated or unsplit fluxes.

The generic lemmas here already carry the criterion (`diagonalizable_iff_of_charpoly`). The new work is one symbolic determinant per model, plus an eigenbasis built from rotated acoustic and shear columns. OPEN-D1 fits in the same stage.
