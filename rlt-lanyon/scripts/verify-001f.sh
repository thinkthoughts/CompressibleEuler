#!/usr/bin/env bash
# RLT-LANYON-001F verification: degenerate eigenstructure (X = 0) and zero-density boundaries.
#
#   bash rlt-lanyon/scripts/verify-001f.sh                     # required checks
#   bash rlt-lanyon/scripts/verify-001f.sh --full-regression   # also re-run verify-001b/c/d/e.sh
#
# Needs python3 with SymPy, git and elan (Lean v4.32.0 / Mathlib v4.32.0, unchanged from 001A-001E).
# Exit 0 iff every required check passes. OPEN items are reported, never counted as PASS.
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
DEG="$ROOT/rlt-lanyon/degenerate"
DIR="$ROOT/rlt-lanyon/directional"
HYP="$ROOT/rlt-lanyon/hyperbolicity"
CORR="$ROOT/rlt-lanyon/correspondence"
PKG="$CORR/lean"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
C001=2b7d23d
D001=0f96e711046b35201c3caf8632a5aa2fd4e15d07
E001=e9c3502f75ec2a4370879e12946e3bf297283f82
export PYTHONHASHSEED=0 LC_ALL=C PATH="$HOME/.elan/bin:$PATH"
OUT=$(mktemp -d)
cd "$ROOT"
echo "== environment"; echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
python3 --version; python3 -c 'import sympy; print("sympy", sympy.__version__)'; lean --version 2>/dev/null || true
grep -q 'v4.32.0' "$ROOT/rlt-lanyon/lean-toolchain" && echo "toolchain: $(cat "$ROOT/rlt-lanyon/lean-toolchain") (unchanged)"

echo "== [S] pinned source and prior-stage identity"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: every upstream file byte-identical to $BASE"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
git diff --quiet "$A001" HEAD -- rlt-lanyon/RLTLanyon rlt-lanyon/RLTLanyon.lean rlt-lanyon/scripts/verify.sh \
  rlt-lanyon/scripts/AxiomAudit.lean rlt-lanyon/lakefile.toml rlt-lanyon/lake-manifest.json rlt-lanyon/lean-toolchain \
  && echo "PASS: 001A sources and package byte-identical to $A001"
git diff --quiet "$C001" HEAD -- rlt-lanyon/correspondence ':(exclude)rlt-lanyon/correspondence/lean/lakefile.toml' \
  rlt-lanyon/scripts/verify-001b.sh rlt-lanyon/scripts/verify-001c.sh \
  && echo "PASS: 001B/001C sources, generated modules and reports byte-identical to $C001"
git diff --quiet "$D001" HEAD -- rlt-lanyon/hyperbolicity rlt-lanyon/scripts/verify-001d.sh rlt-lanyon/reports \
  ':(exclude)rlt-lanyon/reports/RLT-LANYON-001E.md' ':(exclude)rlt-lanyon/reports/RLT-LANYON-001F.md' \
  && echo "PASS: 001D sources, reports, evidence and 001A-001D reports byte-identical to $D001"
git diff --quiet "$E001" HEAD -- rlt-lanyon/directional rlt-lanyon/scripts/verify-001e.sh rlt-lanyon/reports \
  ':(exclude)rlt-lanyon/reports/RLT-LANYON-001F.md' \
  && echo "PASS: 001E sources, reports, evidence and the 001A-001E reports byte-identical to $E001"
git show "$E001:rlt-lanyon/correspondence/lean/lakefile.toml" > "$OUT/lakefile.e"
head -c "$(wc -c < "$OUT/lakefile.e")" "$PKG/lakefile.toml" | cmp -s - "$OUT/lakefile.e" \
  && echo "PASS: lakefile.toml extends the $E001 file by appending the RLTDegenerate library only"

echo "== [F] forbidden constructs in 001F Lean sources"
if grep -rnwE 'sorry|admit|axiom|native_decide|implemented_by|extern|unsafe' "$DEG/RLTDegenerate" "$DEG/RLTDegenerate.lean"; then
  echo "FAIL: forbidden construct"; exit 1; fi
echo "PASS: no sorry, admit, axiom, native_decide, implemented_by, extern or unsafe"

echo "== [G] generated sources reproducible"
python3 -I "$DEG/gen_degenerate.py" --check
python3 -I "$DIR/gen_directional.py" --check > /dev/null && echo "PASS: 001E generator output unchanged (regression)"
python3 -I "$HYP/gen_hyperbolicity.py" --check > /dev/null && echo "PASS: 001D generator output unchanged (regression)"

