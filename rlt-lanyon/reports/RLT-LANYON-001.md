# RLT-LANYON-001 — Independent Verification Intake: lanyonai/CompressibleEuler

**Status:** Initial assessment (intake), finalized r3 2026-12-10. Read-only with respect to upstream; no PRs or contact. Follow-on: RLT-LANYON-001A (kernel PASS, independent VPS replay PASS).
**Revision r2 (2026-12-10):** attribution made stage-neutral. Every finding refers to the published artifacts at a named commit. This record leaves open which internal stage (specification authoring, generation, review, publication) produced any property it reports, because that pipeline is unpublished. A defect in an output is evidence about the output; it carries no inference about the generator.
**Date:** 2026-12-09 (America/Denver)
**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with repository analysis, builds, harnesses and drafting. Disclosed per rlt-fro.now/attribution/.
**Revision r3 (2026-12-10):** statement-fidelity review. LICENSE identified exactly; the H1 and H4 wording narrowed to the checks and states actually exercised.
**Evidence dimensions kept separate:** (K) kernel-checked mathematical property · (S) specification ↔ Lean source correspondence · (I) implementation (C) correctness · (N) numerical evidence · (P) physical correspondence.

---

## 1. Provenance (item 1)

| Field | Value |
|---|---|
| Upstream | https://github.com/lanyonai/CompressibleEuler |
| Fork | https://github.com/thinkthoughts/CompressibleEuler, identical to upstream (single branch `main`) |
| Pinned commit | `a736aa5f8b17efd225c4692404e2442361d06729` (2026-08-10, J. Gorard) |
| History | 3 commits: `f636b91` initial (2026-07-29) · `e814887` artifacts pushed (2026-07-30) · `a736aa5` 3D isothermal reconstruction fix |
| Lean toolchain | **Unpinned.** The repo has no `lean-toolchain`, `lakefile`, or `lake-manifest`. Each proof begins `import Mathlib`. |
| Dependencies | Mathlib (version unstated); Racket (spec DSL; generating system unpublished); C11 + libm |
| Build instructions | **Absent.** The README reports line/theorem counts and generation times only. |
| Generator | Unpublished. The repo contains `.rkt` specs, `.lean` proofs, `.c` kernels and `.mov` screen captures (Git LFS). The README describes the Lean and C as produced by Lanyon from the specs; this assessment treats that as the publisher's description and evaluates only the published files. |
| License | MIT License, © 2026 Lanyon AI Inc (`LICENSE`, 1,070 bytes) |

**Toolchain chosen for replay (assessor decision, recorded as an assumption):** Lean `v4.32.0` + Mathlib tag `v4.32.0` (`81a5d257`), the latest Mathlib release available on the artifact push date (2026-07-30). Mathlib `v4.33.0` was tagged 2026-08-10, the same day as the last commit; a sensitivity replay against it is a pending follow-up.

## 2. Inventory (item 2)

Six model triples (spec `.rkt` → proof `.lean` → kernel `.c`):

| Model | Lean lines | theorems | defs | C lines |
|---|---|---|---|---|
| isothermal_euler_1d | 618 | 13 | 30 | 503 |
| isothermal_euler_2d | 1377 | 26 | 45 | 975 |
| isothermal_euler_3d | 2468 | 39 | 60 | 1581 |
| compressible_euler_1d | 871 | 13 | 30 | 600 |
| compressible_euler_2d | 1953 | 26 | 45 | 1205 |
| compressible_euler_3d | 3457 | 39 | 60 | 2006 |
| **Total** | 10,744 | **156** | **270** | 6,870 |

The README totals (156 theorems, 270 definitions) reproduce exactly. Its per-file line counts are `wc -l` + 1.

**Theorem families.** There are 13 per direction (x/y/z), all over `Real`:

