# RLT-LANYON-001F — Degenerate Eigenstructure and Zero-Density Boundaries

**Status (2026-12-10):**
- **OPEN-E3 (degenerate eigenspaces):** PROVED for all four multidimensional models. The task's predicted dimensions hold exactly when γ ≠ 1. At γ = 1 the compressible geometric multiplicity is m − 1, not m − 2: this corrects the 001E oracle observation, and the correction is kernel-checked.
- **OPEN-E1 (directional flux at ρ = 0):** PROVED for every n ≠ 0 and every parameter value.
- **OPEN-E2 (compressible 1D at ρ = 0):** PROVED for every γ, with no exceptional parameter.
- **Lean:** 184 new kernel-checked theorems; 598 audited together with 001D and 001E, each depending only on `propext`, `Classical.choice` and `Quot.sound`.
- **Oracle and mutations:**
  - SymPy oracle: F1 agrees on all three causes of X = 0; F2 72/72; F3 47/47.
  - Lean mutation runs: 9/9 PASS.
- Fresh GitHub clone of `c7ae2b0` with an empty `.lake`: ALL REQUIRED 001F CHECKS PASSED in 54 min (`degenerate/evidence/verify-001f-fresh-clone-c7ae2b0.log`). Independent VPS replay: pending.
- Upstream: no issue or PR.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design, Lean proofs, tooling and this report. Disclosed per rlt-fro.now/attribution/.

**Pins:**
- Upstream `a736aa5f8b17efd225c4692404e2442361d06729`, unchanged.
- Branch `rlt-lanyon-001`, starting from `e9c3502f75ec2a4370879e12946e3bf297283f82` (001E).
- 001A–001E sources, statements and reports byte-identical; verify-001f.sh checks this.
- The correspondence lakefile gains one appended library, `RLTDegenerate`.
- Lean / Mathlib v4.32.0, unchanged.

The 001F request text ended partway through §5 ("No `sorry`, `admit`, additional axioms"). The conventions of 001A–001E were applied for the remainder.

## 1. Degenerate eigenstructure (OPEN-E3)

**Object.** The object studied is `M = A(n) − qI`, where:
- `A(n)` is the published directional Jacobian (001E `dirJac`, built from the unchanged upstream matrices);
- `q = n·u`.

No textbook matrix is substituted.

**Exact hypotheses.** X can vanish in three ways, and the Jordan structure depends on which:
- **Compressible:** for ρ ≠ 0, `X = γ(γ−1)(E − ½|m|²/ρ)/ρ` vanishes exactly when γ = 0, γ = 1 or p = 0.
- **Isothermal:** X = vt², so X = 0 exactly when vt = 0.

| Model | m | Case and hypotheses (always ρ ≠ 0, n ≠ 0) | Algebraic | Geometric | rank M | Index | Jordan type |
|---|---:|---|---:|---:|---:|---:|---|
| compressible 2D | 4 | A: X = 0, γ ≠ 1 (p = 0 or γ = 0) | 4 | **2** | 2 | 3 | (3, 1) |
| compressible 2D | 4 | B: γ = 1 (X = 0 at every state) | 4 | **3** | 1 | 2 | (2, 1, 1) |
| compressible 3D | 5 | A: X = 0, γ ≠ 1 | 5 | **3** | 2 | 3 | (3, 1, 1) |
| compressible 3D | 5 | B: γ = 1 | 5 | **4** | 1 | 2 | (2, 1, 1, 1) |
| isothermal 2D | 3 | V: vt = 0 | 3 | **2** | 1 | 2 | (2, 1) |
| isothermal 3D | 4 | V: vt = 0 | 4 | **3** | 1 | 2 | (2, 1, 1) |

**Comparison with the task table.** The task's table (compressible 2 and 3; isothermal 2 and 3) is the γ ≠ 1 row of each model.

Under the generated `Valid` (γ > 1), X = 0 means p = 0 and only case A arises. This is `valid_zero_pressure`, which bundles:
- geometric multiplicity m − 2;
- rank 2;
- `M² ≠ 0` and `M³ = 0`;
- the characteristic polynomial `(−1)^m (μ − q)^m`.

