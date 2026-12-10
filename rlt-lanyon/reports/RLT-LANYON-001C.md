# RLT-LANYON-001C — Formal Admissibility and Hypothesis Correspondence

**Status (2026-12-10):**
- Generated predicates: 18 (`StateValid`, `ParametersValid`, `Valid` × 6 models), each corresponding to the specification. Two independent paths agree, checked by the Lean kernel, an independent oracle, and the published C.
- Kernel-checked declarations: 51, standard axioms only.
- Coverage report: PASS 82, FAIL 0, OPEN 17.
- Fresh GitHub clone of `f96f017` with an empty `.lake`: ALL REQUIRED 001C CHECKS PASSED in 876 s; log in `correspondence/evidence/verify-001c-fresh-clone-f96f017.log`.
- Independent VPS replay: pending.
- Upstream: no issue or PR.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design, Lean proofs, tooling and this report. Disclosed per rlt-fro.now/attribution/.
**Pins:**
- Upstream `a736aa5f8b17efd225c4692404e2442361d06729`, unchanged; upstream `main` is still at this commit.
- Branch `rlt-lanyon-001`, starting from 001B at `47b8d4e`.
- 001A files byte-identical to `7fbadde`.
- Lean / Mathlib v4.32.0.

## 1. Generation without transcription

`correspondence/gen_validity.py` reads each `specifications/*.rkt` and writes `correspondence/lean/RLTValidity/Gen/<model>.lean`. Each generated module contains two renderings of the same assumption lists, produced by separate code:

| Path | Source | Output |
|---|---|---|
| Datum (deep) | evaluated Racket datum; own operator table and decimal decoding | `stateAssumptions`, `parametersAssumptions : List (Atom Var)` |
| IR (shallow) | 001B resolved IR (rules N0–N3) | `StateValid U`, `ParametersValid P`, `Valid P U` as ordinary propositions over the upstream structures |

`RLTValidity/Spec.lean` (hand-written, model-independent, 41 lines) gives the deep embedding its meaning over ℝ. Each module then proves `StateValid_iff_spec`, `ParametersValid_iff_spec` and `Valid_iff_spec`: each shallow predicate is equivalent to the meaning of the deep embedding. The proof is `simp only` unfolding followed by numeral normalization (`(0 : ℤ)/10¹ = 0`). Each module also records the source SHA-256 and the raw assumption text.

**Guarding against a shared defect.** Both paths share the Racket reader, so agreement between them alone cannot catch a reader error. Two further witnesses cover that:
- **Independent oracle** (`tests/oracle_validity.py`): regular expressions over the raw source text, with its own symbol table, operator map and literal rendering, and no shared code. It must reproduce the generated shallow text and deep constructors exactly, for all six models.
- **The published C:** each generated Lean predicate is read back into the 001B IR (`rltcorr/predicate.py`) and compared with Lanyon's `*_state_valid` / `*_parameters_valid`.

An injected reader defect (`>` read as `>=` for both paths) produces two mutually consistent but wrong renderings. The oracle and the C comparison both reject it (`test_reader_defect`). An injected renderer defect is rejected the same way (`test_renderer_defect`).

## 2. Results across the six models

**Published conditions:**
- Compressible 1D, 2D, 3D: ρ > 0 ∧ E > 0; γ > 1.
- Isothermal 1D, 2D, 3D: ρ > 0; v_t > 0.

Structurally, every published condition is a strict lower bound on one state variable or parameter. The ρ > 0 bound is shared by all six models; E > 0 and γ > 1 belong to the compressible models, and v_t > 0 to the isothermal ones. No model's conditions involve momentum or pressure.

**Correspondence of the generated predicates** (12 predicates and 6 `Valid` conjunctions), all PASS:

| Check | Result |
|---|---|
| committed module = generator output | 6/6 |
| oracle agreement (shallow text and deep constructors) | 12/12 |
| Racket → generated Lean (001B classifier) | 12/12 |
| generated Lean → published C predicate | 12/12 |
| kernel theorems `*_iff_spec` | 18/18 |

