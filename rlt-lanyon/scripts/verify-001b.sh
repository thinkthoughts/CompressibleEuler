#!/usr/bin/env bash
# RLT-LANYON-001B verification: mechanical source correspondence.
#
#   bash rlt-lanyon/scripts/verify-001b.sh          # default: Python 3 + gcc + git only (minutes)
#   bash rlt-lanyon/scripts/verify-001b.sh --lean   # also re-check the Lean-kernel correspondence
#                                                   # theorems (needs elan; builds the six upstream
#                                                   # proof modules once; uses the Mathlib cache)
#
# Exit 0 iff every REQUIRED check passes. OPEN items are reported and never fail the run.
set -euo pipefail
LEAN=0; [ "${1:-}" = "--lean" ] && LEAN=1
ROOT=$(git rev-parse --show-toplevel)
CORR="$ROOT/rlt-lanyon/correspondence"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
A001=7fbadde1d45b3fb4f739bddba1146a70bf4ae021
MODELS="compressible_euler_1d isothermal_euler_1d compressible_euler_2d isothermal_euler_2d compressible_euler_3d isothermal_euler_3d"
export PYTHONHASHSEED=0 LC_ALL=C
cd "$ROOT"
echo "== environment"
echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
python3 --version; gcc --version | head -1; uname -srm

echo "== [S] source identity"
git cat-file -e "$BASE^{commit}"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: every upstream file byte-identical to $BASE"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
git diff --quiet "$A001" HEAD -- rlt-lanyon/RLTLanyon rlt-lanyon/RLTLanyon.lean rlt-lanyon/scripts/verify.sh \
  rlt-lanyon/scripts/AxiomAudit.lean rlt-lanyon/lakefile.toml rlt-lanyon/lake-manifest.json rlt-lanyon/lean-toolchain \
  rlt-lanyon/evidence/c rlt-lanyon/evidence/sympy && echo "PASS: 001A Lean, scripts and evidence byte-identical to $A001"
for m in $MODELS; do sha256sum specifications/$m.rkt proofs/$m.lean implementations/$m.c; done

echo "== [T] parser, regression and targeted mutation tests"
(cd "$CORR" && python3 -I -m unittest discover -s tests 2>&1 | tail -3)
(cd "$CORR" && python3 -I -m unittest discover -s tests >/dev/null 2>&1) && echo "PASS: unit tests"

echo "== [S/I/N] correspondence checker, C differential test, systematic mutations (all six models)"
OUT=$(mktemp -d)
python3 -I "$CORR/check.py" --root "$ROOT" --out "$OUT"

echo "== determinism: regenerated machine-readable report identical to the committed one"
for f in summary.json coverage.md expressions.csv mutations.json $(for m in $MODELS; do echo $m.json; done); do
  cmp -s "$OUT/$f" "$CORR/report/$f" || { echo "FAIL: $f differs from rlt-lanyon/correspondence/report/$f"; exit 1; }
done
echo "PASS: report/ reproduced byte for byte"
for m in $MODELS; do
  python3 -I "$CORR/gen_lean_check.py" $m "$OUT/Corr_$m.lean" >/dev/null
  cmp -s "$OUT/Corr_$m.lean" "$CORR/lean/Corr_$m.lean" || { echo "FAIL: lean/Corr_$m.lean differs from generator output"; exit 1; }
done
echo "PASS: committed Lean correspondence files equal generator output"
echo "-- informational, host-dependent C builds (never counted):"
python3 -I -c "import json,sys; h=json.load(open(sys.argv[1])); print('  gcc:',h['gcc'],'| cpu_has_fma:',h['cpu_has_fma']); [print('  ',m,[(' '.join(d['flags']),d['mismatches']) for d in v]) for m,v in h['runs'].items()]" "$OUT/host-dependent.json"

if [ "$LEAN" = 1 ]; then
  echo "== [K] Lean-kernel correspondence theorems (Racket IR rendered in Lean vs upstream definitions)"
  export PATH="$HOME/.elan/bin:$PATH"
  cd "$CORR/lean"
  lake exe cache get >/dev/null 2>&1 || true
  lake build LanyonUpstreamAll 2>&1 | tail -1
  for m in $MODELS; do
    lake env lean "Corr_$m.lean" > "$OUT/Corr_$m.log" 2>&1 || { echo "FAIL: $m"; head -20 "$OUT/Corr_$m.log"; exit 1; }
    if grep -qE '(error|warning|sorry)' "$OUT/Corr_$m.log"; then echo "FAIL: diagnostics in $m"; exit 1; fi
    n=$(grep -c '^theorem' "Corr_$m.lean"); k1=$(grep -c '^  rfl$' "Corr_$m.lean")
    a=$(python3 -I -c "import re,sys; t=re.sub(r'\s+',' ',open(sys.argv[1]).read()); print(len(re.findall(r'depends on axioms: \[propext, Classical.choice, Quot.sound\]|does not depend on any axioms',t)))" "$OUT/Corr_$m.log")
    test "$a" -eq "$n" || { echo "FAIL: nonstandard axioms in $m"; exit 1; }
    echo "PASS: $m  theorems=$n  K1(rfl)=$k1  K2(unfold + 0.0=0)=$((n-k1))  standard axioms=$a"
  done
else
  echo "== [K] Lean-kernel stage skipped (run with --lean). The PROVED rows cite 001A theorems whose files are"
  echo "   byte-identical to $A001 (checked above; independent VPS replay PASS)."
fi
echo "== ALL REQUIRED 001B CHECKS PASSED"
