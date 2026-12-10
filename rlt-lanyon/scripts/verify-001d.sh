#!/usr/bin/env bash
# RLT-LANYON-001D verification: multidimensional hyperbolicity of the published Jacobians.
#
#   bash rlt-lanyon/scripts/verify-001d.sh                     # required checks
#   bash rlt-lanyon/scripts/verify-001d.sh --full-regression   # also re-run verify-001b.sh and verify-001c.sh
#
# Needs python3 with SymPy, git and elan (Lean v4.32.0 / Mathlib v4.32.0 via the Mathlib cache).
# Exit 0 iff every required check passes. OPEN items are reported, never counted as PASS.
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
HYP="$ROOT/rlt-lanyon/hyperbolicity"
CORR="$ROOT/rlt-lanyon/correspondence"
PKG="$CORR/lean"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
C001=2b7d23d
export PYTHONHASHSEED=0 LC_ALL=C PATH="$HOME/.elan/bin:$PATH"
OUT=$(mktemp -d)
cd "$ROOT"
echo "== environment"; echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
python3 --version; python3 -c 'import sympy; print("sympy", sympy.__version__)'; lean --version 2>/dev/null || true

echo "== [S] source identity and regression of 001A-001C artifacts"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: every upstream file byte-identical to $BASE"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
git diff --quiet "$A001" HEAD -- rlt-lanyon/RLTLanyon rlt-lanyon/RLTLanyon.lean rlt-lanyon/scripts/verify.sh \
  rlt-lanyon/scripts/AxiomAudit.lean rlt-lanyon/lakefile.toml rlt-lanyon/lake-manifest.json rlt-lanyon/lean-toolchain \
  && echo "PASS: 001A Lean sources and package byte-identical to $A001"
git diff --quiet "$C001" HEAD -- rlt-lanyon/correspondence ':(exclude)rlt-lanyon/correspondence/lean/lakefile.toml' \
  rlt-lanyon/scripts/verify-001b.sh rlt-lanyon/scripts/verify-001c.sh \
  && echo "PASS: 001B/001C sources, generated modules and reports byte-identical to $C001"
git show "$C001:rlt-lanyon/correspondence/lean/lakefile.toml" > "$OUT/lakefile.old"
head -c "$(wc -c < "$OUT/lakefile.old")" "$PKG/lakefile.toml" | cmp -s - "$OUT/lakefile.old" \
  && echo "PASS: correspondence/lean/lakefile.toml extends the $C001 file by appending the RLTHyperbolicity library only"

echo "== [F] forbidden constructs in 001D Lean sources"
if grep -rnwE 'sorry|admit|axiom|native_decide|implemented_by|extern|unsafe' "$HYP/RLTHyperbolicity" "$HYP/RLTHyperbolicity.lean"; then
  echo "FAIL: forbidden construct"; exit 1; fi
echo "PASS: no sorry, admit, axiom, native_decide, implemented_by, extern or unsafe"

echo "== [G] generated modules equal fresh generator output"
python3 -I "$HYP/gen_hyperbolicity.py" --check

echo "== [O] SymPy oracle (separate evidence class): derivative, factorisation, roots, multiplicities"
python3 -I "$HYP/oracle_sympy.py" > "$OUT/oracle.json"
cmp -s "$OUT/oracle.json" "$HYP/report/oracle-sympy.json" || { echo "FAIL: oracle output differs from report/oracle-sympy.json"; exit 1; }
echo "PASS: oracle reproduces report/oracle-sympy.json byte for byte"

echo "== [K] build RLTHyperbolicity; declaration-specific axiom audit"
cd "$PKG"
lake exe cache get >/dev/null 2>&1 || true
lake build RLTLanyon RLTValidity RLTHyperbolicity > "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: build"; exit 1; }
if grep -E '^(warning|error)' "$OUT/build.log" | grep -qE 'RLTHyperbolicity|RLTValidity|RLTLanyon'; then
  grep -E '^(warning|error)' -A4 "$OUT/build.log"; echo "FAIL: diagnostics"; exit 1; fi
