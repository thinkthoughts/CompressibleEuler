# RLT-LANYON-001A — Correspondence Assessment

Scope: `compressible_euler_1d` in lanyonai/CompressibleEuler @ `a736aa5f8b17efd225c4692404e2442361d06729`, as mirrored in thinkthoughts/CompressibleEuler.
Attribution is stage-neutral: every statement concerns the published files. Which internal stage of the unpublished Lanyon system produced a given property is outside this record.

## Artifacts and pins

| Artifact | Path | SHA-256 | Git blob |
|---|---|---|---|
| Specification | `specifications/compressible_euler_1d.rkt` | `05056a1d622ca9770ac55c1b88584ef71b9f7194c606fbd546dc89951eb80af8` | `0ab8462e` |
| Lean definitions + upstream theorems | `proofs/compressible_euler_1d.lean` | `d2d08be76ecef449f93513f2d49904ce8379b9886a034502734d72cddff24a61` | `9673e3b5` |
| C kernels | `implementations/compressible_euler_1d.c` | `f1f284f550d790c88f293e1d67a91434dc9b8c6187f88caed0f776c5039cf756` | `fbd70a94` |

The RLT package compiles `proofs/compressible_euler_1d.lean` verbatim as Lake module `compressible_euler_1d` (`srcDir = "../proofs"`). `verify.sh` checks the SHA-256 above and confirms that every file outside `rlt-lanyon/` is byte-identical to `a736aa5`.

## Which artifact carries which object

| Object | `.rkt` spec | Lean (upstream) | C | RLT-LANYON-001A |
|---|---|---|---|---|
| Flux F(U) | `'fluxes` | `xFluxExprs` | `compressible_euler_1d_x_flux` | Imported; differentiated (Obj. 1) |
| Pressure p | `let p` binding | inlined in each expression | inlined | `pressure` (same expression; RLT reading aid) |
| Wave speeds μᵢ | `'wavespeeds` | `xWaveSpeedExprs` | `compressible_euler_1d_x_wavespeed` | `mu_eq_lambda`: μᵢ = λᵢ |
| Flux Jacobian J | present only in the Lean | `xFluxJacobianExprs` | present only in the Lean | `hasFDerivAt_fluxMap`: J = DF |
| Eigenvalues λᵢ | present only in the Lean | `xFluxJacobianEigenExprs` | present only in the Lean | `charEq`, `charEq_iff`, `lambda_strictMono`, `diagonalization` |
| State assumptions | `(> rho 0.0) (> energy 0.0)` | used by no theorem | `compressible_euler_1d_state_valid` | `spec_assumptions_hold` and the Obj. 4 counterexample |
| Parameter assumption | `(> gas_gamma 1.0)` | used by no theorem | `compressible_euler_1d_parameters_valid` | part of `Admissible` |
| Admissibility p > 0 | absent | absent | absent | `Admissible` (ρ > 0, γ > 1, p > 0) |

Consequence: the Jacobian and eigenvalue definitions exist only in the published Lean file, so Objectives 1–3 certify relationships *among upstream Lean definitions*. They connect to the specification through two links:
1. `xFluxExprs` transcribes `'fluxes` (textual agreement, link S1 below), and Objective 1 proves that J is the derivative of exactly that function.
2. `xWaveSpeedExprs` transcribes `'wavespeeds` (link S2), and `mu_eq_lambda` identifies μᵢ with λᵢ. Objectives 2–3 therefore establish that the **specified wave speeds are the characteristic speeds of the specified flux** at admissible states.

## Links and their evidence class

| Link | Status | Evidence class |
|---|---|---|
| S1: `.rkt` `'fluxes` ↔ Lean `xFluxExprs` | Agree after expanding `p` and reading `0.5` as `1/2` (inspection) | Source correspondence (manual) |
| S2: `.rkt` `'wavespeeds` ↔ Lean `xWaveSpeedExprs` | Agree (inspection) | Source correspondence (manual) |
| S3: `.rkt` ↔ C flux and wave-speed bodies | Agree textually (inspection); `sqrt` ↔ `Real.sqrt`, `double` ↔ `ℝ` | Source correspondence (manual) |
| L1: J = DF for ρ ≠ 0 | Proved | Kernel-checked |
| L2: det(J − λᵢI) = 0 and the exact real root set, at admissible states | Proved | Kernel-checked |
| L3: λ₁ < λ₂ < λ₃, J = RΛR⁻¹, det R = 2c³/(γ−1) | Proved | Kernel-checked |
| L4: the spec's assumptions allow p < 0; there J has the single real eigenvalue 2 and is not diagonalizable over ℝ; the upstream λᵢ all evaluate to 2 | Proved | Kernel-checked |
| C1: C at that state returns NaN wave speeds and fails its self-checks | Observed (gcc, IEEE-754 double) | C behaviour (execution) |
| X1: SymPy confirms L1 and L2 symbolically | Observed | External algebra (informational) |
| P1: p > 0 as the physical admissibility condition for an ideal gas | Standard gas dynamics; also stated on Lanyon's Euler research page | Physical interpretation (cited, unproved) |

S1–S3 are inspections. A mechanical expression-level comparison (parse `.rkt`, Lean and C into one AST and compare) remains open work.

## Semantic notes

- **`Real.sqrt` vs C `sqrt`.** Mathlib's `Real.sqrt x = 0` for x < 0; C99 `sqrt` returns NaN. At the L4 state the upstream Lean λᵢ are finite and equal while the C μᵢ are NaN. Both behaviours follow their own language's specification; the published artifacts state no theorem relating the two.
- **`0.0` literals.** The upstream Lean uses `0.0 : ℝ` (an `OfScientific` literal) for zero Jacobian entries. It equals `0` and is discharged by `norm_num`; this is a stylistic difference with no semantic effect.
- **Hypotheses.** Objective 1 needs only ρ ≠ 0. Objectives 2–3 use ρ > 0, γ > 1, p > 0. The core lemmas `det_jac_sub_smul`, `jac_mul_eigvec_core` and `det_eigvec_core` hold under the weaker algebraic condition s² = γp/ρ with ρ ≠ 0, γ ≠ 0, γ ≠ 1.

## Physical interpretation boundary

The kernel-checked statements concern real-valued functions with the stated hypotheses. Reading `Admissible` as "physically meaningful ideal-gas state" and λᵢ as "acoustic and contact wave speeds" is interpretation (P1), recorded separately. Lean verification here provides no physical validation of the solver.
