#!/usr/bin/env python3
"""RLT-LANYON-001C: show the Lean kernel tracks specification changes.

For each assumption mutation of one model, writes into OUT:
  Stale.lean  one theorem per mutant stating that the COMMITTED generated predicate is equivalent
              to the meaning of the MUTATED specification (deep embedding regenerated from the
              mutant). Every theorem must be rejected by Lean.
  Fresh.lean  the complete regenerated module for every mutant (own namespace). Must check cleanly.
Then runs `lake env lean` on both (cwd: the correspondence Lake package) and checks the outcome.
Usage: python3 -I lean_stale_check.py MODEL OUT_DIR
"""
import hashlib, os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_validity as G  # noqa: E402
from rltcorr.vmutate import mutations  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))


def main(model, out):
    os.makedirs(out, exist_ok=True)
    text = open(f'{ROOT}/specifications/{model}.rkt').read()
    stale = [f'import RLTValidity.Gen.{model}', '', 'open RLTValidity', '']
    fresh = [f'import {model}', 'import RLTValidity.Spec', '']
    spans = []
    for k, (label, mtext) in enumerate(mutations(text)):
        g = G.generate(model, mtext, hashlib.sha256(mtext.encode()).hexdigest())
        body = g['lean_text']
        ns = f'RLTValidity.Mut{k}.{model}'
        # Fresh: the regenerated module, renamed into its own namespace (imports hoisted)
        fb = body.split(f'namespace RLTValidity.{model}', 1)[1].split(f'end RLTValidity.{model}', 1)[0]
        fresh += [f'-- mutant {k}: {label}', f'namespace {ns}', fb.strip(), f'end {ns}', '']
        # Stale: mutated deep embedding + Var/env, committed shallow predicate
        name = 'StateValid' if label.startswith('state') else 'ParametersValid'
        dname = 'stateAssumptions' if name == 'StateValid' else 'parametersAssumptions'
        grp = 'U' if name == 'StateValid' else 'P'
        decls = re.findall(r'(inductive Var where\n(?:  \|.*\n)+|noncomputable def env[\s\S]*?\n\n|def ' + dname + r' :[\s\S]*?\n\n)', body)
        stale += [f'-- mutant {k}: {label}', f'namespace RLTValidity.Stale{k}', *[d.rstrip() for d in decls]]
        start = sum(x.count('\n') + 1 for x in stale)        # first line of the theorem
        stale += [f'theorem stale_{k} (P : {model}.Parameters) (U : {model}.State) :',
                  f'    RLTValidity.{model}.{name} {grp} ↔ Atom.denoteAll (env P U) {dname} := by',
                  f'  simp only [RLTValidity.{model}.{name}, {dname}, Atom.denoteAll, Atom.denote, Term.denote, env]',
                  '  norm_num', f'end RLTValidity.Stale{k}', '']
        spans.append((k, label, start + 1, sum(x.count('\n') + 1 for x in stale)))
    open(os.path.join(out, 'Stale.lean'), 'w').write('\n'.join(stale) + '\n')
    open(os.path.join(out, 'Fresh.lean'), 'w').write('\n'.join(fresh) + '\n')
    pkg = os.path.join(HERE, 'lean')
    env = dict(os.environ, PATH=os.path.expanduser('~/.elan/bin') + ':' + os.environ['PATH'])
    rs = subprocess.run(['lake', 'env', 'lean', os.path.join(out, 'Stale.lean')], cwd=pkg, capture_output=True, text=True, env=env)
    rf = subprocess.run(['lake', 'env', 'lean', os.path.join(out, 'Fresh.lean')], cwd=pkg, capture_output=True, text=True, env=env)
    err_lines = [int(m.group(1)) for m in re.finditer(r'Stale\.lean:(\d+):\d+: error', rs.stdout + rs.stderr)]
    ok = True
    for k, label, a, b in spans:
        rejected = any(a <= ln <= b for ln in err_lines)
        print(f"{'PASS' if rejected else 'FAIL'}: stale predicate rejected by Lean inside theorem stale_{k} ({label})")
        ok &= rejected
    fresh_errors = len(re.findall(r'error', rf.stdout + rf.stderr))
    print(f"{'PASS' if rf.returncode == 0 and fresh_errors == 0 else 'FAIL'}: {len(spans)} regenerated mutant modules check cleanly")
    ok &= rf.returncode == 0 and fresh_errors == 0
    print('RESULT:', 'PASS' if ok else 'FAIL')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1], sys.argv[2]))
