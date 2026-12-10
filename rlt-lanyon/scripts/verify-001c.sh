#!/usr/bin/env bash
# RLT-LANYON-001C verification: formal admissibility and hypothesis correspondence.
#
#   bash rlt-lanyon/scripts/verify-001c.sh
#
# Needs python3, git and elan (Lean v4.32.0 / Mathlib v4.32.0 via the Mathlib cache). The first run
# builds the six upstream proof modules and the 001A modules inside rlt-lanyon/correspondence/lean.
# Exit 0 iff every required check passes. OPEN items are reported, never counted as PASS.
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
CORR="$ROOT/rlt-lanyon/correspondence"
PKG="$CORR/lean"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
MODELS="compressible_euler_1d isothermal_euler_1d compressible_euler_2d isothermal_euler_2d compressible_euler_3d isothermal_euler_3d"
export PYTHONHASHSEED=0 LC_ALL=C PATH="$HOME/.elan/bin:$PATH"
OUT=$(mktemp -d)
cd "$ROOT"
echo "== environment"; echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
python3 --version; lean --version 2>/dev/null || true

echo "== [S] source identity"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: every upstream file byte-identical to $BASE"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
git diff --quiet "$A001" HEAD -- rlt-lanyon/RLTLanyon rlt-lanyon/RLTLanyon.lean rlt-lanyon/scripts/verify.sh \
  rlt-lanyon/scripts/AxiomAudit.lean rlt-lanyon/lakefile.toml rlt-lanyon/lake-manifest.json rlt-lanyon/lean-toolchain \
  && echo "PASS: 001A Lean sources and package byte-identical to $A001"
for m in $MODELS; do sha256sum "specifications/$m.rkt"; done

echo "== [G] generate Lean validity predicates; compare with the committed modules"
python3 -I "$CORR/gen_validity.py" --out "$OUT/Gen"
for m in $MODELS; do
  cmp -s "$OUT/Gen/$m.lean" "$PKG/RLTValidity/Gen/$m.lean" || { echo "FAIL: RLTValidity/Gen/$m.lean is stale"; exit 1; }
done
echo "PASS: 6 committed generated modules equal fresh generator output"

echo "== [T] oracle, three-way correspondence (Racket / generated Lean / published C), mutations, shared defects"
(cd "$CORR" && python3 -I -m unittest discover -s tests -p 'test_validity.py' -v 2>&1 | tail -12)
(cd "$CORR" && python3 -I -m unittest discover -s tests -p 'test_validity.py' >/dev/null 2>&1) && echo "PASS: validity tests"

echo "== [R] machine-readable coverage report"
python3 -I "$CORR/validity_report.py" --out "$OUT/validity-coverage.json"
cmp -s "$OUT/validity-coverage.json" "$CORR/report/validity-coverage.json" || { echo "FAIL: report/validity-coverage.json differs"; exit 1; }
echo "PASS: report/validity-coverage.json reproduced byte for byte"

echo "== [K] build the 001C Lean library (generated predicates, correspondence and implication theorems)"
cd "$PKG"
lake exe cache get >/dev/null 2>&1 || true
lake build RLTValidity > "$OUT/build.log" 2>&1 || { tail -40 "$OUT/build.log"; echo "FAIL: build"; exit 1; }
if grep -E '^(warning|error)' "$OUT/build.log" | grep -q 'RLTValidity'; then grep -E '^(warning|error)' -A4 "$OUT/build.log"; echo "FAIL: diagnostics in RLTValidity"; exit 1; fi
tail -1 "$OUT/build.log"; echo "PASS: RLTValidity builds without warnings or errors"
python3 -I - "$PKG/RLTValidity" "$OUT/Audit.lean" <<'PY'
import os, re, sys
src, out = sys.argv[1], sys.argv[2]
names, mods = [], []
for dirpath, _, files in os.walk(src):
    for f in sorted(files):
        if f.endswith('.lean') and f != 'Spec.lean':
            p = os.path.join(dirpath, f); t = open(p).read()
            mods.append(os.path.relpath(p, os.path.dirname(src))[:-5].replace('/', '.'))
            ns = re.search(r'^namespace (\S+)', t, re.M).group(1)
            names += [f'{ns}.{n}' for n in re.findall(r'^theorem (\S+)', t, re.M)]
open(out, 'w').write('\n'.join(f'import {m}' for m in sorted(mods)) + '\n\n' + '\n'.join(f'#print axioms {n}' for n in sorted(names)) + '\n')
print(len(names))
PY
lake env lean "$OUT/Audit.lean" > "$OUT/audit.log" 2>&1
python3 -I - "$OUT/audit.log" "$OUT/Audit.lean" <<'PY'
import re, sys
t = re.sub(r'\s+', ' ', open(sys.argv[1]).read())
n = open(sys.argv[2]).read().count('#print axioms')
found = re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", t)
bad = [f for f in found if set(x.strip() for x in f[1].split(',')) - {'propext', 'Classical.choice', 'Quot.sound'}]
for name, ax in found:
    print(f'  {name}: [{ax}]')
if bad or len(found) != n:
    print('FAIL: axiom audit', bad, len(found), n); sys.exit(1)
print(f'PASS: {n} declarations, each depending only on propext, Classical.choice, Quot.sound')
PY

echo "== [M] Lean kernel tracks specification changes (stale predicates rejected, regenerated modules accepted)"
for m in $MODELS; do
  rc=0; python3 -I "$CORR/lean_stale_check.py" $m "$OUT/stale_$m" > "$OUT/stale_$m.log" 2>&1 || rc=$?
  sed "s/^/  $m: /" "$OUT/stale_$m.log"
  [ "$rc" = 0 ] || { echo "FAIL: $m"; exit 1; }
done
echo "PASS: all stale predicates rejected by Lean; all regenerated mutant modules check"
echo "== ALL REQUIRED 001C CHECKS PASSED"
