# RLT-LANYON-001B — Independent Mechanical Source Correspondence

**Revision r2 (2026-12-10).** This revision supersedes r1 (`60d52f8`). It adds:
- the five-class evidence taxonomy with PROVED;
- a reusable systematic mutation engine with negative controls;
- edge-case numerical semantics (overflow, underflow, NaN, ∞);
- the eigenvalue correspondence;
- per-expression coverage rows;
- a fast default entry point, `rlt-lanyon/scripts/verify-001b.sh`.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design and implementation of the checker, tests and this report. Disclosed per rlt-fro.now/attribution/.
**Attribution:** stage-neutral. Every statement concerns the published files at the pinned commit. This is an independent checker; it makes no attempt to reconstruct Lanyon's unpublished compiler.

## 1. Source identity

| Item | Value |
|---|---|
| Upstream pin | lanyonai/CompressibleEuler @ `a736aa5f8b17efd225c4692404e2442361d06729`. Upstream `main` is still at this commit (checked 2026-12-10) |
| Research branch | thinkthoughts/CompressibleEuler `rlt-lanyon-001`. Start of this revision: `ec3a67e`, clean working tree |
| Upstream files | 18 files (6 models × .rkt/.lean/.c) byte-identical to the pin; SHA-256 recorded in `correspondence/report/summary.json` |
| 001A | Lean files, scripts, Lake files and evidence byte-identical to `7fbadde` (VPS-replayed); checked by the verify script |
| New work | All under `rlt-lanyon/`: `correspondence/` (checker, tests, Lean correspondence package, report), `scripts/verify-001b.sh`, this file |
| Tooling | Python 3 standard library, gcc, git. Optional Lean stage: Lean/Mathlib v4.32.0 |

## 2. Method

**IR and front ends.** Each representation is parsed by its own grammar into one expression IR (`rltcorr/ir.py`):
- Racket: a subset evaluator for exactly the forms the specifications use. Unsupported forms are rejected.
- Lean 4: definitions, `let`, structure literals, arithmetic, `max`/`min`/`abs`/`Real.sqrt`, and references.
- C11: straight-line kernels, `sqrt`/`fabs`/`fmax`/`fmin`, and calls that fill struct locals.

**Normalization rules.** Every rule is recorded per comparison and covered by a test:

| Rule | Transformation | Test |
|---|---|---|
| N0 | Language-specific parsing: Lean prefix `-` binds tighter than `*` `/`, which bind tighter than `+` `-`; C ISO precedence; left associativity | `test_lean_precedence`, `test_c_left_assoc` |
| N1 | Binding resolution and expansion of named intermediates. Each identifier resolves through its binding chain to (state / parameter / coordinate, side, field), checked against the declared structures. Racket `let`/unquote and Lean/C kernel references are inlined | `test_racket_nary_and_unquote`, UNBOUND mutants, historical `e814887` defect |
| N2 | Numeric literals compared by exact rational value; Lean `(a / b : Real)` read as a/b. Each literal-class change is listed | `test_lean_ratio_literal`, `test_literal_normalization_recorded`, numeric-syntax controls |
| N3 | Operator-name mapping (`Real.sqrt`/`sqrt`, `abs`/`fabs`, `max`/`fmax`, …). Numeric semantics are reported separately | function-swap mutants |
| N4 | Racket n-ary arithmetic folded left; fires on 48 Racket components | `test_racket_nary_and_unquote` |

**Excluded:** commutativity, associativity, distributivity, constant folding beyond N2, and all algebraic simplification.

**Evidence classes.**
- **EXACT:** identical IR after N0, N1, N3 (and N4 where it fires), literal classes included. Status PASS.
- **NORMALIZED:** identical after N2 as well. Status PASS.
- **PROVED:** a relation established by named, kernel-checked Lean theorems from a fixed registry. Status PASS.
- **MISMATCH:** mechanically demonstrated disagreement. Status FAIL. Two reasons:
  - STRUCTURAL: the IRs differ and a probe point separates them by value or by domain of definition.
  - UNBOUND_IDENTIFIER: an identifier fails binding resolution.
