#!/usr/bin/env bash
# RLT-LANYON-001E verification: hyperbolicity of the published 2D/3D Euler Jacobians in arbitrary directions.
#
#   bash rlt-lanyon/scripts/verify-001e.sh                     # required checks
#   bash rlt-lanyon/scripts/verify-001e.sh --full-regression   # also re-run verify-001b/c/d.sh
#
# Needs python3 with SymPy, git and elan (Lean v4.32.0 / Mathlib v4.32.0, unchanged from 001A-001D).
# Exit 0 iff every required check passes. OPEN items are reported, never counted as PASS.
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
DIR="$ROOT/rlt-lanyon/directional"
HYP="$ROOT/rlt-lanyon/hyperbolicity"
CORR="$ROOT/rlt-lanyon/correspondence"
PKG="$CORR/lean"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
C001=2b7d23d
D001=0f96e711046b35201c3caf8632a5aa2fd4e15d07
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
  ':(exclude)rlt-lanyon/reports/RLT-LANYON-001E.md' \
  && echo "PASS: 001D sources, reports, evidence and 001A-001D reports byte-identical to $D001"
git show "$D001:rlt-lanyon/correspondence/lean/lakefile.toml" > "$OUT/lakefile.d"
head -c "$(wc -c < "$OUT/lakefile.d")" "$PKG/lakefile.toml" | cmp -s - "$OUT/lakefile.d" \
  && echo "PASS: lakefile.toml extends the $D001 file by appending the RLTDirectional library only"

echo "== [F] forbidden constructs in 001E Lean sources"
if grep -rnwE 'sorry|admit|axiom|native_decide|implemented_by|extern|unsafe' "$DIR/RLTDirectional" "$DIR/RLTDirectional.lean"; then
  echo "FAIL: forbidden construct"; exit 1; fi
echo "PASS: no sorry, admit, axiom, native_decide, implemented_by, extern or unsafe"

echo "== [G] generated sources reproducible"
python3 -I "$DIR/gen_directional.py" --check
python3 -I "$HYP/gen_hyperbolicity.py" --check > /dev/null && echo "PASS: 001D generator output unchanged (regression)"

echo "== [O] symbolic oracles (separate evidence class)"
python3 -I "$DIR/oracle_directional.py" > "$OUT/oracle-e.json"
cmp -s "$OUT/oracle-e.json" "$DIR/report/oracle-directional.json" || { echo "FAIL: directional oracle differs"; exit 1; }
echo "PASS: directional oracle reproduces report/oracle-directional.json (E1 derivative, E2 charpoly, E3 70 samples)"
python3 -I "$HYP/oracle_sympy.py" > "$OUT/oracle-d.json" 2>/dev/null
cmp -s "$OUT/oracle-d.json" "$HYP/report/oracle-sympy.json" || { echo "FAIL: 001D oracle differs"; exit 1; }
echo "PASS: 001D oracle reproduced (regression)"

echo "== [K] Lean builds (one module per process for the directional parts, to bound memory)"
cd "$PKG"
lake exe cache get >/dev/null 2>&1 || true
lake build RLTLanyon RLTValidity RLTHyperbolicity > "$OUT/build-prior.log" 2>&1 || { tail -40 "$OUT/build-prior.log"; echo "FAIL: prior-stage build"; exit 1; }
echo "PASS: RLTLanyon (001A), RLTValidity (001C), RLTHyperbolicity (001D) build"
: > "$OUT/build.log"
for M in Generic IsothermalEuler1DRhoZero; do lake build "RLTDirectional.$M" >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: $M"; exit 1; }; done
for MODEL in IsothermalEuler2D IsothermalEuler3D CompressibleEuler2D CompressibleEuler3D; do
  for PART in "" Eigen Eigen0 Eigen1 Eigen2 Basis RhoZero; do
    [ -f "$DIR/RLTDirectional/$MODEL$PART.lean" ] || continue
    lake build "RLTDirectional.$MODEL$PART" >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: $MODEL$PART"; exit 1; }
  done
done
lake build RLTDirectional >> "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: RLTDirectional"; exit 1; }
if grep -E '^(warning|error)' "$OUT/build.log" | grep -q 'RLTDirectional'; then
  grep -E '^(warning|error)' -A4 "$OUT/build.log"; echo "FAIL: diagnostics"; exit 1; fi
echo "PASS: RLTDirectional (001E) builds without warnings or errors"

echo "== [A] declaration-specific axiom audit (001E and 001D theorems)"
python3 -I - "$DIR/RLTDirectional:RLTDirectional" "$HYP/RLTHyperbolicity:RLTHyperbolicity" "$OUT/Audit.lean" <<'PY'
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
print(sum(p == 'RLTDirectional' for p, _ in names), 'RLTDirectional theorems;',
      sum(p == 'RLTHyperbolicity' for p, _ in names), 'RLTHyperbolicity theorems')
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

echo "== [M] mutations of 001E definitions"
(cd "$DIR" && python3 -I mutation_check.py --json "$OUT/mutations.json") || { echo "FAIL: mutation check"; exit 1; }
cmp -s "$OUT/mutations.json" "$DIR/report/mutations-001e.json" || { echo "FAIL: mutation results differ from report"; exit 1; }
echo "PASS: controls accepted; every mutant rejected where required and accepted where independent"

echo "== [C] coverage report"
python3 -I "$DIR/coverage_report.py" --out "$OUT/coverage.json" --oracle "$DIR/report/oracle-directional.json" \
  --mutations "$DIR/report/mutations-001e.json" > /dev/null
cmp -s "$OUT/coverage.json" "$DIR/report/coverage-001e.json" || { echo "FAIL: coverage report differs"; exit 1; }
echo "PASS: report/coverage-001e.json reproduced byte for byte"
python3 -I - "$DIR/report/coverage-001e.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
for q in r['questions']:
    print(f"  {q['id']} {q['status']:7s} {q['question']}")
print('  property matrix:')
for m, c in r['properties'].items():
    print(f"    {m:24s} " + ' '.join(f"{k.split('_')[0]}={v['status']}" for k, v in c.items()))
print('  totals:', json.dumps(r['totals']))
print('  OPEN:'); [print(f"    {o['id']} ({o['class']}): {o['statement']}") for o in r['open']]
PY

if [ "${1:-}" = "--full-regression" ]; then
  echo "== [X] full regression: verify-001b.sh, verify-001c.sh, verify-001d.sh"
  for S in 001b 001c 001d; do
    bash "$ROOT/rlt-lanyon/scripts/verify-$S.sh" > "$OUT/v$S.log" 2>&1 && echo "PASS: verify-$S.sh" \
      || { tail -20 "$OUT/v$S.log"; echo "FAIL: verify-$S.sh"; exit 1; }
  done
fi
echo "== ALL REQUIRED 001E CHECKS PASSED"
