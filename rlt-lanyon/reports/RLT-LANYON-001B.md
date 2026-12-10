# RLT-LANYON-001B — Mechanical Source Correspondence

**Status (2026-12-10):**
- Mechanical correspondence: **PASS** for every expression claimed: 1,142 component comparisons across all six models, each passing the documented procedure below.
- **OPEN (12):** the specification's state and parameter assumptions have no Lean counterpart in any model.
- **FAIL:** 0.
- Lean-kernel corroboration of Racket → Lean: **PASS**, 346/346 theorems.
- Floating-point behaviour: reference ISO C builds reproduce the IR **bit for bit** on all tested inputs. IEEE-754 equivalence beyond tested inputs is **OPEN**, and builds that permit FMA contraction or `-ffast-math` change results.
- Physical validation: outside scope.
- Replays: working tree PASS. Fresh GitHub clone of `60d52f8` with an empty `.lake` (Mathlib re-fetched, six upstream modules rebuilt): **ALL 001B CHECKS PASSED**, exit 0, started 2026-12-10T10:21:29Z. Log: `correspondence/evidence/verify_001b-fresh-clone-60d52f8.log`. Independent VPS replay: pending.
- Upstream: no issue or PR opened; issue #5 untouched.

**Research responsibility:** Dan Hawkley (RLT FRO) directed the research. Claude (Anthropic, Opus 5.5) assisted with design and implementation of the checker, tests and this report. Disclosed per rlt-fro.now/attribution/.
**Attribution:** stage-neutral. Statements concern the published files at the pinned commit. This project builds an independent checker; it makes no attempt to reconstruct Lanyon's unpublished compiler.

## 1. Pins

| Item | Value |
|---|---|
| Upstream | lanyonai/CompressibleEuler @ `a736aa5f8b17efd225c4692404e2442361d06729`; 18 files hash-pinned in `correspondence/report/summary.json` |
| Branch | thinkthoughts/CompressibleEuler `rlt-lanyon-001` (001A record at `baee4a8`, VPS-replayed code at `7fbadde`) |
| Checker | `rlt-lanyon/correspondence/` (Python 3 standard library only; gcc for the C differential test) |
| Lean kernel check | Lean `v4.32.0`, Mathlib `v4.32.0` (`81a5d257`), separate Lake package `correspondence/lean/` sharing the 001A Mathlib checkout |
| Environment of this run | Python 3.13.18, gcc 13.3.0 (Ubuntu 24.04), x86_64 with FMA |

001A is preserved. `verify_001b.sh` checks that the 001A Lean files, scripts, Lake files and evidence are byte-identical to `7fbadde`.

## 2. Method

**Front ends.** Each representation is read by its own grammar into one expression IR:
- **Racket:** a subset evaluator for exactly the forms the specifications use (`define`, `hash`, `list`, `let`, `quote`, quasiquote/unquote). Any other form is rejected. Evaluation yields the same s-expression values Racket computes.
- **Lean 4:** structures, `noncomputable def` binders, `let v := X.f`, structure literals, and `+ - * /`, prefix `-`, `max`, `min`, `abs`, `Real.sqrt`, numerals, `(a / b : Real)`, and references to other definitions. Precedence follows Lean 4 core.
- **C11:** `typedef struct` field order, `static inline` straight-line bodies (`double v = X->f;`, struct locals filled by calls, `out->a.b = e;`, `return e;`), `sqrt`, `fabs`, `fmax`, `fmin`, and ISO precedence.

**Normalization rules** (recorded per comparison in the JSON):

| Rule | Content |
|---|---|
| N0 | Parse each language by its own grammar and precedence |
| N1 | Binding resolution. Every identifier resolves through its binding chain to (group, side, field) and is checked against the declared structures. Racket `let`/unquote and Lean/C references to other kernels are inlined by substitution |
| N2 | Literals compared by exact rational value; Lean `(a / b : Real)` with integer a, b read as a/b. Each literal-class change is listed |
| N3 | Operator vocabulary mapping (`sqrt`/`Real.sqrt`/`sqrt`, `abs`/`abs`/`fabs`, `max`/`max`/`fmax`, …). The mapping is by name; numeric semantics are analysed separately (§5) |
| N4 | Racket n-ary arithmetic folded left into binary nodes. Fires on 48 Racket components (96 comparisons), e.g. the three-term kinetic-energy sums in 3D. The left fold reproduces the left-associative grouping Lean and C use, so these still compare structurally |