**Correction.** `conjecture_needs_gamma_ne_one` (compressible 2D and 3D) is a kernel-checked refutation: "ρ ≠ 0, n ≠ 0, X = 0 ⇒ nullity m − 2" is false. The witness is γ = 1 and n = e_x, where the nullity is m − 1. The 001E oracle had sampled X = 0 only at γ = 7/5. The 001F oracle (F1) confirms the split with γ symbolic, and at γ = 0 and γ = 1 separately.

**Method.** For each case, an explicit basis T with `det T ≠ 0` gives `A(n) T = T (qI + J)`, where J is an explicit nilpotent Jordan matrix (`J3_m` or `J2_m`, module `Jordan.lean`). The bases are motivated by primitive variables: the γ ≠ 1 chain starts at a pure pressure perturbation, which is the energy direction.

| Case | Jordan chain | Remaining columns |
|---|---|---|
| A | e_E ↦ (γ−1)(0, n, q) ↦ (γ−1)\|n\|²(1, u, ke) ↦ 0 | shear vectors |
| B | (0, n, 0) ↦ \|n\|²(1, u, E/ρ) ↦ 0 | shear vectors, and e_E (in the kernel at γ = 1) |
| V | (0, n) ↦ \|n\|²(1, u) ↦ 0 | shear vectors |

**3D variants.** In 3D, three bases are used, one for each nonzero component of n (as in 001E). Directions with zero components, such as (0, 0, −3), and non-unit directions are therefore covered by the general theorems.

**Determinants (over atoms):**
- Case A: `det = σ (γ−1)² N (n·n) [n_k]`.
- Cases B and V: `det = σ N (n·n) [n_k]`.

Here N = n·n, and the n_k factor appears only in 3D.

**Generic transfer** (`Generic.lean`, for any `Fin m`):
- `pow_mul_eq_of_mul_eq`: `M^k T = T J^k`.
- `pow_eq_zero_iff_of_similar`: `M^k = 0 ⇔ J^k = 0`.
- `ker_eq_span_cols`: `ker M = span{T e_j : j ∈ K}` whenever `ker J = {u_j = 0 for j ∉ K}`.
- `finrank_ker_of_similar` and `rank_add_card_of_similar`, which use rank–nullity.

**Per-model theorems** (`RLTDegenerate.<model>.`):

| Declaration | What it states |
|---|---|
| `similar{A,B,V}` | Existence of the basis (the Jordan form) |
| `ker{A,B,V}{,0,1,2}` | Explicit kernel. Case A: (γ−1)\|n\|²·(1, u, ke) and the shear vectors. Case B: \|n\|²(1, u, E/ρ), the shear vectors and e_E. Case V: \|n\|²(1, u) and the shear vectors |
| `finrank_ker{A,B,V}` | Geometric multiplicity, as an exact dimension |
| `rank{A,B,V}` | Rank |
| `index{A,B,V}` | Nilpotency index |
| `sq_finrank_kerA` | `dim ker M² = m − 1`, `rank M² = 1` |
| `algebraic` | Algebraic multiplicity m, from 001E `dir_det_degenerate` |

The ranks of the powers fix the Jordan type uniquely: 2, 1, 0 for case A; 1, 0 for cases B and V.

## 2. Zero density, general directions (OPEN-E1)

**Two objects need distinguishing.**
- The intended rational flux is undefined at ρ = 0.
- Lean's total division (`x/0 = 0`) extends the published definitions to a function on all of `Fin m → ℝ`.

All results in §2–§3 concern that extended Lean function.

**Generic theorems** (`ZeroDensity.lean`). They are stated for any topological space X, a state embedding, and component functions that satisfy the Euler identities. The identities are written with Lean's total inverse ρ⁻¹, so they hold at ρ = 0 as well:
- `Fm_i = m_i (n·m) ρ⁻¹ + n_i (γ−1)(E − (m·m)ρ⁻¹/2)`;
- `Fe = (E + (γ−1)(E − (m·m)ρ⁻¹/2)) (n·m) ρ⁻¹`;
- isothermal: `Fm_i = m_i (n·m) ρ⁻¹ + n_i ρ vt²`.

`ZeroDensityModels.lean` proves these identities for the published fluxes (`dirFlux_mom`, `dirFlux_energy`) as ring identities.

**Cancellation.** Componentwise blow-up can cancel. Two examples:
- γ = 3 with m ∥ n, where `m_i(n·m) = n_i(γ−1)|m|²/2`;
- γ = 1 with n·m = 0, where the pressure term vanishes identically.

