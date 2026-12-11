"""RLT-LANYON-001F adversarial check: do the rank, nullity, Jordan-block and zero-density theorems depend
on the right definitions and claims?

Each run copies one generated 001F module into a scratch file (its imports are the built, unmutated
prior modules), applies one textual change, and records which theorems Lean rejects (error or
`sorryAx` dependence). Required: controls fully accepted; each mutant rejects every `must_fail`
theorem and accepts every `must_pass` theorem.

Usage: python3 -I mutation_check.py [--only NAME] [--json OUT]
"""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'RLTDegenerate')
PKG = os.path.join(HERE, '..', 'correspondence', 'lean')

# (name, file, [(old, new, count)], must_fail, must_pass, rationale)
MUTANTS = [
    ('control-c2dA', 'CompressibleEuler2DA', [], [], ['*'], 'harness control'),
    ('chain-scaling-c2dA', 'CompressibleEuler2DA', [('N*a*u 0, a*n 0, 0, -n 1', 'N*a*u 0, n 0, 0, -n 1', 1)],
     ['colA_1', 'colA_2', 'jbOfA_det', 'jordanA', 'kerA'], ['colA_0', 'colA_3'],
     'middle chain vector loses its (γ-1) factor'),
    ('wrong-block-size-c2dA', 'CompressibleEuler2DA', [('J3_4', 'J2_4', None)],
     ['colA_2', 'jordanA', 'kerA'], ['colA_0', 'colA_1', 'colA_3', 'jbOfA_det'],
     'claims Jordan type (2,1,1) instead of (3,1) for γ ≠ 1'),
    ('wrong-kernel-columns-c2dA', 'CompressibleEuler2DA', [('({0, 3} : Finset (Fin 4))', '({0, 1} : Finset (Fin 4))', 1)],
     ['kerA'], ['jordanA', 'colA_0', 'colA_1', 'colA_2', 'colA_3', 'jbOfA_det'],
     'kernel claimed to be spanned by the chain bottom and middle'),
    ('wrong-nullity-c2d', 'CompressibleEuler2DDegenerate',
     [('LinearMap.ker (Matrix.mulVecLin (shifted C P n U))) = 2 := by', 'LinearMap.ker (Matrix.mulVecLin (shifted C P n U))) = 3 := by', 2)],
     ['finrank_kerA', 'conjecture_needs_gamma_ne_one'], ['rankA', 'indexA', 'finrank_kerB', 'similarA', 'similarB'],
     'geometric multiplicity m-1 claimed in case γ ≠ 1'),
    ('wrong-index-i2d', 'IsothermalEuler2DDegenerate', [('shifted C P n U ≠ 0 ∧ shifted C P n U ^ 2 = 0', 'shifted C P n U ^ 2 ≠ 0 ∧ shifted C P n U ^ 3 = 0', 1)],
     ['indexV'], ['finrank_kerV', 'rankV', 'similarV'], 'nilpotency index 3 claimed at vt = 0'),
    ('shear-c3dA0', 'CompressibleEuler3DA0', [('-n 1, -n 2;', '-n 1, -n 1;', 1), ('n 0, 0; N*a*u 2', 'n 0, n 0; N*a*u 2', 1),
                                               ('0, n 0; N*a*ke', '0, 0; N*a*ke', 1),
                                               ('n 0*u 1 - n 1*u 0, n 0*u 2 - n 2*u 0]', 'n 0*u 1 - n 1*u 0, n 0*u 1 - n 1*u 0]', 1)],
     ['jbOfA0_det', 'jordanA0', 'kerA0'], ['colA0_0', 'colA0_1', 'colA0_2', 'colA0_3', 'colA0_4'],
     'two transverse vectors made dependent: still kernel vectors, no longer a basis'),
    ('zero-density-pressure-coefficient', 'ZeroDensityModels', [('(P.gas_gamma - 1) * (E - (m ⬝ᵥ m) * ρ⁻¹ / 2)) := by', '(P.gas_gamma - 2) * (E - (m ⬝ᵥ m) * ρ⁻¹ / 2)) := by', 2)],
     ['dirFlux_mom', 'dir_not_continuousAt_rho_zero', 'dir_not_differentiableAt_rho_zero'],
     ['dirFlux_energy', 'emb_continuous', 'fluxMap_not_continuousAt_rho_zero'],
     'compressible 2D/3D: Euler identity with the wrong pressure coefficient'),
    ('zero-density-1d-component', 'ZeroDensityModels', [('(fun _ x => (fluxMap C P x).2.1)', '(fun _ x => (fluxMap C P x).2.2)', 1)],
     ['fluxMap_not_continuousAt_rho_zero', 'fluxMap_not_differentiableAt_rho_zero'],
     ['dir_not_continuousAt_rho_zero', 'dirFlux_mom'], 'momentum functional replaced by the energy component (1D)'),
]