**Excluded:** commutativity, associativity, distributivity, constant folding beyond N2, and any algebraic simplification.

**Classes.**
- **EXACT** (identical IR after N0, N1, N3 and, where it fires, N4; literal classes included) → PASS.
- **NORMALIZED** (identical after N2) → PASS.
- **EQUIV_CANDIDATE** (structurally different, agreeing on a bounded seeded probe of 64 points including zero and negative values) → OPEN, proof required.
- **MISMATCH** or **UNBOUND** → FAIL.
- **MISSING** → OPEN.

**Pairing.** A declared table selects which kernels to compare: Racket key ↔ Lean `{d}…Exprs` ↔ C `{model}_{scheme}_{d}_…`. Components are paired by declared position (Racket list order ↔ Lean structure field order ↔ C struct field order). Field names are recorded for information only. A wrong pairing would surface as MISMATCH, and agreement is decided only by expression content.

**Assumption A1.** The Racket DSL's `_L`/`_R` suffixes denote the left and right neighbour states. Lean and C bind sides by parameter position. All 1,142 comparisons agree under that reading, which corroborates A1, though the unpublished DSL's semantics remain unconfirmed.

## 3. Results: `compressible_euler_1d`

| Object | Racket → Lean | Racket → C | Lean → C |
|---|---|---|---|
| State variables (ρ, m, E) | PASS (order and names) | PASS | PASS |
| Parameter γ; coordinate x | PASS | PASS | PASS |
| Pressure `p`, `p_L`, `p_R` (named in Racket only) | Present in all 20 Lean counterparts that use it | Present in all 20 C counterparts | — |
| Flux, 3 components | 1 EXACT, 2 NORMALIZED (`1.0`→`1`, `0.5`→`1/2`) | 3 EXACT | 1 EXACT, 2 NORMALIZED |
| Wave speeds, 3 | 1 EXACT, 2 NORMALIZED | 3 EXACT | 1 EXACT, 2 NORMALIZED |
| Diffusive flux, 3 | 3 EXACT | 3 EXACT | 3 EXACT |
| Lax–Friedrichs waves (2×3), speeds (2) | 8 NORMALIZED | 8 EXACT | 8 NORMALIZED |
| Minmod reconstruction, left and right (6) | 6 NORMALIZED | 6 EXACT | 6 NORMALIZED |
| Fluctuations, left and right (6; Lean/C only, references inlined) | — | — | 6 NORMALIZED |
| State validity `ρ > 0 ∧ E > 0` | **OPEN** (no Lean counterpart) | EXACT vs `compressible_euler_1d_state_valid` | — |
| Parameter validity `γ > 1` | **OPEN** | EXACT vs `…_parameters_valid` | — |

Racket → C is EXACT everywhere: the published C spells the specification's flonum literals (`0.5`, `1.0`, `0.0`) verbatim. Every Racket → Lean and Lean → C difference is a literal-class change resolved by N2.

## 4. Coverage, all six models

R-L = Racket→Lean, R-C = Racket→C, L-C = Lean→C; counts are PASS components.