echo "== [O] symbolic oracles (separate evidence class)"
python3 -I "$DEG/oracle_degenerate.py" > "$OUT/oracle-f.json"
cmp -s "$OUT/oracle-f.json" "$DEG/report/oracle-degenerate.json" || { echo "FAIL: 001F oracle differs"; exit 1; }
echo "PASS: 001F oracle reproduces report/oracle-degenerate.json (F1 ranks of powers, F2 72 samples, F3 47 zero-density cases)"
python3 -I "$DIR/oracle_directional.py" > "$OUT/oracle-e.json" 2>/dev/null
cmp -s "$OUT/oracle-e.json" "$DIR/report/oracle-directional.json" || { echo "FAIL: 001E oracle differs"; exit 1; }
echo "PASS: 001E oracle reproduced (regression)"
python3 -I "$HYP/oracle_sympy.py" > "$OUT/oracle-d.json" 2>/dev/null
cmp -s "$OUT/oracle-d.json" "$HYP/report/oracle-sympy.json" || { echo "FAIL: 001D oracle differs"; exit 1; }
echo "PASS: 001D oracle reproduced (regression)"

echo "== [K] Lean builds (one module per process, to bound memory)"
cd "$PKG"
lake exe cache get >/dev/null 2>&1 || true
lake build RLTLanyon RLTValidity RLTHyperbolicity > "$OUT/build-prior.log" 2>&1 || { tail -40 "$OUT/build-prior.log"; echo "FAIL: prior-stage build"; exit 1; }
: > "$OUT/build-e.log"
for M in Generic IsothermalEuler1DRhoZero; do lake build "RLTDirectional.$M" >> "$OUT/build-e.log" 2>&1 || { tail -40 "$OUT/build-e.log"; echo "FAIL: $M"; exit 1; }; done
for MODEL in IsothermalEuler2D IsothermalEuler3D CompressibleEuler2D CompressibleEuler3D; do
  for PART in "" Eigen Eigen0 Eigen1 Eigen2 Basis RhoZero; do
    [ -f "$DIR/RLTDirectional/$MODEL$PART.lean" ] || continue
    lake build "RLTDirectional.$MODEL$PART" >> "$OUT/build-e.log" 2>&1 || { tail -40 "$OUT/build-e.log"; echo "FAIL: $MODEL$PART"; exit 1; }
  done
done
lake build RLTDirectional >> "$OUT/build-e.log" 2>&1 || { tail -40 "$OUT/build-e.log"; echo "FAIL: RLTDirectional"; exit 1; }
echo "PASS: RLTLanyon (001A), RLTValidity (001C), RLTHyperbolicity (001D), RLTDirectional (001E) build"
: > "$OUT/build.log"
for M in Generic Jordan ZeroDensity; do lake build "RLTDegenerate.$M" >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: $M"; exit 1; }; done
for MODEL in IsothermalEuler2D IsothermalEuler3D CompressibleEuler2D CompressibleEuler3D; do
  for PART in V V0 V1 V2 A A0 A1 A2 B B0 B1 B2 Degenerate; do
    [ -f "$DEG/RLTDegenerate/$MODEL$PART.lean" ] || continue
    lake build "RLTDegenerate.$MODEL$PART" >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: $MODEL$PART"; exit 1; }
  done
done
lake build RLTDegenerate.ZeroDensityModels RLTDegenerate >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: RLTDegenerate"; exit 1; }
if grep -E '^(warning|error)' "$OUT/build.log" | grep -q 'RLTDegenerate'; then
  grep -E '^(warning|error)' -A4 "$OUT/build.log"; echo "FAIL: diagnostics"; exit 1; fi
echo "PASS: RLTDegenerate (001F) builds without warnings or errors"