**What the published conditions imply** (x direction, upstream definitions):

| Model | Implications under the published `Valid` | Status |
|---|---|---|
| comp. 1D | **insufficient**; hyperbolicity ↔ p > 0 exactly (§3) | PROVED |
| iso. 1D | **sufficient**: characteristic speeds are exactly the real roots of det(J − μI), λ₁ < λ₂, real eigenbasis with det R = 2v_t | PROVED; Jacobian = DF OPEN |
| comp. 2D | the listed eigenvalues repeat (λ₂ = λ₃) at every state; `Valid` admits a state whose two acoustic speeds coincide | PROVED; eigen-correctness and diagonalizability OPEN |
| iso. 2D | `Valid` → λ₁ < λ₂ < λ₃ for the listed speeds | PROVED; eigen-correctness OPEN |
| comp. 3D | listed eigenvalues repeat (λ₂ = λ₃ = λ₄); acoustic speeds coincide at a `Valid` state | PROVED; eigen-correctness and diagonalizability OPEN |
| iso. 3D | listed eigenvalues repeat (λ₂ = λ₃); `Valid` → λ₁ < λ₂ = λ₃ < λ₄ | PROVED; eigen-correctness OPEN |

## 3. Compressible Euler 1D

All theorems are in `RLTValidity/CompressibleEuler1D.lean`, built on 001A unchanged.

| # | Request | Theorem | Statement |
|---|---|---|---|
| 1 | validity holds at the witness | `valid_witness` | `Valid P₀ U₀` for ρ=1, m=2, E=1, γ=7/5 |
| 2 | p = −2/5, outside the admissible region | `witness_outside_admissible` | `Valid P₀ U₀ ∧ pressure P₀ U₀ = −2/5 ∧ ¬ Admissible P₀ U₀` |
| 3 | `Valid` + p > 0 ⇒ `Admissible` | `admissible_iff_valid_and_pressure_pos` | **equivalence**: `Admissible P U ↔ Valid P U ∧ 0 < p` |
| 3′ | redundancy | `energy_pos_of_admissible` | `Admissible → 0 < E`: given ρ > 0, γ > 1, p > 0, the published E > 0 follows |
| 4 | validity alone is insufficient | `valid_not_sufficient_strict`, `valid_not_sufficient_diagonalizable` | ¬ ∀ `Valid` states: strict ordering; ¬ ∀ `Valid` states: real diagonalizability |
| 5 | exact additional assumption | `strictly_ordered_iff_pressure_pos`, `diagonalizable_iff_pressure_pos` | under `Valid`: (λ₁ < λ₂ < λ₃) ↔ p > 0, and (J real-diagonalizable) ↔ p > 0 |
| 5′ | the boundary also fails | `valid_zero_pressure_witness` | ρ=1, m=2, E=2, γ=7/5 is `Valid` with p = 0 and J is not real-diagonalizable |
| — | what `Valid` does give | `jacobian_is_derivative_of_valid` | `Valid` → J is the Fréchet derivative of the flux (only ρ ≠ 0 is needed) |

Supporting lemmas:
- `det_jac_sub_smul_general`: for ρ ≠ 0, det(J − μI) = −(μ − u)((μ − u)² − γp/ρ), with no sign assumption on the radicand.
- `not_diagonalizable_of_radicand_nonpos`: if γp/ρ ≤ 0, the Jacobian is not real-diagonalizable.
- `diag_entry_is_root`.
- `soundSpeedSq_pos_iff`.

**Necessity, sufficiency, witness.** Under the published conditions, p > 0 is both necessary and sufficient for each 001A result about characteristic speeds and diagonalization. The witness p = −2/5 shows the published conditions are insufficient. The boundary witness p = 0 shows that p ≥ 0 is not enough either: the inequality must be strict. Conversely, E > 0 is implied once p > 0 holds, so it contributes nothing to hyperbolicity.

