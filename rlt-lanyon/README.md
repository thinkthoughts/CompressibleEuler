# rlt-lanyon — RLT FRO independent verification of lanyonai/CompressibleEuler

This directory is an addition on branch `rlt-lanyon-001` of thinkthoughts/CompressibleEuler.
Every file outside `rlt-lanyon/` stays byte-identical to upstream commit
`a736aa5f8b17efd225c4692404e2442361d06729`, and `scripts/verify.sh` checks this.

| Path | Content |
|---|---|
| `RLTLanyon/Jacobian.lean` | Objective 1: the upstream Jacobian is the Fréchet derivative of the upstream flux |
| `RLTLanyon/Characteristic.lean` | Objectives 2–3: characteristic equation, root set, strict ordering, diagonalization |
| `RLTLanyon/Counterexample.lean` | Objective 4: spec assumptions allow p < 0; loss of real diagonalizability there |
| `scripts/verify.sh` | Full reproduction: source preservation, clean build, forbidden tokens, per-declaration axioms, C harness, SymPy |
| `scripts/AxiomAudit.lean` | `#print axioms` for all 32 RLT declarations |
| `evidence/` | C harness (includes upstream C unmodified), SymPy cross-check, verification logs |
| `reports/` | RLT-LANYON-001 intake, RLT-LANYON-001A report and correspondence assessment, RLT-LANYON-001B mechanical correspondence |
| `correspondence/` | 001B: independent Racket/Lean/C correspondence checker (`check.py`, `rltcorr/`), tests and mutation engine, Lean-kernel correspondence theorems (`lean/`, separate Lake package), machine-readable report (`report/`: per-model JSON, `expressions.csv`, `coverage.md`, `mutations.json`) |
| `scripts/verify-001b.sh` | 001B entry point (default: Python + gcc; `--lean` adds the kernel stage) |
| `correspondence/gen_validity.py`, `correspondence/lean/RLTValidity/` | 001C: generated Lean validity predicates (6 models), kernel-checked correspondence and admissibility theorems |
| `scripts/verify-001c.sh` | 001C entry point |
| `hyperbolicity/` | 001D: `RLTHyperbolicity/` Lean modules (generic lemmas, 4×4/5×5 determinants, per-model hyperbolicity, refutations), `gen_hyperbolicity.py`, SymPy oracle, Lean mutation harness, `report/` (coverage, oracle, mutations) |
| `scripts/verify-001d.sh` | 001D entry point (`--full-regression` also re-runs 001B and 001C) |
| `directional/` | 001E: `RLTDirectional/` Lean modules (arbitrary-direction Jacobians, eigenbases, ρ = 0, refutations), `gen_directional.py`, SymPy oracle, mutation harness, `report/` |
| `scripts/verify-001e.sh` | 001E entry point (`--full-regression` also re-runs 001B–001D) |
| `degenerate/` | 001F: `RLTDegenerate/` Lean modules (Jordan bases at X = 0, kernel/rank/index transfer, zero-density theorems), `gen_degenerate.py`, SymPy oracle, mutation harness, `report/` |
| `scripts/verify-001f.sh` | 001F entry point (`--full-regression` also re-runs 001B–001E) |

Toolchain: Lean `v4.32.0`, Mathlib `v4.32.0` (`81a5d257`); see `lean-toolchain` and `lake-manifest.json`.
The upstream proof file is compiled verbatim as module `compressible_euler_1d` (`srcDir = "../proofs"`).

Run from the repository root: `bash rlt-lanyon/scripts/verify.sh`

Status (2026-12-10): kernel verification PASS (32/32 declarations, standard axioms only); independent VPS replay PASS at `7fbadde` (operator-reported). Mechanical source correspondence open; physical validation outside scope.

Attribution: RLT FRO (rlt-fro.now/attribution/). AI assistance: Claude (Anthropic), disclosed per that policy.

RLT-LANYON-001B r2 (2026-12-10): `bash rlt-lanyon/scripts/verify-001b.sh [--lean]`. Across all six models:
- **Mechanical PASS:** 1,234 comparisons (678 EXACT, 556 NORMALIZED), plus 2 PROVED.
- **MISMATCH:** 0.
- **OPEN:** 220, kept visible.
- **Lean kernel:** 392 Racket→Lean equalities kernel-checked.
- **Mutation tests:** 219/219 non-equivalent mutants detected, 3 registered equivalent mutants, 36/36 controls preserved.
- **Model status:** PARTIAL for every model.