| Item | comp. 1D | iso. 1D | comp. 2D | iso. 2D | comp. 3D | iso. 3D |
|---|---|---|---|---|---|---|
| Declarations (state, parameters, coordinates) | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 |
| Flux | 3 · 3 · 3 | 2 · 2 · 2 | 8 · 8 · 8 | 6 · 6 · 6 | 15 · 15 · 15 | 12 · 12 · 12 |
| Wave speeds | 3 · 3 · 3 | 2 · 2 · 2 | 8 · 8 · 8 | 6 · 6 · 6 | 15 · 15 · 15 | 12 · 12 · 12 |
| Diffusive flux | 3 · 3 · 3 | 2 · 2 · 2 | 8 · 8 · 8 | 6 · 6 · 6 | 15 · 15 · 15 | 12 · 12 · 12 |
| Waves | 6 · 6 · 6 | 4 · 4 · 4 | 16 · 16 · 16 | 12 · 12 · 12 | 30 · 30 · 30 | 24 · 24 · 24 |
| Speeds | 2 · 2 · 2 | 2 · 2 · 2 | 4 · 4 · 4 | 4 · 4 · 4 | 6 · 6 · 6 | 6 · 6 · 6 |
| Reconstruction, left + right | 6 · 6 · 6 | 4 · 4 · 4 | 16 · 16 · 16 | 12 · 12 · 12 | 30 · 30 · 30 | 24 · 24 · 24 |
| Fluctuations, left + right (L-C) | 6 | 4 | 16 | 12 | 30 | 24 |
| State / parameter validity | R-C 2; R-L 2 OPEN | same | same | same | same | same |
| Named pressure | 3/3 | n/a | 3/3 | n/a | 3/3 | n/a |
| **Total** (R-L · R-C · L-C) | 23 · 25 · 29 | 16 · 18 · 20 | 60 · 62 · 76 | 46 · 48 · 58 | 111 · 113 · 141 | 90 · 92 · 114 |

Totals: **1,142 PASS** (R-L 346: 126 EXACT, 220 NORMALIZED; R-C 358: all EXACT; L-C 438: 126 EXACT, 312 NORMALIZED). **12 OPEN. 0 FAIL.** The IR of the PASS comparisons totals 83,982 nodes. One unmodified checker covers all six models; no per-model code exists. The full matrix is in `correspondence/report/coverage.md`.