| Family | What it asserts |
|---|---|
| `Hyperbolicity` | `∃ r : ℝ, r = λᵢ` for each eigenvalue expression. This holds for any real-valued expression: it is a restatement of the definitions, and it leaves unstated any link from the λᵢ to the flux Jacobian. |
| `WaveStability` | `|μᵢ| ≥ |λᵢ|`. In these files μᵢ and λᵢ are the same expression, so it is reflexivity. |
| `DiffusiveFluxConsistency` | Zero gradient ⇒ zero diffusive flux. The diffusive flux is identically 0 (Euler is inviscid). |
| `WaveConsistency` | Lax–Friedrichs waves vanish when U_L = U_R. |
| `WaveJumpCondition` | Wave sum = state jump (algebraic). |
| `Left/RightFluctuationsConsistent` | Fluctuations vanish when U_L = U_R. |
| `FluxConservative` | A⁻ΔQ + A⁺ΔQ = F(U_R) − F(U_L), **under the hypotheses `Speed1/2Nondegenerate` (max wave speed ≠ 0)**. This is the substantive conservation identity for the Lax–Friedrichs fluctuation split. |
| `Left/RightReconstructionConsistent` | Minmod reconstruction of a constant state returns that state. |
| `Left/RightReconstructionLinearityPreservation` | Linear data with equal slope D in every component reconstructs to U ∓ D/2. |
| `ReconstructionSymmetric` | Left reconstruction = mirrored right reconstruction. |

**Axioms and obligations.** There are 0 occurrences of `sorry`, `admit`, `native_decide`, `axiom` declarations, `implemented_by` or `extern`. Every one of the 156 theorems depends exactly on `[propext, Classical.choice, Quot.sound]` (Lean/Mathlib standard).

**Hypotheses actually used.** The spec's `state-assumptions` (ρ > 0, E > 0; isothermal: ρ > 0) and `parameters-assumptions` (γ > 1; v_t > 0) appear in **no** Lean theorem. They appear only as C runtime predicates (`*_state_valid`, `*_parameters_valid`). The only hypotheses in the Lean are the `Nondegenerate` speed conditions on `FluxConservative`.

**C kernels.** Each `.c` file contains `static inline` kernels: flux, wave speeds, diffusive flux, LF waves, LF speeds, fluctuations, minmod reconstruction. It also has floating-point self-check predicates mirroring several theorems, all at an absolute tolerance of `1.0e-8`. Every `main` body is the placeholder `// Insert simulation drivers here.`, so the repository contains no time integrator, grid update, CFL control, boundary handling or test problem. The C carries no formal annotations (ACSL or similar), and no Lean statement mentions the C code or IEEE-754 doubles.

## 3. Reproduction (item 3)

Each upstream `.lean` file was checked unmodified via `lake env lean`, on a copy with `#print axioms` appended per theorem. The run used 2 CPU cores.

| File | Result | Wall time |
|---|---|---|
| isothermal_euler_1d | exit 0, 13/13 axioms standard | 50 s |
| compressible_euler_1d | exit 0, 13/13 | 48 s |
| isothermal_euler_2d | exit 0, 26/26 | 54 s |
| compressible_euler_2d | exit 0, 26/26 | 83 s |
| isothermal_euler_3d | exit 0, 39/39 | 126 s |
| compressible_euler_3d | exit 0, 39/39 | 163 s |

C: all six files compile under `gcc -std=c11 -O2 -Wall -Wextra` with 0 errors. The 608 warnings are all `-Wunused-variable` or `-Wunused-parameter`.

**Commit-history finding (H5).** At `e814887` the `isothermal_euler_3d` triple contained `mom_L` where `momz_L` was intended, in the y-direction minmod reconstruction. Replayed at that commit:
- the C fails to compile: `'mom_L' undeclared`;
- the Lean fails to check: `Unknown identifier 'mom_L'`, then unsolved goals.

Commit `e814887` therefore contains a triple that fails both the C compiler and the Lean kernel, and `a736aa5` changes spec, proof and C together. Both checkers detect this class of defect. The repository carries no CI configuration. This record makes no claim about which stage introduced the identifier or about the publisher's internal checks.

## 4. Correspondence: equations ↔ spec ↔ Lean ↔ C (item 4)

Checked in detail for `compressible_euler_1d`. The other five models share the same file structure (confirmed by inventory only).