- **OPEN:** status OPEN. Reasons:
  - UNPROVED_EQUIVALENCE
  - PROBE_INCONCLUSIVE
  - MISSING_COUNTERPART
  - UNSUPPORTED_SYNTAX (a front-end rejection, never a mismatch)
  - UNMATCHED (one-sided object)
  - NO_FORMAL_PROOF

**The probe.** It is a deterministic, bounded search for a separating point, not a decision procedure: up to 64 signed points, then 64 physically shaped points, in exact rationals. It can demonstrate a MISMATCH. It never establishes PASS.

**Pairing.** A declared table pairs kernels across representations. Components are paired by declared position, and field names are recorded only. A pairing error would surface as MISMATCH.

**A1.** The Racket `_L`/`_R` suffixes denote neighbour states. All 1,234 PASS comparisons agree with the positional sides in Lean and C, but the DSL's semantics are unpublished.

## 3. Results by evidence class

| Class | Racket→Lean | Racket→C | Lean→C | Lean-internal | One-sided | Total |
|---|---|---|---|---|---|---|
| EXACT | 160 | 358 | 160 | — | — | 678 |
| NORMALIZED | 232 | 0 | 324 | — | — | 556 |
| PROVED | — | — | — | 2 | — | 2 |
| MISMATCH | 0 | 0 | 0 | 0 | — | **0** |
| OPEN | 12 MISSING_COUNTERPART | 0 | 0 | 22 NO_FORMAL_PROOF | 48 Lean-only + 138 C-only UNMATCHED | 220 |

Declarations (state, parameters and coordinates, each name and order) are EXACT in all three representations for all six models (18/18). The Racket-named pressure templates appear inside every Lean and C counterpart that uses them (9/9, compressible models).

**Expressions compared.** There are 496 published expression positions:
- 346 are present in all three representations, and every one is EXACT or NORMALIZED in all three pairs.
- 46 are Lean eigenvalue expressions, matched to the specified wave speeds (R-L) and the C wave speeds (L-C).
- 92 are Lax–Friedrichs fluctuations, which have no specification counterpart (L-C).
- 12 are validity conditions: R-C EXACT, R-L OPEN.

So 484 of the 496 positions pass in every pair available to them.

## 4. Coverage across the six models

E EXACT, N NORMALIZED, P PROVED, O OPEN; R-L/R-C/L-C pair tags; K Lean-internal. The full matrix is `correspondence/report/coverage.md`, and every row is in `expressions.csv` (1,456 rows).

| Item | comp. 1D | iso. 1D | comp. 2D | iso. 2D | comp. 3D | iso. 3D |
|---|---|---|---|---|---|---|
| Declarations | E3 | E3 | E3 | E3 | E3 | E3 |
| Flux · wave speed · diffusive flux (each: R-L, R-C, L-C) | 3 · 3 · 3 | 2 · 2 · 2 | 8 · 8 · 8 | 6 · 6 · 6 | 15 · 15 · 15 | 12 · 12 · 12 |
| Eigenvalues = wave speeds (R-L, L-C) | 3 | 2 | 8 | 6 | 15 | 12 |
| Waves, speeds, reconstructions | 14 | 10 | 36 | 28 | 66 | 54 |
| Fluctuations (L-C) | 6 | 4 | 16 | 12 | 30 | 24 |
| Validity conditions | R-C E2, R-L O2 | R-C E2, R-L O2 | R-C E2, R-L O2 | R-C E2, R-L O2 | R-C E2, R-L O2 | R-C E2, R-L O2 |
| Jacobian = DF; eigenvalues = roots of char. poly. | **P1 · P1** | O1 · O1 | O2 · O2 | O2 · O2 | O3 · O3 | O3 · O3 |
| Lean-only (jumps, sums) | O4 | O4 | O8 | O8 | O12 | O12 |
| C-only (runtime self-checks) | O16 | O16 | O23 | O23 | O30 | O30 |
| **Model status** | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |

No model is counted as verified: each carries OPEN items. One unmodified checker covers all six; there is no model-specific code.

## 5. Evidence by dimension

**K: kernel-checked.**
- **392 Lean theorems** (`correspondence/lean/Corr_*.lean`) state each Racket-derived component, rendered as a Lean term, equal to the upstream Lean definition. 254 close by `rfl`; 138 close by unfolding plus `(0.0 : ℝ) = 0` only. All use standard axioms only. They kernel-check every Racket→Lean PASS, including the 46 spec-wave-speed = Lean-eigenvalue rows.
- **2 PROVED relations** (001A, `compressible_euler_1d`): `hasFDerivAt_fluxMap`/`fderiv_fluxMap` (Jacobian = derivative of flux) and `charEq_iff`/`lambda_strictMono`/`diagonalization` (eigenvalues are the strictly ordered real roots, with a real eigenbasis, for ρ > 0, p > 0, γ > 1).
- The same two relations are OPEN for the other five models (22 items).

**S: source correspondence.**
- Racket→C: EXACT everywhere (358/358), literal spelling included.
- Racket→Lean: PASS for every expression (392), with literal normalization only.
- Lean→C: PASS for all 484 kernel components.
- Validity conditions: identical in Racket and C, absent from Lean definitions and theorem hypotheses (12 OPEN).
- One-sided objects are recorded as OPEN: Lean jump/sum definitions used by upstream theorems (48), and C runtime self-check predicates with absolute tolerance `1.0e-8` (138).
- The aggregator definitions, the `create_*` tables and the empty `main` are listed as excluded, with reasons.

**I: implementation and floating point.** Symbolic agreement is kept separate from IEEE-754 behaviour. These are evaluations of the IR under each language's semantics; the C column is confirmed bit for bit against the compiled C:

| Case (x-direction, compressible 1D) | Lean ℝ | C binary64 | Racket flonum | `state_valid` |
|---|---|---|---|---|
| Negative pressure ρ=1, m=2, E=1, γ=7/5 (001A) | λ = 2, 2, 2 | λ₁, λ₃ = NaN | complex | true |
| Zero density | flux_mom = 0.4 (x/0 = 0) | NaN | NaN | false |
| **Overflow at an admissible state**: ρ=1, m=1.4·10¹⁵⁴, E=1.7·10³⁰⁸ (p > 0 over ℝ) | λ₁,₃ ≈ 7.65·10¹⁵³, 2.03·10¹⁵⁴ | **λ₁, λ₃ = NaN**; `mom*mom` overflows | complex | **true** |
| Underflow: ρ=10³⁰⁰, m=10⁻²⁰⁰ | u = 10⁻⁵⁰⁰ | u = 0.0 | 0.0 | true |
| Literal γ = 1.4 | γ − 1 = 2/5 exactly | 0.39999999999999997 | same as C | — |
| NaN energy | not representable | NaN | NaN | false |
| Infinite momentum | not representable | λ₁, λ₃ = NaN | complex | **true** |

Further results:
- **Real.sqrt vs sqrt.** Lean's `Real.sqrt` returns 0 on negatives, C returns NaN, and Racket returns a complex number. Lean's `x / 0 = 0`; C gives ±∞ or NaN. C `fmax`/`fmin` drop NaN operands, while Racket `max`/`min` propagate them.
- **Evaluation order and parenthesization.** The IR trees fix both. The compiled C reproduces them bit for bit under the reference builds (`-std=c11 -O0/-O2 -ffp-contract=off`): 182,700 values per build, 0 differences. The inputs include the six edge cases for every model.
- **Build dependence.** Builds that permit contraction differ on this FMA host: GNU mode with `-march=native` changes 3,439 values, and `-ffast-math` changes 36,087. The repository records no build flags.
- **Validity predicates.** These check ρ > 0 and E > 0 (or v_t > 0) only. They accept negative pressure, infinite momentum, and the admissible overflow state whose C wave speeds are NaN.

**N: numerical testing.** The C differential test (400 seeded inputs per kernel plus edge cases) and the probe are testing evidence only. They are never counted as proof.

