#!/usr/bin/env bash
# RLT-LANYON-001A verification script.
# Run from a checkout of thinkthoughts/CompressibleEuler, branch rlt-lanyon-001:
#   bash rlt-lanyon/scripts/verify.sh
# Exit status 0 means every check below passed. Each check reports its own evidence class:
#   [SRC] source preservation   [K] Lean kernel   [C] C behaviour   [X] external algebra (SymPy)
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
PKG="$ROOT/rlt-lanyon"
BASE=a736aa5f8b17efd225c4692404e2442361d06729
UPSTREAM_LEAN_SHA256=d2d08be76ecef449f93513f2d49904ce8379b9886a034502734d72cddff24a61
cd "$ROOT"
echo "== environment"
echo "date: $(date -u +%FT%TZ)"; echo "HEAD: $(git rev-parse HEAD) ($(git rev-parse --abbrev-ref HEAD))"
uname -srm

echo "== [SRC] upstream files byte-identical to $BASE (everything outside rlt-lanyon/)"
git cat-file -e "$BASE^{commit}"
git diff --quiet "$BASE" HEAD -- . ':(exclude)rlt-lanyon' && echo "PASS: no upstream file changed since $BASE"
test -z "$(git status --porcelain -- . ':(exclude)rlt-lanyon')" && echo "PASS: working tree clean outside rlt-lanyon/"
echo "$UPSTREAM_LEAN_SHA256  proofs/compressible_euler_1d.lean" | sha256sum -c -

echo "== [K] toolchain"
cd "$PKG"
export PATH="$HOME/.elan/bin:$PATH"
cat lean-toolchain
python3 -I -c 'import json;[print("dependency", d["name"], d["rev"], d.get("inputRev")) for d in json.load(open("lake-manifest.json"))["packages"]]'
lean --version

echo "== [K] forbidden tokens in RLT sources"
if grep -nE '\b(sorry|admit|native_decide|implemented_by|extern|unsafe)\b|^\s*axiom\s|decide := true' RLTLanyon.lean RLTLanyon/*.lean; then
  echo "FAIL: forbidden token found"; exit 1; fi
echo "PASS: none of sorry/admit/axiom/native_decide/implemented_by/extern/unsafe"

echo "== [K] build (upstream module compiled verbatim + RLT modules)"
lake exe cache get >/dev/null
rm -rf .lake/build
lake build 2>&1 | tee /tmp/rlt-lanyon-build.log | tail -3
if grep -qE '^(warning|error)' /tmp/rlt-lanyon-build.log; then echo "FAIL: warnings or errors"; exit 1; fi
echo "PASS: build clean (no warnings)"

echo "== [K] declaration-specific axioms"
lake env lean scripts/AxiomAudit.lean > /tmp/rlt-lanyon-axioms.log 2>&1
tr '\n' ' ' < /tmp/rlt-lanyon-axioms.log | sed "s/'RLT/\n'RLT/g" | sed '/^\s*$/d' | sed 's/  */ /g'
echo
python3 -I - /tmp/rlt-lanyon-axioms.log <<'PY'
import re,sys
t=open(sys.argv[1]).read().replace('\n',' ')
decls=re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]",t)
nodeps=re.findall(r"'([^']+)' does not depend on any axioms",t)
allowed={'propext','Classical.choice','Quot.sound'}
bad=[(d,a) for d,a in decls if not set(x.strip() for x in a.split(','))<=allowed]
n=len(decls)+len(nodeps)
print(f"declarations audited: {n}")
if bad or n!=32: print("FAIL:",bad); sys.exit(1)
print("PASS: every declaration depends only on propext, Classical.choice, Quot.sound")
PY

echo "== [C] published C behaviour at the counterexample state (separate evidence class)"
TMP=$(mktemp -d)
gcc -std=c11 -O2 -w -I "$ROOT/implementations" evidence/c/harness_compressible_euler_1d.c -o "$TMP/harness" -lm
"$TMP/harness"

echo "== [X] SymPy cross-check (external, informational)"
if python3 -c 'import sympy' 2>/dev/null; then python3 -I evidence/sympy/jacobian_eigen_check_1d.py; else echo "SKIP: sympy unavailable"; fi
echo "== ALL CHECKS PASSED"