The proof therefore never relies on the coordinate results. It uses the functional `v·Fm` with `v = (n·m) m − ((γ−1)|m|²/2) n`, whose 1/ρ coefficient is exactly |v|².

**Cases (compressible, `compressible_not_continuous`):**

| Case | Curve | Functional | Value |
|---|---|---|---|
| v ≠ 0 | (t, m) | v·Fm | `(v·Fm)·t → \|v\|² ≠ 0` |
| v = 0, m = 0, γ ≠ 3 | (t², t n) | n·Fm | constant `N² + N(γ−1)(E − N/2)`, which differs from the value `N(γ−1)E` at ρ = 0 by `N²(3−γ)/2` |
| v = 0, m = 0, γ = 3 | (t², t a n), a ∈ {1, 2} chosen so that 3E ≠ a²N | Fe | `Fe·t → (3E − a²N) a N ≠ 0` |
| v = 0, m ≠ 0, n·m = 0 (forces γ = 1) | (t², m + t n) | m·Fm | `(m·Fm)·t → \|m\|² N ≠ 0` |
| v = 0, m ≠ 0, n·m ≠ 0 (forces γ ≠ 1) | (t, m) | Fe | `Fe·t² → −(γ−1)\|m\|²(n·m)/2 ≠ 0` |

The isothermal cases (`isothermal_not_continuous`) are analogous, with three curves.

**Result.** `dir_not_continuousAt_rho_zero` and `dir_not_differentiableAt_rho_zero` hold for all four models. They cover every n ≠ 0 (axis or not, unit or not, with or without zero components), every parameter value, and every state with ρ = 0.

## 3. Compressible 1D at zero density (OPEN-E2)

`fluxMap_not_continuousAt_rho_zero` and `fluxMap_not_differentiableAt_rho_zero` apply to 001A's own `RLTLanyon.CompressibleEuler1D.fluxMap` on `ℝ × ℝ × ℝ`. They are the generic theorem at d = 1, n = 1.

**There is no exceptional parameter.** The task asked whether γ ≠ 0 or γ ≠ 1 is needed; neither is.
- At γ = 3 the momentum flux's 1/ρ coefficient cancels when m ≠ 0. The energy flux then blows up like 1/ρ².
- At γ = 1 the pressure term vanishes, but `m²/ρ` remains.
- At m = 0 the parabolic curve separates the limit from the value (γ ≠ 3), and the energy curve handles γ = 3.

The task allowed for exceptional cases and their counterexamples; none exists, and the theorem covers every γ.

**Consequence.** Together with 001E, ρ ≠ 0 is now shown necessary for every derivative theorem in 001A, 001D and 001E. 001E covered the coordinate fluxes and isothermal 1D; 001F covers the general directions and compressible 1D.

## 4. Independent oracle (separate evidence class)

`oracle_degenerate.py`, with the committed output `report/oracle-degenerate.json`, has three parts:
- **F1:** ranks of `(A(n) − qI)^k` for k = 1..m, with n and the state symbolic. Results: p = 0 with γ symbolic gives `[2, 1, 0, …]`; γ = 0 gives `[2, 1, 0, …]`; γ = 1 gives `[1, 0, …]`; isothermal vt = 0 gives `[1, 0, …]`.
- **F2:** 72 exact samples over unit, non-unit and zero-component directions, at γ ∈ {7/5, 3, −1/2, 0, 1}. Each checks rank, nullity and nilpotency index.
- **F3:** 47 zero-density cases, including every cancellation case and the 1D model. Each compares the totalised value at ρ = 0 with SymPy limits along three curves.

All agree with Lean.

**Oracle bugs found and fixed while building it:**
- Python float kinetic energy; it now uses exact rationals.
- 001D's reader helper evaluates every arithmetic branch eagerly, so `0/0` raises on Python integers. 001D is frozen and was left unchanged; the 001F oracle sympifies its inputs instead. 001D's own symbolic uses never hit this path.

## 5. Adversarial checks (`report/mutations-001f.json`)

