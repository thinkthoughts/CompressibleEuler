# RLT-LANYON-001A — Flux Jacobian and Characteristic Speeds (compressible_euler_1d)

**Status:** All four objectives proved as stated, plus additional strengthenings. Every new declaration is kernel-checked against the standard axioms only. Research acceptance is pending independent RLT review and VPS replay. Upstream PR: none submitted.
**Date:** 2026-12-10 (America/Denver)
**Assessor:** RLT FRO, with AI assistance (Claude Opus 5.5, Anthropic) disclosed per rlt-fro.now/attribution/.
**Attribution:** stage-neutral. Statements concern the published files at the pinned commit; the unpublished Lanyon pipeline is outside scope.

## 1. Pins

| Item | Value |
|---|---|
| Upstream | lanyonai/CompressibleEuler @ `a736aa5f8b17efd225c4692404e2442361d06729` |
| Fork / branch | thinkthoughts/CompressibleEuler, branch `rlt-lanyon-001` |
| Code commit | `c1b64aa` (Lean module, scripts, evidence, correspondence assessment) |
| Report commit | the commit that adds this file and `evidence/verification-log.txt` |
| Upstream Lean file | `proofs/compressible_euler_1d.lean`, SHA-256 `d2d08be7…ff24a61`, compiled verbatim |
| Lean | `v4.32.0` (commit `8c9756b2`) |
| Mathlib | `v4.32.0` = `81a5d257c8e410db227a6665ed08f64fea08e997` (full dependency list in `lake-manifest.json` and the verification log) |
| Toolchain rationale | Unchanged from intake: latest Mathlib release available on the upstream push date (2026-07-30) |

## 2. Results

Notation: U = (ρ, m, E), u = m/ρ, p = (γ − 1)(E − ½m²/ρ), c = √(γp/ρ), J = `xFluxJacobianExprs`, λᵢ = `xFluxJacobianEigenExprs`, μᵢ = `xWaveSpeedExprs`.
`Admissible P U` := 0 < ρ ∧ 1 < γ ∧ 0 < p.

| # | Objective | Lean declaration | Hypotheses | Statement (informal) |
|---|---|---|---|---|
| 1 | Jacobian = derivative | `hasFDerivAt_fluxMap` | ρ ≠ 0 | `HasFDerivAt (fluxMap C P) (jacCLM C P U) (ofState U)`: the full map ℝ³ → ℝ³ |
| 1 | (rows) | `hasFDerivAt_flux_rho` / `_mom` / `_energy` | none / ρ ≠ 0 / ρ ≠ 0 | Row-wise Fréchet derivatives |
| 1 | (corollary) | `fderiv_fluxMap` | ρ ≠ 0 | `fderiv ℝ (fluxMap C P) (ofState U) = jacCLM C P U` |
| 1 | (bridge) | `jacCLM_apply_eq_mulVec` | — | The CLM and the 3×3 `jacMatrix` are the same linear map |
| 2 | Characteristic equation | `charEq` | Admissible | det(J − λᵢI) = 0 for i = 1, 2, 3 |
| 2 | (factorization) | `det_jac_sub_smul_admissible` | Admissible | det(J − μI) = −(μ − λ₁)(μ − λ₂)(μ − λ₃) for all μ |
| 2 | (completeness) | `charEq_iff` | Admissible | det(J − μI) = 0 ↔ μ ∈ {λ₁, λ₂, λ₃} |
| 2 | (spec link) | `mu_eq_lambda` | — | μᵢ = λᵢ (definitional) |
| 3 | Strict ordering | `lambda_strictMono` | Admissible | λ₁ < λ₂ < λ₃ |
| 3 | Diagonalization | `diagonalization` | Admissible | J R = R Λ, det R = 2c³/(γ − 1), det R ≠ 0, J = R Λ R⁻¹ with Λ = diag(λ₁, λ₂, λ₃) |
| 4 | Counterexample | `spec_assumptions_hold`, `pressure_neg`, `not_admissible` | — | ρ = 1, m = 2, E = 1, γ = 7/5 meets ρ > 0, E > 0, γ > 1, with p = −2/5 |
| 4 | (consequences) | `soundSpeedSq_neg`, `upstream_lambdas_collapse` | — | γp/ρ = −14/25; the upstream λ₁ = λ₂ = λ₃ = 2 because `Real.sqrt` of a negative argument is 0 |
| 4 | (true spectrum) | `det_jac_sub_smul_U₀`, `charEq_iff_U₀` | — | det(J − μI) = −(μ − 2)((μ − 2)² + 14/25); the only real eigenvalue is 2 |
| 4 | (loss of hyperbolicity) | `not_real_diagonalizable_U₀` | — | No invertible real R and real diagonal D satisfy J R = R D |
| 4 | (upstream theorems) | `upstream_theorems_hold_here` | — | Upstream `xHyperbolicity` and `xWaveStability` still hold at this state |

Core algebraic lemmas, under the weaker condition s² = γp/ρ with ρ ≠ 0, γ ≠ 0, γ ≠ 1: `det_jac_sub_smul`, `jac_mul_eigvec_core`, `det_eigvec_core`.

**Weakened statements: none.** Each objective holds as requested. Objective 3's "if practical" diagonalizability is proved in full. Objective 4 is strengthened from "p > 0 fails" to "the upstream Jacobian loses real diagonalizability at a state the specification accepts".