**P: physical correspondence.** Outside scope. Reading p > 0 as physical admissibility is cited gas dynamics. Nothing in 001B validates a simulation.

## 6. Adversarial testing

**Systematic mutation engine** (`rltcorr/mutate.py`):
- Deterministic sites (seed 20261210, 2 per category per file) inside the compared kernels of all six models, applied to temporary copies.
- Categories: arithmetic operator, sign reversal, function swap, literal value, identifier substitution, comparator `>`→`>=`, removal of a validity assumption, and swapped declaration order of two state variables.

| Outcome | Count |
|---|---|
| Defect mutants | 222 (Racket 75, Lean 66, C 81) |
| DETECTED (≥ 1 MISMATCH) | **219** |
| EQUIVALENT_MUTANT (OPEN, registered with justification) | 3 |
| SURVIVED (false negative) | 0 |
| PARSE_FAILURE (never counted as detection) | 0 |
| Negative controls PRESERVED (whitespace; `5e-1`, `1.`, `(0.5 : Real)` spellings) | 36/36 |

By category, DETECTED: arithmetic 35 (+1 equivalent), sign reversal 36, function 36, identifier 36, literal 34 (+2 equivalent), comparator 24, assumption removal 6, state order 12.

**The three equivalent mutants** are in isothermal 1D/3D C fluctuations:
- Flipping the sign of `wave₂·fmin(speed₂, 0.0)` changes nothing, because `speed₂ = max|λ| ≥ 0` makes the term identically 0.
- Changing `0.0` to `1.0` in `fmin(speed₁, 0.0)` changes nothing, because `speed₁ = −max|λ| ≤ 0`.

OPEN is the correct verdict for them.

**What the engine exposed during development:** 8 OPEN_ONLY outcomes. Five were probe-coverage gaps inside `max|λ|`: sound speeds undefined at signed samples, or the mutated term not attaining the maximum. Adding domain-of-definition separation and a physically shaped sampling phase turned all five into DETECTED. The other three are the equivalent mutants above.

**Targeted unit tests:** 18, all passing. They cover 16 hand-written mutations, a parse-failure test asserting that a front-end rejection yields OPEN:UNSUPPORTED_SYNTAX (not MISMATCH), negative controls, the negative-pressure witness, and the historical `e814887` defect. That defect is rejected as MISMATCH:UNBOUND_IDENTIFIER even though it was identical in all three files.

## 7. Research conclusions

1. **Which expressions correspond mechanically across Racket, Lean and C?** State, parameter and coordinate declarations. Every flux, wave speed and diffusive flux. Every Lax–Friedrichs wave and speed, and every minmod reconstruction: 346 positions, three ways, in all six models. The Lean eigenvalue expressions equal the specified wave speeds (46). The Lean and C fluctuations agree (92). The specified validity conditions equal the C validity predicates (12).
2. **What is established by Lean proofs, and what only by normalization?**
   - By Lean proof: all 392 Racket→Lean correspondences (kernel-checked equalities). For compressible 1D only, the Jacobian is the derivative of the flux and the eigenvalues are the ordered characteristic speeds with a real eigenbasis (001A).
   - By normalization only: Racket→C (358) and Lean→C (484).
3. **Which remain unmatched or unsupported?** Nothing is unsupported: zero syntax rejections on the published files. Unmatched:
   - the validity conditions in Lean (12);
   - Jacobian and eigenvalue relations outside compressible 1D (22);
   - Lean jump/sum definitions (48);
   - C runtime self-checks (138).
4. **Is the negative-pressure discrepancy a source mismatch, a semantic mismatch, or both?** Both, and neither is an expression mismatch.
   - **Source gap:** the admissibility conditions exist in Racket and C but have no Lean counterpart (MISSING_COUNTERPART), and all three representations omit p > 0.
   - **Semantic mismatch:** at that state the identical expressions evaluate to 2 (Lean ℝ), NaN (C) and a complex number (Racket).
   - 001B adds a third face: in C, an admissible state with p > 0 can still yield NaN wave speeds through intermediate overflow.