Report: `reports/RLT-LANYON-001B.md`.

RLT-LANYON-001C (2026-12-10): `bash rlt-lanyon/scripts/verify-001c.sh`.
- **Generated predicates:** 18, each kernel-checked against the specification's assumption lists. An independent oracle and the published C agree.
- **Kernel-checked declarations:** 51, standard axioms only.
- **Compressible 1D:** under the published validity conditions, strict ordering and real diagonalizability of the Jacobian each hold exactly when p > 0, and the witness p = −2/5 shows the conditions alone are insufficient.
- **Isothermal 1D:** the published conditions suffice.
- **Mutations:** 42/42 tracked; the Lean kernel rejects 42/42 stale predicates.
- **Coverage report:** PASS 82, FAIL 0, OPEN 17.

Report: `reports/RLT-LANYON-001C.md`.

RLT-LANYON-001D (2026-12-10): `bash rlt-lanyon/scripts/verify-001d.sh`.
- **Original 001C obligations:** 5 of 5 PROVED (isothermal 1D derivative; eigenvalues, characteristic polynomial and eigenbasis for compressible and isothermal 2D/3D).
- **Additional derivative obligations:** 10 of 10 PROVED, one per multidimensional direction.
- **Compressible 2D/3D:** under `Valid`, every directional Jacobian is real-diagonalizable exactly when p > 0. The witnesses p = −2/5 and p = 0 show the condition is sharp.
- **Isothermal 2D/3D:** `Valid` suffices; the exact criterion is vt ≠ 0.
- **Theorems:** 211 kernel-checked, standard axioms only, including 12 refutations.
- **Independent checks:** the SymPy oracle agrees on all 11 directions; mutation runs 9/9 PASS.
- **OPEN:** 5, including arbitrary-direction hyperbolicity.

Report: `reports/RLT-LANYON-001D.md`.

RLT-LANYON-001E (2026-12-10): `bash rlt-lanyon/scripts/verify-001e.sh`.
- **Directional Jacobian:** for every direction n, `A(n) = Σ nᵢ Aᵢ` is the derivative of `F(n, ·) = Σ nᵢ Fᵢ` (ρ ≠ 0).
- **Characteristic polynomial:** `det(A(n) − μI) = (−1)^m (μ−q)^(m−2) ((μ−q)² − (n·n)X)`, proved from the published matrices.
- **Compressible 2D/3D:** under `Valid` and n ≠ 0, A(n) is real-diagonalizable exactly when p > 0.
- **Isothermal 2D/3D:** for ρ ≠ 0 and n ≠ 0, exactly when vt ≠ 0; `Valid` suffices.
- **Zero direction:** A(0) = 0, always diagonalizable.
- **ρ = 0:** the totalised Lean flux is differentiable at no state with ρ = 0, so ρ ≠ 0 is necessary.
- **Theorems:** 203 kernel-checked (414 audited together with 001D).
- **Independent checks:** the SymPy oracle agrees on 70 cases; mutation runs 7/7 PASS.
- **OPEN:** 6.

Report: `reports/RLT-LANYON-001E.md`.

RLT-LANYON-001F (2026-12-10): `bash rlt-lanyon/scripts/verify-001f.sh`.
- **Degenerate eigenstructure** (X = 0, ρ ≠ 0, n ≠ 0): proved for all four multidimensional models, with explicit kernels, exact geometric multiplicity, rank, nilpotency index and Jordan type.
- **Compressible:** for γ ≠ 1 (including p = 0 under `Valid`), geometric multiplicity m − 2 and Jordan type (3, 1, …).
- **γ = 1 correction:** at γ = 1 the geometric multiplicity is m − 1, a kernel-checked correction to the earlier m − 2 prediction.
- **Isothermal** (vt = 0): geometric multiplicity m − 1, Jordan type (2, 1, …).
- **Zero density:** for every n ≠ 0 and every parameter, the totalised directional flux is discontinuous at every ρ = 0 state. The same holds for 001A's 1D `fluxMap` for every γ.
- **Theorems:** 184 kernel-checked (598 audited across 001D–001F).
- **Independent checks:** the SymPy oracle agrees (F2 72/72, F3 47/47); mutation runs 9/9 PASS.
- **OPEN:** 4.

Report: `reports/RLT-LANYON-001F.md`.