**Unmatched, recorded (excluded from PASS):**
- **Lean-only definitions:** flux Jacobians and eigenvalues per direction (related to the flux by 001A's kernel theorems for the 1D compressible model only); `StateJump`, `WaveSum`, `FluxJump`, `FluctuationSum`; and aggregator definitions that only bundle references.
- **C-only functions:** the `*_consistent` and `*_valid` self-check predicates (absolute tolerance `1.0e-8`), `create_*` tables, and `main`. That is 17, 24 and 31 functions for 1D, 2D and 3D respectively.

**Lean-kernel corroboration.** `gen_lean_check.py` renders each Racket-derived component as a Lean term over the upstream binders and states `(UpstreamDef binders).field = <term>`. The Lean kernel then checks it, independently of the checker's own Lean parser.

| | comp. 1D | iso. 1D | comp. 2D | iso. 2D | comp. 3D | iso. 3D | Total |
|---|---|---|---|---|---|---|---|
| Theorems | 23 | 16 | 60 | 46 | 111 | 90 | **346** |
| K1 `rfl` (definitional) | 14 | 10 | 36 | 28 | 66 | 54 | 208 |
| K2 unfold + `(0.0 : ℝ) = 0` only | 9 | 6 | 24 | 18 | 45 | 36 | 138 |

K2 occurs exactly where the upstream Lean spells zero as `0.0`, in the diffusive fluxes and the minmod `max 0.0`/`min 0.0`. Every theorem depends only on `propext`, `Classical.choice` and `Quot.sound`.

## 5. Semantic boundary

**Racket → Lean.** Every specified expression corresponds to the Lean definitions mechanically and in the Lean kernel. The Lean theorem hypotheses are a different matter:
- The only hypotheses in any upstream theorem are `Speed1Nondegenerate`/`Speed2Nondegenerate` on `FluxConservative` (one per direction).
- The specification's `state-assumptions` and `parameters-assumptions` appear in no Lean definition or hypothesis (OPEN, 12 items).
- The specification's numeric values are flonums. Lean reads them as exact reals.

**Racket → C.** Every published C kernel implements the specified expression tree exactly, literal spelling included, and the C validity predicates implement the specified assumptions exactly. Both sides compute in binary64, with two divergences:
- Racket `(sqrt x)` of a negative flonum returns a complex number, where C returns NaN.
- Racket `max`/`min` propagate NaN, where C `fmax`/`fmin` return the other operand.

**Lean → C.** All 438 kernel components are symbolically identical after N2. Their numeric meaning differs at these hazards, present in the PASS components:

| Hazard | Where | Lean (ℝ) | C (IEEE-754 binary64) |
|---|---|---|---|
| Division by zero | 288 components divide: by ρ, ρ_L, ρ_R, and in the LF waves by max\|λ\| over both states (zero at a resting state with zero sound speed) | x / 0 = 0 | ±∞ or NaN |
| Square root of a negative | sound-speed radicand γp/ρ (128 components; compressible models) | `Real.sqrt` = 0 | NaN |
| Pressure positivity | not a condition anywhere; `state_valid` accepts p < 0 | expressions stay finite and real | NaN propagates |
| `max`/`min` with NaN | 300 components | total order on ℝ | `fmax`/`fmin` drop NaN operands, so NaN can silently disappear from LF speeds |
| Literals | `0.5`, `1.0`, `0.0`: exactly representable in binary64 | exact rationals | exact |
| Evaluation order | IR trees fix parenthesization | — | identical under ISO C without contraction; GNU-mode builds with FMA contract `a*b ± c` |
| Runtime validity | absent | — | `state_valid`, `parameters_valid` evaluated by the caller (no caller in the repository) |

**Negative-pressure witness** (001A: ρ = 1, m = 2, E = 1, γ = 7/5; C and Racket use the binary64 nearest 1.4):

| | Lean ℝ (Lean IR) | C IEEE (C IR, and compiled C) | Racket flonum (Racket IR) |
|---|---|---|---|
| λ₁ | 2 | NaN | complex |
| λ₂ | 2 | 2.0 | 2.0 |
| λ₃ | 2 | NaN | complex |
| Validity predicate | no Lean counterpart | `state_valid` = true | assumptions hold |

**C differential test.** The parsed C IR, evaluated under C semantics, was compared with the compiled published C on 400 seeded inputs per kernel plus the witness. Inputs include ρ = 0, ρ < 0 and negative-pressure states.
- **Reference builds** (`-std=c11 -O0 -ffp-contract=off` and `-std=c11 -O2 -ffp-contract=off`): 180,450 values per build, **0 differences** in each. These count toward PASS/FAIL.
- **Informational builds** on this host (FMA present, gcc 13.3):

| Build | Values differing from the IR evaluation (of 180,450) |
|---|---|
| `-std=c11 -O2 -march=native` | 0 (ISO mode disables contraction) |
| `-std=gnu11 -O2` | 0 (baseline x86-64 has no FMA) |
| `-std=gnu11 -O2 -march=native` | 3,561 (FMA contraction) |
| `-std=gnu11 -O3 -march=native -ffast-math` | 36,297 |

So the published C computes the published expression tree only under builds that forbid contraction. That constraint is recorded nowhere in the repository. Test agreement shows nothing about IEEE-754 equivalence beyond the tested inputs.

## 6. Tests

`python3 -I -m unittest discover -s tests` runs 17 tests, all passing:
- **Parser tests:** Lean and C precedence and associativity; Lean ratio literals; Racket n-ary folding and unquote; rejection of unsupported Racket forms.
- **Regression:** baseline counts, validity OPEN, N2 recording, inlined pressure.
- **Negative-pressure witness:** under all three semantics.
- **Historical defect:** commit `e814887`, where `isothermal_euler_3d` used `mom_L` for `momz_L` consistently in all three files, is rejected as **UNBOUND**. A defect replicated identically across the three representations is caught by binding resolution, not by cross-comparison.
- **Upstream hashes:** identical before and after the suite.

Mutations are applied to copies in temporary directories:

| Mutation (file) | Expected | Observed |
|---|---|---|
| `0.5` → `0.25` in flux (C) | FAIL MISMATCH | ✓ |
| `fmax` → `fmin` in LF wave (C) | FAIL MISMATCH | ✓ |
| `energy > 0.0` → `>=` in `state_valid` (C) | FAIL MISMATCH | ✓ |
| `mom_R - mom_L` → `mom_L - mom_R` (C) | FAIL MISMATCH | ✓ |
| `double mom = U->mom` → `U->energy` (C) | FAIL MISMATCH | ✓ |
| `U->mom` → `U->momentum` (C) | FAIL UNBOUND | ✓ |
| `(m·m)/ρ` → `m·(m/ρ)` (C; equal over ℝ) | OPEN EQUIV_CANDIDATE | ✓ |
| `γ·p` → `p·γ` in sound speed (C; equal over ℝ) | OPEN EQUIV_CANDIDATE | ✓ |
| `1.0` → `1` (C; semantics-preserving) | PASS NORMALIZED | ✓ |
| `(1 / 2 : Real)` → `(1 / 3 : Real)` (Lean) | FAIL MISMATCH | ✓ |
| `Real.sqrt` → `abs` (Lean) | FAIL MISMATCH | ✓ |
| `let mom := U.mom` → `U.rho` (Lean) | FAIL MISMATCH | ✓ |
| `let mom := U.mom` → `U.momx` (Lean) | FAIL UNBOUND | ✓ |
| `(- gas_gamma 1.0)` → `2.0` in `p` (Racket) | FAIL MISMATCH | ✓ |
| Added `(> mom 0.0)` assumption (Racket) | FAIL MISMATCH | ✓ |
| `rho` → `rho_L` in a wave speed (Racket) | FAIL MISMATCH | ✓ |
| Swapped state struct field order (C) | declaration FAIL | ✓ |
| Renamed output field (C) | parse error (counts as FAIL); components MISSING | ✓ |

During development the probe first sampled only positive values. It then classified the `>=` and added-assumption mutants as OPEN rather than FAIL. Adding zero and negative values made them FAIL, and the test suite now pins that behaviour.

## 7. Limitations

- **What PASS means.** PASS is symbolic identity under rules N0–N4. It establishes neither IEEE-754 equivalence nor physical validity.
- **Parser scope.** The three front ends cover exactly the constructs the published files use. Anything else raises an error, which is recorded and never silently passed.
- **Lean kernel check scope.** The 346 Lean theorems cover Racket → Lean. Lean → C and Racket → C rest on the Python checker plus the C differential test.
- **Lean-only definitions.** Jacobians and eigenvalues are outside mechanical correspondence. 001A relates them to the flux for `compressible_euler_1d` only.
- **Racket semantics** are emulated; no Racket interpreter ran. The specification's evaluator is exercised by reproducing its values, and A1 is an interpretation.
- **Probe.** The probe separates candidates from mismatches; it never establishes equivalence.
- **C self-checks.** The C self-check predicates and their tolerance remain unmatched.

## 8. Recommendation: next narrowly scoped contribution

**One upstream PR to pin reproducible builds**, after operator review and VPS replay of 001B:
1. Add `lean-toolchain` + `lakefile.toml` (Lean/Mathlib v4.32.0, verified for all six proof files).
2. Add one README line stating that the C kernels are meant to be compiled without floating-point contraction (`-std=c11` or `-ffp-contract=off`), citing the 3,561 / 36,297 differing values above as the reason.

This addition changes no generated file, carries no claim about the generator, and makes the published Lean and C reproducible as published.

The correspondence checker itself could later be offered as a CI check. Hypotheses for the validity conditions are already covered by issue #5.

## 9. Reproduction

```
git clone https://github.com/thinkthoughts/CompressibleEuler && cd CompressibleEuler
git checkout rlt-lanyon-001
bash rlt-lanyon/correspondence/verify_001b.sh
```

The script runs all checks in §1–§6 and prints PASS per stage. Its determinism stage regenerates the reports and requires byte identity with `correspondence/report/`. Host-dependent C builds are printed for information only. The Python-only checks take about a minute; the Lean stage needs the six upstream modules built, about 20 minutes on 2 cores on first run.