| Link | Finding | Dim. |
|---|---|---|
| README PDE → `.rkt` flux | Conserved variables (ρ, ρu, ε), ideal-gas EOS p = (γ−1)(ε − ½m²/ρ), flux (m, m²/ρ + p, (ε+p)m/ρ). Matches the README equations in 1D. | S |
| `.rkt` → Lean `xFluxExprs`, `xWaveSpeedExprs` | Textually identical expressions after macro expansion of `p` (by inspection). | S |
| `.rkt` → C kernels | Textually identical expressions; `0.5` ↔ `(1/2 : Real)`, `sqrt` ↔ `Real.sqrt`. | S/I |
| Lean `xFluxJacobianExprs` → ∂F/∂U | **Correct as mathematics** (SymPy: Lean Jacobian − jacobian(F) simplifies to 0). **No Lean theorem states this**: the Jacobian is an unproved definition. | (external check) |
| Lean λᵢ → eigenvalues of J | **Correct as mathematics** (SymPy: det(J − λᵢI) = 0 for u−c, u, u+c). **No Lean theorem states this.** `xHyperbolicity` restates the definitions. | (external check) |
| Real semantics → IEEE double | Unformalized. The published materials describe Lean and C as produced from one source; the repository contains no refinement theorem relating them. | I |
| Spec admissible set → physics | The spec admits ε > 0; hyperbolicity needs p > 0, i.e. ε > ½m²/ρ (H2). | P |

So the identity-level correspondence (same symbolic expressions in three languages) is strong and checkable. The property-level correspondence (that the theorems capture hyperbolicity, stability and the C behaviour) is weaker than the README's "end-to-end formally verified" wording suggests.

## 5. `1d_euler_ideal_gas` (item 5)

**The repository has no model with that identifier.** Its closest counterpart is `compressible_euler_1d` (namespace `compressible_euler_1d`, Racket name `"compressible-euler-1d"`): 1D full Euler with the ideal-gas EOS and adiabatic index `gas_gamma`.

I could locate Gorard's published inventory neither through search nor on lanyon.ai/research/euler-equations/; that page names no model inventory. The 2025 paper *Shock with Confidence* (arXiv 2503.13877) describes the earlier Racket pipeline and lists no model identifiers either. Determination: **naming mismatch confirmed; semantic equivalence pending the inventory source.** It is possible the inventory names models in the older Racket/Gkeyll pipeline rather than in this repository.

## 6. Evidence classification (item 6)

| Claim | Status |
|---|---|
| (K) 156 Lean theorems check against Lean v4.32.0 + Mathlib v4.32.0 with standard axioms only | **Reproduced.** |
| (K) Substantive content of those theorems | Mixed. `FluxConservative`, `WaveJumpCondition`, the consistency family and `ReconstructionSymmetric` are genuine algebraic identities. `Hyperbolicity` and `WaveStability` hold by definition. All theorems quantify over unrestricted reals; the spec's positivity assumptions appear nowhere. |
| (I) C implements the Lean definitions | Expression-level textual agreement (inspection, 1D compressible). Unproved: the repository contains no refinement or floating-point theorem, and C `sqrt` of a negative argument yields NaN where Lean's `Real.sqrt` yields 0 (H1). |
| (N) Numerical validation | **None in this repository.** The drivers are placeholders. Lanyon's Euler page reports Sod/double-rarefaction/2D Riemann/cylinder runs, produced by drivers it does not publish, so this intake could not reproduce them. |
| (P) Physical correspondence | Outside Lean's scope here. The physics enters only through the hand-written spec, whose admissible set is wider than the hyperbolic region (H2). |

## 7. Findings