tail -1 "$OUT/build.log"; echo "PASS: RLTLanyon (001A), RLTValidity (001C) and RLTHyperbolicity (001D) build without warnings or errors"
python3 -I - "$HYP/RLTHyperbolicity" "$OUT/Audit.lean" <<'PY'
import os, re, sys
src, out = sys.argv[1], sys.argv[2]
names, mods = [], []
for f in sorted(os.listdir(src)):
    if not f.endswith('.lean'):
        continue
    mods.append('RLTHyperbolicity.' + f[:-5])
    stack = []
    for ln in open(os.path.join(src, f)):
        m = re.match(r'(namespace|section)\b ?(\S*)', ln)
        if m:
            stack.append(m.group(2) if m.group(1) == 'namespace' else '')
        elif re.match(r'end\b', ln):
            stack.pop()
        m = re.match(r'theorem (\S+)', ln)
        if m:
            names.append('.'.join([x for x in stack if x] + [m.group(1)]))
open(out, 'w').write('\n'.join(f'import {m}' for m in mods) + '\n\n' + '\n'.join(f'#print axioms {n}' for n in names) + '\n')
print(len(names), 'theorems')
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
cp "$OUT/audit.log" "$OUT/audit.keep"
cd "$ROOT"

echo "== [R] 001B/001C Python regression (correspondence and validity tests)"
(cd "$CORR" && python3 -I -m unittest discover -s tests -p 'test_*.py' > "$OUT/tests.log" 2>&1) \
  || { tail -20 "$OUT/tests.log"; echo "FAIL: 001B/001C tests"; exit 1; }
tail -3 "$OUT/tests.log" | head -1; echo "PASS: 001B/001C test suites"

echo "== [M] mutations of published definitions: Lean must reject exactly the dependent theorems"
(cd "$HYP" && python3 -I mutation_check.py --json "$OUT/mutations.json") || { echo "FAIL: mutation check"; exit 1; }
cmp -s "$OUT/mutations.json" "$HYP/report/mutations-001d.json" || { echo "FAIL: mutation results differ from report"; exit 1; }
echo "PASS: control accepted; every mutant rejected where required and accepted where independent"

echo "== [C] coverage report"
python3 -I "$HYP/coverage_report.py" --out "$OUT/coverage.json" --oracle "$HYP/report/oracle-sympy.json" \
  --mutations "$HYP/report/mutations-001d.json" > /dev/null
cmp -s "$OUT/coverage.json" "$HYP/report/coverage-001d.json" || { echo "FAIL: coverage report differs"; exit 1; }
echo "PASS: report/coverage-001d.json reproduced byte for byte"
python3 -I - "$HYP/report/coverage-001d.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
print('  original 001C obligations:')
for o in r['original_obligations']:
    print(f"    {o['id']:14s} {o['model']:24s} {o['status']}")
print('  property matrix (P1 derivative, P2 eigenvalues, P3 charpoly, P4 eigenbasis, P5 criterion, P6 separation, D defs):')
for m, dirs in r['properties'].items():
    for d, ps in dirs.items():
        print(f"    {m:24s} {d}: " + ' '.join(f"{k.split('_')[0]}={v['status']}" for k, v in ps.items()))
print('  totals:', json.dumps(r['totals']))
print('  OPEN:'); [print(f"    {o['id']} ({o['class']}): {o['statement']}") for o in r['open']]
PY

if [ "${1:-}" = "--full-regression" ]; then
  echo "== [X] full regression: verify-001b.sh and verify-001c.sh"
  bash "$ROOT/rlt-lanyon/scripts/verify-001b.sh" > "$OUT/v001b.log" 2>&1 && echo "PASS: verify-001b.sh" || { tail -20 "$OUT/v001b.log"; echo "FAIL: verify-001b.sh"; exit 1; }
  bash "$ROOT/rlt-lanyon/scripts/verify-001c.sh" > "$OUT/v001c.log" 2>&1 && echo "PASS: verify-001c.sh" || { tail -20 "$OUT/v001c.log"; echo "FAIL: verify-001c.sh"; exit 1; }
fi
echo "== ALL REQUIRED 001D CHECKS PASSED"