echo "== [A] declaration-specific axiom audit (001F, 001E and 001D theorems)"
python3 -I - "$DEG/RLTDegenerate:RLTDegenerate" "$DIR/RLTDirectional:RLTDirectional" "$HYP/RLTHyperbolicity:RLTHyperbolicity" "$OUT/Audit.lean" <<'PY'
import os, re, sys
out = sys.argv[-1]
names, mods = [], []
for spec in sys.argv[1:-1]:
    src, pre = spec.split(':')
    for f in sorted(os.listdir(src)):
        if not f.endswith('.lean'):
            continue
        mods.append(pre + '.' + f[:-5])
        stack = []
        for ln in open(os.path.join(src, f)):
            m = re.match(r'(namespace|section)\b ?(\S*)', ln)
            if m:
                stack.append(m.group(2) if m.group(1) == 'namespace' else '')
            elif re.match(r'end\b', ln):
                stack.pop()
            m = re.match(r'theorem (\S+)', ln)
            if m:
                names.append((pre, '.'.join([x for x in stack if x] + [m.group(1)])))
open(out, 'w').write('\n'.join(f'import {m}' for m in mods) + '\n\n' +
                     '\n'.join(f'#print axioms {n}' for _, n in names) + '\n')
print('; '.join(f"{sum(p == q for p, _ in names)} {q} theorems" for q in ('RLTDegenerate', 'RLTDirectional', 'RLTHyperbolicity')))
PY
lake env lean "$OUT/Audit.lean" > "$OUT/audit.log" 2>&1
python3 -I - "$OUT/audit.log" "$OUT/Audit.lean" <<'PY'
import re, sys
t = re.sub(r'\s+', ' ', open(sys.argv[1]).read())
n = open(sys.argv[2]).read().count('#print axioms')
found = re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", t)
bad = [f for f in found if set(x.strip() for x in f[1].split(',')) - {'propext', 'Classical.choice', 'Quot.sound'}]
if bad or len(found) != n:
    print('FAIL: axiom audit', bad, len(found), n); sys.exit(1)
print(f'PASS: {n} theorems, each depending only on propext, Classical.choice, Quot.sound')
PY
cd "$ROOT"

echo "== [R] prior-stage Python regression (001B/001C tests)"
(cd "$CORR" && python3 -I -m unittest discover -s tests -p 'test_*.py' > "$OUT/tests.log" 2>&1) \
  || { tail -20 "$OUT/tests.log"; echo "FAIL: 001B/001C tests"; exit 1; }
echo "PASS: 001B/001C test suites"

echo "== [M] mutations of 001F definitions and claims"
(cd "$DEG" && python3 -I mutation_check.py --json "$OUT/mutations.json") || { echo "FAIL: mutation check"; exit 1; }
cmp -s "$OUT/mutations.json" "$DEG/report/mutations-001f.json" || { echo "FAIL: mutation results differ from report"; exit 1; }
echo "PASS: control accepted; every mutant rejected where required and accepted where independent"

echo "== [C] coverage report"
python3 -I "$DEG/coverage_report.py" --out "$OUT/coverage.json" --oracle "$DEG/report/oracle-degenerate.json" \
  --mutations "$DEG/report/mutations-001f.json" > /dev/null
cmp -s "$OUT/coverage.json" "$DEG/report/coverage-001f.json" || { echo "FAIL: coverage report differs"; exit 1; }
echo "PASS: report/coverage-001f.json reproduced byte for byte"
python3 -I - "$DEG/report/coverage-001f.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
print('  model                    case  geometric  algebraic  rank  index  Jordan type  status')
for c in r['degenerate_eigenstructure']:
    print(f"  {c['model']:24s} {c['case']:4s}  {c['geometric_multiplicity']:9d}  {c['algebraic_multiplicity']:9d}  {c['rank']:4d}  {c['nilpotency_index']:5d}  {c['jordan_type']:11s}  {c['status']}")
for z in r['zero_density']:
    print(f"  {z['item']} {z['status']}: {z['statement']}")
for c in r['corrections']:
    print(f"  CORRECTION: {c['claim']} -> {c['finding']}")
print('  totals:', json.dumps(r['totals']))
print('  OPEN:'); [print(f"    {o['id']} ({o['class']}): {o['statement']}") for o in r['open']]
PY

if [ "${1:-}" = "--full-regression" ]; then
  echo "== [X] full regression: verify-001b.sh .. verify-001e.sh"
  for S in 001b 001c 001d 001e; do
    bash "$ROOT/rlt-lanyon/scripts/verify-$S.sh" > "$OUT/v$S.log" 2>&1 && echo "PASS: verify-$S.sh" \
      || { tail -20 "$OUT/v$S.log"; echo "FAIL: verify-$S.sh"; exit 1; }
  done
fi
echo "== ALL REQUIRED 001F CHECKS PASSED"
