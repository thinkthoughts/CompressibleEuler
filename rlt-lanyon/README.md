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
| `reports/` | RLT-LANYON-001 intake (r2), RLT-LANYON-001A report, correspondence assessment |

Toolchain: Lean `v4.32.0`, Mathlib `v4.32.0` (`81a5d257`); see `lean-toolchain` and `lake-manifest.json`.
The upstream proof file is compiled verbatim as module `compressible_euler_1d` (`srcDir = "../proofs"`).

Run from the repository root: `bash rlt-lanyon/scripts/verify.sh`

Status (2026-12-10): kernel verification PASS (32/32 declarations, standard axioms only); independent VPS replay PASS at `7fbadde` (operator-reported). Mechanical source correspondence open; physical validation outside scope.

Attribution: RLT FRO (rlt-fro.now/attribution/). AI assistance: Claude (Anthropic), disclosed per that policy.
