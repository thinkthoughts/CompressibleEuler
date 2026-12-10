"""RLT-LANYON-001D adversarial check: are the theorems tied to the published definitions?

For each mutant, a copy of the upstream definitions (structures and defs of the model namespace) is
inlined into a scratch Lean file under a fresh namespace, with one textual change to one published
definition. The 001D theorems for that model (generator output, unchanged proof scripts) follow.
Lean then reports which theorems no longer check.

* Control (no change): every theorem must check. This validates the harness.
* Each mutant lists theorems that MUST fail (the property depends on the mutated definition) and
  theorems that MUST still check (the property is independent of it). Both are enforced.

Theorems that mention the generated `Valid` predicate are omitted from the scratch file (they need the
001C modules, compiled against the real upstream); the kernel refutations in `Refutations.lean`
cover the `Valid`-level claims.

Usage: python3 -I mutation_check.py [--only NAME] [--json OUT]
"""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'correspondence'))
sys.path.insert(0, HERE)
from rltcorr import lean as L  # noqa: E402
import gen_hyperbolicity as G  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
PKG = os.path.join(HERE, '..', 'correspondence', 'lean')

# (name, model, kind, dim, def, old, new, must_fail, must_pass, rationale)
MUTANTS = [
    ('control-compressible-2d', 'compressible_euler_2d', 'compressible', 2, None, None, None, [], ['*'],
     'harness control: unmodified upstream'),
    ('jacobian-entry-c2d-x', 'compressible_euler_2d', 'compressible', 2, 'xFluxJacobianExprs',
     'd_energy := (gas_gamma - 1)', 'd_energy := (gas_gamma - 2)',
     ['x_hasFDerivAt', 'x_det', 'x_eigen_core'], ['y_hasFDerivAt', 'y_det', 'y_eigen_core', 'x_lambda_eq'],
     'one entry of the x Jacobian (∂F_mx/∂E) changed'),
    ('flux-only-c2d-x', 'compressible_euler_2d', 'compressible', 2, 'xFluxExprs',
     'flux_momy := ((momx * momy) / rho)', 'flux_momy := ((momx * momy) / (2 * rho))',
     ['x_hasFDerivAt'], ['x_det', 'x_eigen_core', 'x_roots', 'y_hasFDerivAt'],
     'flux changed, Jacobian kept: only the derivative link must break'),
    ('eigenvalue-c2d-y', 'compressible_euler_2d', 'compressible', 2, 'yFluxJacobianEigenExprs',
     'lambda4 := ((momy / rho) + (Real.sqrt', 'lambda4 := ((momy / rho) + 2 * (Real.sqrt',
     ['y_lambda_eq', 'y_roots', 'y_diagonalization', 'y_det_eq_prod_iff', 'y_eigenpairs', 'y_diagonalizable_iff'],
     ['y_det', 'y_hasFDerivAt', 'y_eigen_core', 'x_roots', 'x_diagonalizable_iff'],
     'largest published y speed scaled: listed speeds no longer eigenvalues'),
    ('repeated-eigenvalue-c2d-x', 'compressible_euler_2d', 'compressible', 2, 'xFluxJacobianEigenExprs',
     'lambda3 := (momx / rho)', 'lambda3 := (momy / rho)',
     ['x_lambda_eq', 'x_roots', 'x_diagonalization', 'x_repeated', 'x_det_eq_prod_iff'],
     ['x_det', 'x_eigen_core', 'x_hasFDerivAt', 'y_roots'],
     'one copy of the repeated advection speed replaced by the transverse velocity'),
    ('wavespeed-c2d-x', 'compressible_euler_2d', 'compressible', 2, 'xWaveSpeedExprs',
     'mu1 := ((momx / rho) - (Real.sqrt', 'mu1 := ((momx / rho) - 2 * (Real.sqrt',
     ['x_mu_eq_lambda'], ['x_roots', 'x_diagonalization'],
     'published wave-speed estimate decoupled from the eigenvalue list'),
    ('jacobian-entry-c3d-z', 'compressible_euler_3d', 'compressible', 3, 'zFluxJacobianExprs',
     'd_momz := 1', 'd_momz := 2',
     ['z_hasFDerivAt', 'z_det', 'z_eigen_core'], ['x_det', 'y_det', 'x_eigen_core'],
     'mass-flux row of the z Jacobian changed'),
    ('jacobian-entry-i2d-y', 'isothermal_euler_2d', 'isothermal', 2, 'yFluxJacobianExprs',
     '(vt * vt)', '(vt * vt * 2)',
     ['y_hasFDerivAt', 'y_det', 'y_eigen'], ['x_hasFDerivAt', 'x_det', 'x_eigen'],
     'sound-speed term of the y Jacobian doubled'),
    ('eigenvalue-i3d-x', 'isothermal_euler_3d', 'isothermal', 3, 'xFluxJacobianEigenExprs',
     'lambda2 := (momx / rho)', 'lambda2 := (momy / rho)',
     ['x_det', 'x_roots', 'x_eigen', 'x_diagonalizable_iff', 'x_repeated'], ['x_hasFDerivAt', 'y_det', 'z_eigen'],
     'repeated advection speed replaced by a transverse velocity'),
]