**Hypothesis minimality.** Objective 1 uses only ρ ≠ 0, and the flux is undefined at ρ = 0. Objectives 2–3 use exactly the requested ρ > 0, p > 0, γ > 1. Objective 4 shows that p > 0 is essential: without it, the upstream eigenvalue expressions still return real numbers while the matrix itself has complex eigenvalues.

## 3. Verification record

Command, run from the repository root on branch `rlt-lanyon-001`:

```
bash rlt-lanyon/scripts/verify.sh
```

| Check | Class | Result |
|---|---|---|
| Files outside `rlt-lanyon/` byte-identical to `a736aa5`; clean working tree | SRC | PASS |
| SHA-256 of `proofs/compressible_euler_1d.lean` | SRC | PASS |
| No `sorry`, `admit`, `axiom`, `native_decide`, `implemented_by`, `extern`, `unsafe` in RLT sources | K | PASS |
| Clean rebuild of the upstream module plus the RLT modules: no warnings, no errors | K | PASS |
| `#print axioms` for each of the 32 RLT declarations: each ⊆ {`propext`, `Classical.choice`, `Quot.sound`} | K | PASS (32/32) |
| Published C at the Objective 4 state: `state_valid = 1`, p = −0.4, μ₁ = μ₃ = NaN, LF self-checks false | C | Observed |
| SymPy: J = ∂F/∂U and det(J − λᵢI) = 0 | X | Observed (informational) |

Replays:
1. Working tree (pre-commit): all checks passed; RLT modules build in about 70 s on 2 cores after the Mathlib cache.
2. Fresh `git clone` of `c1b64aa` with an empty `.lake` (dependencies re-fetched, Mathlib cache re-downloaded), 2026-12-10T07:23:59Z: **ALL CHECKS PASSED**, exit 0. The full log is `evidence/verification-log.txt`.
3. Independent VPS replay: **pending** (RLT acceptance criterion).

## 4. Evidence separation

| Dimension | What 001A establishes |
|---|---|
| Mathematical correctness (kernel) | §2, for the upstream Lean definitions, under the stated hypotheses |
| Source correspondence | Upstream Lean imported verbatim and hash-pinned. Agreement of spec, Lean and C expressions is by inspection only (see `RLT-LANYON-001A-correspondence.md`). J and λᵢ exist only in the Lean; they connect to the spec through `xFluxExprs` (Obj. 1) and `mu_eq_lambda`. |
| C behaviour | Separate execution evidence (harness). No theorem relates the C code to the Lean. |
| Physical interpretation | Reading `Admissible` as the physically meaningful ideal-gas region, and λᵢ as acoustic/contact speeds, is cited interpretation. Lean verification here gives no physical validation of any simulation. |

## 5. What the findings say about the published artifacts

- **Upstream definitions are mathematically right where it matters.** The published Jacobian is the true derivative of the published flux, and the published eigenvalue/wave-speed expressions are the true characteristic speeds, strictly ordered, with a full real eigenbasis, throughout the region ρ > 0, p > 0, γ > 1.
- **What the published theorems state.** The upstream `xHyperbolicity` and `xWaveStability` hold at every state, including states where the system is provably non-hyperbolic (`upstream_theorems_hold_here` together with `not_real_diagonalizable_U₀`). Their content is therefore unrelated to hyperbolicity. 001A supplies statements that carry that content.
- **The published admissibility conditions are wider than the hyperbolic region.** The spec's assumptions and the published C `state_valid` (ρ > 0, E > 0) accept a state with p < 0. At that state the Lean expressions and the C expressions diverge (2 versus NaN).

## 6. Recommended upstream contribution

**A single GitHub issue on lanyonai/CompressibleEuler** (no PR at this stage), titled roughly *"compressible_euler_1d: state assumptions (ρ > 0, E > 0) accept p < 0; kernel-checked counterexample and characteristic-speed theorems"*. It would contain:
1. The counterexample state, `not_real_diagonalizable_U₀`, and the observed C behaviour, each labelled with its evidence class.
2. A pointer to `charEq_iff`, `lambda_strictMono` and `diagonalization` as available statements of hyperbolicity under ρ > 0, p > 0, γ > 1.
3. The verification command and pins.

Why an issue rather than a PR:
- The published Lean and C are described by the publisher as products of an unpublished pipeline. A hand edit to those files would sit at a layer the maintainers may regenerate.
- Whether the fix belongs in the specification's assumptions, in the theorem templates, or elsewhere is the maintainers' decision.
- The issue reports facts about the published artifacts and leaves the choice of stage to them.

A small toolchain-pin PR (`lean-toolchain` + `lakefile.toml`) is a reasonable follow-on once the maintainers confirm the Mathlib revision they use.

Hold before contact: RLT review of this report, an independent VPS replay, and your decision on wording and timing.

## 7. Limitations

- Scope is `compressible_euler_1d` only. The 2D/3D and isothermal models carry analogous definitions and are untreated here.
- Spec ↔ Lean ↔ C expression agreement is by inspection. A mechanical AST comparison is open.
- The Mathlib `v4.33.0` sensitivity replay from the intake is still pending.
- No refinement from ℝ to IEEE-754 double is attempted. That would be the natural 001B, possibly building on the RLT-FP work in thinkthoughts/FloatSpec.
