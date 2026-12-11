"""RLT-LANYON-001E adversarial check: are the directional theorems tied to their definitions?

Each run concatenates generated 001E parts of one model into a scratch Lean file (importing only the
001D model module and `RLTDirectional.Generic`), applies one textual change to a 001E *definition*,
and records which theorems Lean rejects. A theorem is rejected if it errors or depends on `sorryAx`.

Required: the control is fully accepted; each mutant rejects every theorem in `must_fail` and
accepts every theorem in `must_pass`. Mutated: directional Jacobian coefficients, projected
velocity, acoustic scaling and transverse (shear) vectors of the eigenbasis.

Usage: python3 -I mutation_check.py [--only NAME] [--json OUT]
"""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'RLTDirectional')
PKG = os.path.join(HERE, '..', 'correspondence', 'lean')

C2 = ('CompressibleEuler2D', ['', 'Eigen', 'Basis'])
I3 = ('IsothermalEuler3D', ['', 'Eigen0'])

# (name, (module, parts), file-suffix, old, new, count, must_fail, must_pass, rationale)
MUTANTS = [
    ('control-c2d', C2, None, None, None, 0, [], ['*'], 'harness control: unmodified 001E text'),
    ('dirJac-coefficient-c2d', C2, '', '  n 0 • xJac C P U + n 1 • yJac C P U', '  n 0 • xJac C P U + n 1 • xJac C P U', 1,
     ['dir_hasFDerivAt', 'dir_det', 'dir_ne_smul_one', 'dir_col_0', 'dir_col_3', 'dir_eigen_core',
      'dir_diagonalization', 'dir_diagonalizable_iff', 'dir_diagonalizable_iff_pressure_pos'],
     ['dir_zero', 'dirJac_single_x', 'proj_single_y', 'eigvecOf_det', 'shear_orthogonal', 'H_sub_ke',
      'dirEigvec_single_x'],
     'A(n) built from x and x instead of x and y'),
    ('projected-velocity-c2d', C2, '', 'n 1 * (U.momy / U.rho)\n', 'n 1 * (U.momx / U.rho)\n', 1,
     ['dir_det', 'dir_roots', 'dir_col_0', 'dir_col_1', 'dir_col_2', 'dir_col_3', 'dir_eigen_core',
      'proj_single_y', 'dir_diagonalization', 'dir_det_split_iff'],
     ['dir_hasFDerivAt', 'dir_ne_smul_one', 'dir_zero', 'eigvecOf_det', 'shear_orthogonal', 'dirJac_single_y'],
     'q = n·u uses the x velocity for the y component'),
    ('shear-vector-c2d', C2, 'Eigen', 'u 0, -n 1, N*u 0', 'u 0, n 1, N*u 0', 1,
     ['dir_col_2', 'eigvecOf_det', 'dir_eigen_core', 'dir_diagonalization', 'dirEigvec_single_y'],
     ['dir_col_0', 'dir_col_1', 'dir_col_3', 'dir_det', 'dir_hasFDerivAt', 'dirEigvec_single_x'],
     'transverse vector t = (n₁, n₀), not orthogonal to n'),
    ('acoustic-scaling-c2d', C2, 'Eigen', 'N*u 0 - n 0*s, u 0', 'N*u 0 - N*n 0*s, u 0', 1,
     ['dir_col_0', 'eigvecOf_det', 'dir_eigen_core', 'dir_diagonalization'],
     ['dir_col_1', 'dir_col_2', 'dir_col_3', 'dir_det', 'dirEigvec_single_x'],
     'acoustic ∓ column: s n scaled by an extra n·n'),
    ('control-i3d', I3, None, None, None, 0, [], ['*'], 'harness control: unmodified 001E text'),
    ('duplicate-shear-i3d', I3, 'Eigen0', None, None, 0,
     ['eigvecOf0_det', 'dir_eigen_core0'],
     ['dir_col0_0', 'dir_col0_1', 'dir_col0_2', 'dir_col0_3', 'shear0_orthogonal', 'dir_det'],
     'second transverse vector replaced by the first: still eigenvectors, no longer a basis'),
]
DUP_SHEAR = [('-n 1, -n 2,', '-n 1, -n 1,'), ('n 0, 0, N*u 1', 'n 0, n 0, N*u 1'), ('0, n 0, N*u 2', '0, 0, N*u 2')]


def assemble(module, parts, target, old, new, count, name):
    texts = []
    imports = set()
    for p in parts:
        t = open(os.path.join(SRC, f'{module}{p}.lean')).read()
        if p == target:
            if name.startswith('duplicate-shear'):
                for o, nw in DUP_SHEAR:
                    assert t.count(o) == 1, o
                    t = t.replace(o, nw)
            else:
                assert t.count(old) == count, (name, t.count(old))
                t = t.replace(old, new)
        for ln in t.split('\n'):
            if ln.startswith('import ') and not ln.startswith(f'import RLTDirectional.{module}'):
                imports.add(ln)
        body = t.split('\n')
        start = next(i for i, ln in enumerate(body) if ln.startswith('namespace RLTDirectional.'))
        texts.append('\n'.join(body[start:]))
    opts = [ln for ln in open(os.path.join(SRC, f'{module}.lean')).read().split('\n') if ln.startswith('set_option')]
    return '\n'.join(sorted(imports)) + '\n' + '\n'.join(opts) + '\n\n' + '\n\n'.join(texts) + '\n'


def run(mut, workdir):
    name, (module, parts), target, old, new, count, must_fail, must_pass, why = mut
    text = assemble(module, parts, target, old, new, count, name)
    lines = text.split('\n')
    spans, cur = [], None
    for i, ln in enumerate(lines):
        if ln.startswith('/--'):
            nxt = next((re.match(r'(?:theorem|noncomputable def|def) (\S+)', x) for x in lines[i:]
                        if re.match(r'(?:theorem|noncomputable def|def) ', x)), None)
            cur = nxt.group(1) if nxt else None
        m = re.match(r'(?:theorem|noncomputable def|def) (\S+)', ln)
        if m:
            cur = m.group(1)
        if ln.startswith('namespace ') or ln.startswith('end '):
            cur = None
        spans.append(cur)
    theorems = re.findall(r'^theorem (\S+)', text, re.M)
    ns = re.search(r'^namespace (RLTDirectional\.\S+)', text, re.M).group(1)
    text += '\n' + '\n'.join(f'#print axioms {ns}.{t}' for t in theorems) + '\n'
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
        outside += 1  # e.g. killed process
    mp = theorems if must_pass == ['*'] else must_pass
    ok = (not outside and all(t in failed for t in must_fail) and not any(t in failed for t in mp)
          and all(t in theorems for t in must_fail + mp))
    return {'name': name, 'module': module, 'parts': parts, 'target_part': target, 'rationale': why,
            'theorems_in_file': len(theorems), 'failed': sorted(failed), 'must_fail': must_fail,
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
            print(f"{r['result']}: {r['name']}: rejected {len(r['failed'])}/{r['theorems_in_file']} {r['failed']}",
                  flush=True)
    if out:
        json.dump(res, open(out, 'w'), indent=1, ensure_ascii=False)
        open(out, 'a').write('\n')
    sys.exit(0 if all(r['result'] == 'PASS' for r in res) else 1)


if __name__ == '__main__':
    main()