def upstream_inline(model, defname, old, new):
    text = open(os.path.join(ROOT, 'proofs', model + '.lean')).read()
    parts = []
    hit = 0
    for ns, kw, seg in L.segments(text):
        if ns != model or kw not in ('structure', 'def', 'noncomputable def'):
            continue
        name = seg.split()[2] if kw == 'noncomputable def' else seg.split()[1]
        if defname and name == defname:
            assert seg.count(old) >= 1, (defname, old)
            seg = seg.replace(old, new, 1)
            hit += 1
        parts.append(seg.rstrip())
    assert hit == (1 if defname else 0), (model, defname)
    return f'namespace mut_{model}\n\n' + '\n\n'.join(parts) + f'\n\nend mut_{model}\n'


def theorem_chunks(kind, dim, model):
    gen = G.emit_model(kind, dim)
    body = gen.split('-/\n', 1)[1]          # drop imports, options and module doc
    body = body.replace(f'open _root_.{model} ', f'open _root_.mut_{model} ')
    body = body.replace(f'namespace RLTHyperbolicity.{model}', f'namespace RLTHyperbolicity.mut_{model}')
    body = body.replace(f'end RLTHyperbolicity.{model}', f'end RLTHyperbolicity.mut_{model}')
    body = re.sub(r'^open RLTValidity.*\n', '', body, flags=re.M)
    chunks = [c for c in body.split('\n\n') if 'Valid' not in c]
    return chunks


def run(mut, workdir):
    name, model, kind, dim, defname, old, new, must_fail, must_pass, why = mut
    head = 'import RLTHyperbolicity.Generic\nimport RLTHyperbolicity.Det\n' + G.HEADER_OPTS + '\n'
    up = upstream_inline(model, defname, old, new)
    chunks = theorem_chunks(kind, dim, model)
    text = head + up + '\n' + '\n\n'.join(chunks) + '\n'
    path = os.path.join(workdir, f'Mut_{name.replace("-", "_")}.lean')
    open(path, 'w').write(text)
    # map line -> declaration (a doc comment belongs to the declaration that follows it)
    lines = text.split('\n')
    spans = [None] * len(lines)
    # forward pass: lines between declarations inherit the preceding declaration unless a doc starts
    fwd = None
    for i, ln in enumerate(lines):
        m = re.match(r'(?:theorem|noncomputable def|def) (\S+)', ln)
        if ln.startswith('/--'):
            nxt = next((re.match(r'(?:theorem|noncomputable def|def) (\S+)', x) for x in lines[i:]
                        if re.match(r'(?:theorem|noncomputable def|def) ', x)), None)
            fwd = nxt.group(1) if nxt else None
        elif m:
            fwd = m.group(1)
        elif ln.startswith('namespace ') or ln.startswith('end '):
            fwd = None
        spans[i] = fwd
    theorems = [m for m in re.findall(r'^theorem (\S+)', text, re.M)]
    # a theorem is established only if it checks and its axioms exclude `sorryAx`
    ns = re.search(r'^namespace (RLTHyperbolicity\S+)', text, re.M).group(1)
    text += '\n' + '\n'.join(f'#print axioms {ns}.{t}' for t in theorems) + '\n'
    open(path, 'w').write(text)
    p = subprocess.run(['lake', 'env', 'lean', path], cwd=PKG, capture_output=True, text=True)
    failed, upstream_err = set(), 0
    log = p.stdout + p.stderr
    for m in re.finditer(r':(\d+):\d+: error', log):
        ln = int(m.group(1)) - 1
        owner = spans[ln] if ln < len(spans) else None
        if owner in theorems:
            failed.add(owner)
        else:
            upstream_err += 1
    flat = re.sub(r'\s+', ' ', log)
    for dname, ax in re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", flat):
        if 'sorryAx' in ax:
            failed.add(dname.rsplit('.', 1)[1])
    if must_pass == ['*']:
        must_pass = theorems
    ok = (not upstream_err and all(t in failed for t in must_fail)
          and not any(t in failed for t in must_pass))
    return {'name': name, 'model': model, 'definition': defname, 'change': [old, new], 'rationale': why,
            'theorems_in_file': len(theorems), 'failed': sorted(failed), 'must_fail': must_fail,
            'must_pass': must_pass if len(must_pass) < 12 else f'all {len(must_pass)}',
            'errors_outside_theorems': upstream_err, 'result': 'PASS' if ok else 'FAIL'}


def main():
    only = sys.argv[sys.argv.index('--only') + 1] if '--only' in sys.argv else None
    out = sys.argv[sys.argv.index('--json') + 1] if '--json' in sys.argv else None
    res = []
    with tempfile.TemporaryDirectory() as d:
        for m in MUTANTS:
            if only and m[0] != only:
                continue
            r = run(m, d)
            res.append(r)
            print(f"{r['result']}: {r['name']}: failed {len(r['failed'])}/{r['theorems_in_file']} "
                  f"{r['failed']}", flush=True)
    if out:
        json.dump(res, open(out, 'w'), indent=1, ensure_ascii=False)
        open(out, 'a').write('\n')
    sys.exit(0 if all(r['result'] == 'PASS' for r in res) else 1)


if __name__ == '__main__':
    main()
