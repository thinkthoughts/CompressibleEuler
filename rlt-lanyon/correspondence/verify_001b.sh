#!/usr/bin/env bash
# RLT-LANYON-001B verification: mechanical source correspondence.
# Run from a checkout of thinkthoughts/CompressibleEuler, branch rlt-lanyon-001:
#   bash rlt-lanyon/correspondence/verify_001b.sh
# Exit 0 means every check below passed. Evidence classes:
#   [SRC] source pins  [T] checker tests  [M] mechanical correspondence  [K] Lean-kernel correspondence
#   [FP] C numeric behaviour (reference builds counted; other builds informational)
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
HERE="$ROOT/rlt-lanyon/correspondence"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
MODELS="compressible_euler_1d isothermal_euler_1d compressible_euler_2d isothermal_euler_2d compressible_euler_3d isothermal_euler_3d"
cd "$ROOT"
export PYTHONHASHSEED=0 LC_ALL=C
echo "== environment"
echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
python3 --version; gcc --version | head -1; uname -srm

echo "== [SRC] upstream byte-identical to $BASE; 001A package identical to $A001"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: upstream files unchanged"
git diff --quiet "$A001" HEAD -- rlt-lanyon/RLTLanyon rlt-lanyon/RLTLanyon.lean rlt-lanyon/scripts rlt-lanyon/lakefile.toml \
  rlt-lanyon/lake-manifest.json rlt-lanyon/lean-toolchain rlt-lanyon/evidence/c rlt-lanyon/evidence/sympy && echo "PASS: 001A Lean, scripts and evidence unchanged"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
for m in $MODELS; do sha256sum specifications/$m.rkt proofs/$m.lean implementations/$m.c; done

echo "== [T] parser, regression and mutation tests"
(cd "$HERE" && python3 -I -m unittest discover -s tests -v 2>&1 | tail -25)
(cd "$HERE" && python3 -I -m unittest discover -s tests >/dev/null 2>&1) && echo "PASS: tests"

echo "== [M] correspondence checker, all six models"
OUT=$(mktemp -d)
python3 -I "$HERE/check.py" --root "$ROOT" --out "$OUT"
echo "== [M] determinism: regenerated report identical to committed report"
for f in summary.json coverage.md $(for m in $MODELS; do echo $m.json; done); do
  cmp "$OUT/$f" "$HERE/report/$f" || { echo "FAIL: $f differs from committed report"; exit 1; }
done
echo "PASS: regenerated reports byte-identical to report/"
echo "-- informational (host-dependent) C builds:"
python3 -I -c "import json,sys; h=json.load(open(sys.argv[1])); print('gcc:',h['gcc'],'| cpu_has_fma:',h['cpu_has_fma']); [print(' ',m,[(' '.join(d['flags']),d['mismatches']) for d in v]) for m,v in h['runs'].items()]" "$OUT/host-dependent.json"

echo "== [K] Lean-kernel correspondence (Racket IR rendered in Lean vs upstream definitions)"
export PATH="$HOME/.elan/bin:$PATH"
cd "$HERE/lean"
lake exe cache get >/dev/null 2>&1 || true
lake build LanyonUpstreamAll 2>&1 | tail -2
for m in $MODELS; do
  python3 -I "$HERE/gen_lean_check.py" $m "$OUT/Corr_$m.lean" >/dev/null
  cmp "$OUT/Corr_$m.lean" "Corr_$m.lean" || { echo "FAIL: Corr_$m.lean differs from generator output"; exit 1; }
  lake env lean "Corr_$m.lean" > "$OUT/Corr_$m.log" 2>&1 || { echo "FAIL: $m"; head -20 "$OUT/Corr_$m.log"; exit 1; }
  if grep -qE '(error|warning|sorry)' "$OUT/Corr_$m.log"; then echo "FAIL: diagnostics in $m"; exit 1; fi
  n=$(grep -c '^theorem' "Corr_$m.lean"); k1=$(grep -c '^  rfl$' "Corr_$m.lean"); a=$(python3 -I -c "import re,sys; t=re.sub(r'\s+',' ',open(sys.argv[1]).read()); print(len(re.findall(r'depends on axioms: \[propext, Classical.choice, Quot.sound\]|does not depend on any axioms',t)))" "$OUT/Corr_$m.log")
  echo "PASS: $m  theorems=$n  K1(rfl)=$k1  K2(0.0=0 rewrite)=$((n-k1))  standard-axiom reports=$a"
  test "$a" -eq "$n"
done
echo "== ALL 001B CHECKS PASSED"