## 4. Adversarial verification

- **Python, all six models.** 42 assumption mutations: strict → non-strict (state and parameters), removed assumption (state and parameters), swapped identifier, and changed constants (state and parameters). For each mutation:
  - the generated predicate changes and matches the oracle on the mutated source;
  - the fresh predicate corresponds to the mutated specification;
  - the stale committed predicate is rejected (MISMATCH, or MISSING_COUNTERPART for an emptied list);
  - the unchanged published C also disagrees with the mutated specification.

  42/42.
- **Lean kernel, all six models** (`lean_stale_check.py`). For every mutation, a theorem claiming that the committed predicate equals the meaning of the mutated specification is rejected inside that theorem (42/42). The 42 regenerated modules check cleanly (42/42).
- **Shared generator defects:** reader defect rejected by the oracle and the C witness; renderer defect rejected by the oracle and the C witness.
- **Malformed input:** the oracle rejects unsupported assumption syntax, and the predicate reader rejects foreign connectives.

## 5. Specification limitations found

- The published validity conditions are **insufficient** for hyperbolicity in compressible 1D. They admit p < 0 and p = 0, and the exact missing condition is p > 0.
- They also contain a **redundant** condition: E > 0 follows from p > 0.
- In compressible and isothermal 3D and compressible 2D, the published x-direction eigenvalue lists contain repeated entries at every state. "Strict hyperbolicity" in the distinct-eigenvalue sense is therefore unattainable there. The applicable notion is real diagonalizability, which is OPEN for those models.
- The isothermal published conditions are sufficient in 1D (proved) and order the listed speeds in 2D/3D (proved). Whether the listed speeds are the Jacobian eigenvalues in 2D/3D is OPEN.

## 6. Evidence boundaries and OPEN items

The coverage report (`correspondence/report/validity-coverage.json`) records 17 OPEN items:
- **12 by design**, two per model:
  - the physical interpretation of the validity conditions;
  - the IEEE-754 behaviour of the C validity predicates. The symbolic correspondence with C says nothing about floating point (001B documents the C predicates accepting NaN-producing states).
- **5 mathematical:**
  - Jacobian = DF for isothermal 1D;
  - eigenvalue correctness and diagonalizability for the four multi-dimensional models.

The generated predicates express the published conditions over ℝ. They establish neither physical validity nor IEEE-754 correctness.

## 7. Reproduction

```
git clone https://github.com/thinkthoughts/CompressibleEuler && cd CompressibleEuler
git checkout rlt-lanyon-001
bash rlt-lanyon/scripts/verify-001c.sh
```

The script runs these stages:
- **[S]** source identity;
- **[G]** regenerate and compare the 6 modules;
- **[T]** oracle, three-way correspondence, mutations and shared defects;
- **[R]** reproduce `validity-coverage.json` byte for byte;
- **[K]** build `RLTValidity` (no warnings), then audit the axioms of all 51 declarations;
- **[M]** Lean stale/fresh checks for all six models.

It takes about 5 minutes once the upstream modules are built, and about 15 minutes from an empty `.lake` on 2 cores (876 s measured). 001B's `verify-001b.sh` still passes unchanged; its unit-test discovery now also runs the 9 validity tests.

## 8. Recommended next stage

**RLT-LANYON-001D — Hyperbolicity of the multi-dimensional models.**
- Extend the general characteristic-polynomial argument of §3 to the x-direction Jacobians of compressible 2D/3D: prove that the listed eigenvalues are its eigenvalues, and that under the generated `Valid`, real diagonalizability ↔ p > 0, with the repeated eigenvalue u carrying a full eigenspace.
- Do the same for isothermal 2D/3D under `Valid` alone.
- This would turn the five mathematical OPEN items into PROVED or into explicit counterexamples, and complete the admissibility picture for all six published models.
- The floating-point refinement of the C predicates remains a separate later stage, connecting with the RLT-FP work.