5. **How reliably does the checker detect controlled defects?** All 219 non-equivalent defect mutants are detected, with 0 survivors, 0 parse failures and 36/36 controls preserved, plus 16/16 targeted mutations and the real historical defect. The rate is measured on this mutation sample; it is not a guarantee.
6. **Does the checker generalize across the six model triples?** Yes. One unmodified checker parses every kernel of all six triples, with zero unsupported syntax, and covers each model at the same granularity.
7. **What is the strongest defensible statement?** At commit `a736aa5`, every mathematical expression that the published Racket specification shares with the published Lean definitions and C kernels is identical across the three representations. The match is exact or differs only in literal spelling, in all six models. The Lean kernel confirms each Racket↔Lean equality. The compiled C evaluates exactly these expression trees under ISO C without contraction on all tested inputs. The correspondence is symbolic. The Lean theorems omit the specified validity conditions. The C numeric behaviour diverges from the real-valued Lean semantics at zero density, negative pressure, overflow and non-finite inputs, and it depends on build flags.

## 8. Discovered correspondence defects and boundaries

- **Correspondence defects in the published expressions:** none (0 MISMATCH).
- **Missing correspondence:** the specified validity conditions are absent from Lean in all six models.
- **Implementation findings (I):**
  - overflow-induced NaN wave speeds at an admissible state;
  - validity predicates that accept p < 0 and non-finite momentum;
  - build-flag-dependent results.
- **Boundaries:**
  - PASS is symbolic identity under N0–N4.
  - The probe is bounded.
  - A1 is an interpretation.
  - Racket semantics are emulated.
  - The C differential test is testing, not proof.
  - Lean→C has no kernel proof.
  - Physical validation lies outside scope.

## 9. Recommended next contribution

**RLT-LANYON-001C: Lean hypotheses for the specified validity conditions.** Generate (mechanically, from the specification's `state-assumptions`/`parameters-assumptions`) a Lean `Valid P U` predicate checked against the Racket IR by the existing checker. Then prove, for compressible 1D, the strongest statements that hold under it. This includes the formal counterpart of the gap: `Valid P U` together with `p ≤ 0` is satisfiable, and `Valid P U ∧ 0 < p` implies 001A's `Admissible`. This closes the only Racket→Lean OPEN class with checked evidence instead of a report.

The upstream build-pin PR proposed in r1 remains a candidate for after VPS replay. No issue or PR is opened here.

## 10. Reproduction and independent VPS replay

```
git clone https://github.com/thinkthoughts/CompressibleEuler && cd CompressibleEuler
git checkout rlt-lanyon-001        # or the exact commit reported for this revision
bash rlt-lanyon/scripts/verify-001b.sh          # S, T, I, N stages; needs python3, gcc, git (~1 min)
bash rlt-lanyon/scripts/verify-001b.sh --lean   # adds K: 392 Lean theorems (needs elan; first run builds
                                                # the six upstream modules, ~20 min on 2 cores)
```

**Replays of this revision (code commit `6f1bd79`, fresh GitHub clone, empty `.lake`):**
- default mode: ALL REQUIRED CHECKS PASSED in 49 s;
- `--lean`: ALL REQUIRED CHECKS PASSED, 392/392 theorems with standard axioms.

Logs: `correspondence/evidence/verify-001b-r2-fresh-clone-6f1bd79-{default,lean}.log`. Independent VPS replay: pending.

Recommended VPS procedure:
1. Fresh clone; record `git rev-parse HEAD`.
2. Run the default mode and keep the full log.
3. Confirm the final line `== ALL REQUIRED 001B CHECKS PASSED`, `RESULT: PASS`, the five `required:` entries, and `PASS: report/ reproduced byte for byte`.
4. If resources allow, run `--lean`, keeping the per-model theorem counts (26, 18, 68, 52, 126, 102).
5. Record the informational host-dependent line (CPU FMA, gcc version). It may differ from this report without affecting PASS.