- **H1 — Real/IEEE semantic gap at an admitted state.** ρ = 1, m = 2, ε = 1, γ = 1.4 passes the published `compressible_euler_1d_state_valid`, yet p = −0.4. In C, μ₁ = μ₃ = NaN, and both LF self-checks exercised (`x_waves_consistent`, `x_fluctuations_valid` with U_L = U_R) return false. In Lean, `Real.sqrt` of a negative argument is 0, so λ₁ = λ₃ = u = 2, and every upstream theorem holds at this state (each holds at all states). *(Evidence: `harness_compressible_euler_1d.c`, case A.)*
- **H2 — Admissibility is under-specified.** The spec and C require ε > 0; the PDE is hyperbolic with real sound speed only when p > 0 (ε > ½m²/ρ). Lanyon's own Euler page states that a real sound speed is the necessary condition. None of the six Lean files carries ρ > 0, p > 0 or γ > 1 as a hypothesis.
- **H3 — `Hyperbolicity` and `WaveStability` are definitional.** The first asserts that each λᵢ is a real number; the second is |x| ≥ |x|. The mathematically meaningful statements (J = DF; det(J − λᵢI) = 0; real, distinct λᵢ under p > 0) hold, as checked externally with SymPy, but nothing in the kernel-checked record states them.
- **H4 — Fixed absolute tolerance in C self-checks.** One tested pair of large-magnitude states with p > 0 (ρ ~ 10⁶, ε ~ 10¹²) fails `waves_valid` and `fluctuations_valid` at tolerance 1e-8; the algebraic identities hold exactly, so the residual comes from floating-point rounding. Sod states pass. *(Harness cases B, C.)*
- **H5 — Published non-building commit.** See §3.
- **H6 — Reproducibility metadata.** The repository pins no toolchain and records no Mathlib revision; the generating system is unpublished. Replay requires the assessor's choice of toolchain (recorded in §1).

## 8. Limitations of this intake

- §4 covers `compressible_euler_1d` in detail; the other five triples were inventoried and kernel-checked but not reviewed for expression-level correspondence.
- The toolchain is an assumption, and the v4.33.0 sensitivity replay is pending.
- The SymPy checks are external evidence. They show H3's statements are true and tractable, and they leave the kernel-checked record unchanged.
- The `.mov` screen captures (Git LFS) were not reviewed.
- The intake has no access to the Lanyon generating system, the simulation drivers, or the `1d_euler_ideal_gas` inventory source.

## 9. Recommended narrow target: RLT-LANYON-001A

**"Flux Jacobian and characteristic speeds of `compressible_euler_1d`, stated and proved."**

A new file `RLTLanyon/CompressibleEuler1D.lean` that imports the upstream definitions verbatim (pinned at `a736aa5`, not edited) and proves:

1. **Jacobian correctness:** for ρ ≠ 0, each row of `xFluxJacobianExprs` is the derivative of the corresponding component of `xFluxExprs` (`HasFDerivAt` on ℝ³, or per-component `HasDerivAt`).
2. **Characteristic speeds:** under ρ > 0, γ > 1 and p > 0, `det(J − λᵢ I) = 0` for i = 1, 2, 3, and λ₁ < λ₂ < λ₃ (strict hyperbolicity).
3. **Admissibility boundary (from H1/H2):** an explicit witness that `ε > 0 ∧ ρ > 0` without p > 0 makes the sound-speed radicand negative. This records formally that the hypothesis set in (2) is needed.

Why this target:
- It is a single model and about 150–300 lines of Lean.
- The SymPy check already indicates it is true.
- It turns the weakest theorem family (H3) into a substantive one, without touching upstream.
- It keeps K (kernel-checked), S (pinned source correspondence) and P (p > 0 as a physical admissibility condition) visibly separate.

The C/IEEE gap (H1, H4) is a separate and harder target, which I'd treat as candidate 001B after 001A is accepted.

**Before any upstream PR:** finish 001A, have it replayed independently (VPS), and complete RLT review. A possible upstream contribution would be either a small `lean-toolchain` + `lakefile` pin (H6) or the strengthened `Hyperbolicity` statement, offered to Lanyon as a proposal.

## 10. Reproduction artifacts

- `reproduce.sh` (delivered with the intake; superseded on branch `rlt-lanyon-001` by `rlt-lanyon/scripts/verify.sh`): clone at the pinned SHA, set up Lean v4.32.0 + Mathlib v4.32.0, kernel-check all six files with axiom printing, compile the C, and replay the `e814887` failure.
- `harness_compressible_euler_1d.c` (committed as `rlt-lanyon/evidence/c/`): H1 / H4 cases. It `#include`s the upstream C unmodified, with `main` renamed via the preprocessor.
- `jacobian_eigen_check_1d.py` (committed as `rlt-lanyon/evidence/sympy/`): SymPy check that the Lean Jacobian equals ∂F/∂U and that det(J − λᵢI) = 0.

**Sources:** lanyonai/CompressibleEuler @ `a736aa5`; lanyon.ai/research/euler-equations/; Gorard & Hakim, *Shock with Confidence*, arXiv:2503.13877.