def run(mut, workdir):
    name, module, edits, must_fail, must_pass, why = mut
    text = open(os.path.join(SRC, module + '.lean')).read()
    for old, new, count in edits:
        if count is not None:
            assert text.count(old) == count, (name, old, text.count(old))
        text = text.replace(old, new)
    lines = text.split('\n')
    spans, cur = [], None
    for i, ln in enumerate(lines):
        if ln.startswith('/--'):
            nxt = next((re.match(r'(?:theorem|noncomputable def|def|noncomputable abbrev) (\S+)', x) for x in lines[i:]
                        if re.match(r'(?:theorem|noncomputable def|def|noncomputable abbrev) ', x)), None)
            cur = nxt.group(1) if nxt else None
        m = re.match(r'(?:theorem|noncomputable def|def|noncomputable abbrev) (\S+)', ln)
        if m:
            cur = m.group(1)
        if ln.startswith('namespace ') or ln.startswith('end '):
            cur = None
        spans.append(cur)
    stack, quals = [], []
    for ln in lines:
        m = re.match(r'namespace (\S+)', ln)
        if m:
            stack.append(m.group(1))
        elif re.match(r'end\b', ln):
            stack.pop()
        m = re.match(r'theorem (\S+)', ln)
        if m:
            quals.append('.'.join(stack + [m.group(1)]))
    theorems = [q.rsplit('.', 1)[1] for q in quals]
    text += '\n' + '\n'.join(f'#print axioms {q}' for q in quals) + '\n'
    path = os.path.join(workdir, f'Mut_{name.replace("-", "_")}.lean')
    open(path, 'w').write(text)
    p = subprocess.run(['lake', 'env', 'lean', path], cwd=PKG, capture_output=True, text=True)
    log = p.stdout + p.stderr
    failed, outside = set(), 0
    for m in re.finditer(r':(\d+):\d+: error', log):
        ln = int(m.group(1)) - 1
        owner = spans[ln] if ln < len(spans) else None
        if owner in theorems:
            failed.add(owner)
        else:
            outside += 1
    flat = re.sub(r'\s+', ' ', log)
    for dname, ax in re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", flat):
        if 'sorryAx' in ax:
            failed.add(dname.rsplit('.', 1)[1])
    if p.returncode != 0 and not failed and not outside:
        outside += 1
    mp = theorems if must_pass == ['*'] else must_pass
    ok = (not outside and all(t in failed for t in must_fail) and not any(t in failed for t in mp)
          and all(t in theorems for t in must_fail + mp))
    return {'name': name, 'module': module, 'rationale': why, 'theorems_in_file': len(theorems),
            'failed': sorted(failed), 'must_fail': must_fail,
            'must_pass': must_pass if must_pass != ['*'] else f'all {len(theorems)}',
            'errors_outside_theorems': outside, 'result': 'PASS' if ok else 'FAIL'}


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
            print(f"{r['result']}: {r['name']}: rejected {len(r['failed'])}/{r['theorems_in_file']} {r['failed']}", flush=True)
    if out:
        json.dump(res, open(out, 'w'), indent=1, ensure_ascii=False)
        open(out, 'a').write('\n')
    sys.exit(0 if all(r['result'] == 'PASS' for r in res) else 1)


if __name__ == '__main__':
    main()