| Run | Change | Rejected | Still accepted |
|---|---|---|---|
| control c2d A | none | 0/7 | all |
| chain scaling | middle chain vector loses its (γ−1) factor | `colA_1`, `colA_2`, `jbOfA_det`, `jordanA`, `kerA` | `colA_0`, `colA_3` |
| wrong block size | claims J2 (2,1,1) instead of J3 for γ ≠ 1 | `colA_2`, `jordanA`, `kerA` | other columns, `jbOfA_det` |
| wrong kernel columns | kernel claimed to be span{col 0, col 1} | `kerA` only | `jordanA`, all columns |
| wrong nullity | nullity m − 1 claimed for γ ≠ 1 | `finrank_kerA`, `conjecture_needs_gamma_ne_one`, `valid_zero_pressure` | `rankA`, `indexA`, case B |
| wrong index | index 3 claimed at vt = 0 | `indexV` | `finrank_kerV`, `rankV` |
| dependent shear (3D) | two transverse vectors identical | `jbOfA0_det`, `jordanA0`, `kerA0` | all five column equations |
| zero-density identity | wrong pressure coefficient (γ − 2) | `dirFlux_mom` and both ρ = 0 theorems | `dirFlux_energy`, the 1D theorem |
| 1D functional | momentum replaced by energy component | both 1D theorems | multi-D theorems |

## 6. Coverage

`report/coverage-001f.json` records:
- 6 eigenstructure cases PROVED;
- 2 zero-density items PROVED;
- 2 recorded corrections;
- oracle 72/72 and 47/47;
- mutation runs 9/9;
- FAIL 0.

| OPEN | Class | Item |
|---|---|---|
| OPEN-F1 | mathematical | Degenerate Jordan structure of the 1D models (compressible at X = 0, isothermal at vt = 0) |
| OPEN-F3 | by design | IEEE-754 / published C behaviour |
| OPEN-F4 | by design | Physical validation |
| OPEN-F5 | process | Independent VPS replay of 001F |

## 7. Statement fidelity

| Theorem family | Published object | Hypotheses | Kind |
|---|---|---|---|
| `similar*`, `ker*`, `finrank_ker*`, `rank*`, `index*`, `sq_finrank_kerA` | `Σ nᵢ · {x,y,z}FluxJacobianExprs` (001E `dirJac`) | ρ ≠ 0, n ≠ 0, plus the case condition; each one is needed (`conjecture_needs_gamma_ne_one`; 001E refutations for n = 0) | substantive |
| `algebraic` | same | ρ ≠ 0, X = 0 | substantive (from 001E) |
| `dirFlux_mom`, `dirFlux_energy` | `{x,y,z}FluxExprs`, totalised | none | substantive (ring identity in ρ⁻¹) |
| `dir_not_*_rho_zero` | `Σ nᵢ · {x,y,z}FluxExprs`, totalised | n ≠ 0, ρ = 0 | substantive |
| `fluxMap_not_*_rho_zero` | 001A `fluxMap` (published 1D flux), totalised | ρ = 0 | substantive |

## 8. Reproduction

```
bash rlt-lanyon/scripts/verify-001f.sh                    # required checks
bash rlt-lanyon/scripts/verify-001f.sh --full-regression  # also verify-001b..001e.sh
```

| Stage | What it checks |
|---|---|
| [S] | 001A–001E identity |
| [F] | No forbidden constructs |
| [G] | Three generators reproduce their committed output |
| [O] | Three oracles reproduce their reports |
| [K] | Builds, one module per process |
| [A] | Axiom audit of 598 theorems |
| [R] | 001B/001C tests |
| [M] | Mutation runs reproduced |
| [C] | Coverage report reproduced, and the eigenstructure table printed |

**Runs:**
- Development run: ALL REQUIRED 001F CHECKS PASSED in 9 min (`degenerate/evidence/verify-001f-dev.log`).
- Fresh-clone replay of `c7ae2b0` from an empty `.lake`: ALL REQUIRED 001F CHECKS PASSED in 53 min 56 s (`degenerate/evidence/verify-001f-fresh-clone-c7ae2b0.log`). The following commit adds only this log and these status lines.

## 9. Recommended next stage

The mathematical correspondence for the published multidimensional Euler Jacobians is now complete in Lean: derivative, characteristic polynomial, diagonalizability criteria, degenerate Jordan structure and zero-density boundaries.

There are two natural continuations:
- **Close OPEN-F1:** the 1D degenerate structure, a short stage reusing `Generic.lean` and `Jordan.lean`.
- **Begin the deliberately deferred floating-point stage:** relate the published C kernels to these exact results, via the RLT-FP tooling.
