#!/usr/bin/env python3
"""RLT-LANYON-001C machine-readable coverage report (deterministic, Python only).

Usage: python3 -I validity_report.py [--out FILE]   (default report/validity-coverage.json)
Records, per model, PASS / FAIL / OPEN separately for:
  generation (committed Lean = generator output), oracle agreement, Racket<->Lean and Lean<->C
  correspondence of each predicate, the kernel-checked correspondence theorems (by name), the
  assumption-mutation results, and what the validity conditions imply (theorem names, or OPEN).
Theorem names are checked to exist in the Lean sources; the Lean stage of verify-001c.sh checks them.
"""
import argparse, hashlib, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'tests'))
import gen_validity as G  # noqa: E402
import oracle_validity as O  # noqa: E402
from rltcorr import predicate, model as M  # noqa: E402
from rltcorr.vmutate import mutations  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
LEAN = os.path.join(HERE, 'lean', 'RLTValidity')

# What the published validity conditions imply, per model (x direction).
IMPLICATIONS = {
    'compressible_euler_1d': [
        ('PROVED', 'Valid holds at rho=1, m=2, E=1, gamma=7/5, where p = -2/5 (outside Admissible)', 'CompressibleEuler1D', ['valid_witness', 'witness_outside_admissible']),
        ('PROVED', 'Admissible <-> Valid and p > 0 (energy > 0 is redundant given p > 0)', 'CompressibleEuler1D', ['admissible_iff_valid_and_pressure_pos', 'energy_pos_of_admissible']),
        ('PROVED', 'Valid -> (strict ordering lambda1 < lambda2 < lambda3 <-> p > 0)', 'CompressibleEuler1D', ['strictly_ordered_iff_pressure_pos']),
        ('PROVED', 'Valid -> (Jacobian real-diagonalizable <-> p > 0); p = 0 already fails', 'CompressibleEuler1D', ['diagonalizable_iff_pressure_pos', 'valid_zero_pressure_witness']),
        ('PROVED', 'Valid alone implies neither strict ordering nor real diagonalizability', 'CompressibleEuler1D', ['valid_not_sufficient_strict', 'valid_not_sufficient_diagonalizable']),
        ('PROVED', 'Valid -> Jacobian is the Frechet derivative of the flux (needs rho != 0 only)', 'CompressibleEuler1D', ['jacobian_is_derivative_of_valid']),
    ],
    'isothermal_euler_1d': [
        ('PROVED', 'Valid -> characteristic speeds are exactly the real roots of det(J - mu I)', 'IsothermalEuler1D', ['charEq_iff']),
        ('PROVED', 'Valid -> lambda1 < lambda2 (strict hyperbolicity)', 'IsothermalEuler1D', ['strictly_ordered']),
        ('PROVED', 'Valid -> real eigenbasis, det R = 2 vt != 0', 'IsothermalEuler1D', ['diagonalization']),
        ('OPEN', 'Jacobian = derivative of the flux', None, []),
    ],
    'compressible_euler_2d': [
        ('PROVED', 'listed eigenvalues repeat (lambda2 = lambda3) at every state', 'MultiD', ['compressible_2d_repeated']),
        ('PROVED', 'Valid does not separate the acoustic speeds (witness with p < 0)', 'MultiD', ['compressible_2d_valid_acoustic_collapse']),
        ('OPEN', 'listed eigenvalues are the Jacobian eigenvalues; real diagonalizability under Valid and p > 0', None, []),
    ],
    'isothermal_euler_2d': [
        ('PROVED', 'Valid -> listed speeds strictly ordered lambda1 < lambda2 < lambda3', 'MultiD', ['isothermal_2d_ordered']),
        ('OPEN', 'listed eigenvalues are the Jacobian eigenvalues; real diagonalizability', None, []),
    ],
    'compressible_euler_3d': [
        ('PROVED', 'listed eigenvalues repeat (lambda2 = lambda3 = lambda4) at every state', 'MultiD', ['compressible_3d_repeated']),
        ('PROVED', 'Valid does not separate the acoustic speeds (witness with p < 0)', 'MultiD', ['compressible_3d_valid_acoustic_collapse']),
        ('OPEN', 'listed eigenvalues are the Jacobian eigenvalues; real diagonalizability under Valid and p > 0', None, []),
    ],
    'isothermal_euler_3d': [
        ('PROVED', 'listed eigenvalues repeat (lambda2 = lambda3) at every state', 'MultiD', ['isothermal_3d_repeated']),
        ('PROVED', 'Valid -> lambda1 < lambda2 = lambda3 < lambda4', 'MultiD', ['isothermal_3d_ordered']),
        ('OPEN', 'listed eigenvalues are the Jacobian eigenvalues; real diagonalizability', None, []),
    ],
}
ALWAYS_OPEN = ['physical interpretation of the validity conditions', 'IEEE-754 behaviour of the C validity predicates']


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', default=os.path.join(HERE, 'report', 'validity-coverage.json'))
    a = ap.parse_args()
    rep = {'stage': 'RLT-LANYON-001C', 'upstream': 'a736aa5f8b17efd225c4692404e2442361d06729', 'models': {}, 'totals': {}}
    tot = {'PASS': 0, 'FAIL': 0, 'OPEN': 0}

    def rec(d, key, status, **kw):
        d[key] = {'status': status, **kw}; tot[status] += 1

    for m in G.MODELS:
        text = open(f'{ROOT}/specifications/{m}.rkt').read()
        sha = hashlib.sha256(text.encode()).hexdigest()
        g = G.generate(m, text, sha)
        o = O.expected(text)
        gen_path = os.path.join(LEAN, 'Gen', f'{m}.lean')
        committed = open(gen_path).read()
        C = M.CModel(open(f'{ROOT}/implementations/{m}.c').read(), m)
        spec = M.Spec(text)
        md = {'source_sha256': sha, 'checks': {}, 'predicates': {}, 'implications': [], 'open_by_design': ALWAYS_OPEN}
        rec(md['checks'], 'committed_equals_generator', 'PASS' if committed == g['lean_text'] else 'FAIL')
        for name, key, cfn in (('StateValid', 'state-assumptions', f'{m}_state_valid'),
                               ('ParametersValid', 'parameters-assumptions', f'{m}_parameters_valid')):
            p = g['predicates'][name]
            lean_ir = predicate.read(predicate.extract(committed, name))
            rl = predicate.classify(spec.assumptions(key), lean_ir)
            lc = predicate.classify(lean_ir, C.kernel(cfn)['returns'])
            d = {'spec': p['raw'], 'lean': p['lean'], 'deep': p['deep'],
                 'kernel_theorem': f'RLTValidity.{m}.{name}_iff_spec'}
            rec(d, 'oracle', 'PASS' if (p['lean'], p['deep']) == (o[name]['lean'], o[name]['deep']) else 'FAIL')
            rec(d, 'racket_to_lean', rl['status'], cls=rl['class'])
            rec(d, 'lean_to_c', lc['status'], cls=lc['class'], c_function=cfn)
            rec(d, 'kernel_theorem_present', 'PASS' if f'theorem {name}_iff_spec ' in committed else 'FAIL')
            md['predicates'][name] = d
        rec(md['checks'], 'Valid_iff_spec_present', 'PASS' if 'theorem Valid_iff_spec ' in committed else 'FAIL')
        mut = {'total': 0, 'tracked_by_generator': 0, 'stale_rejected': 0, 'c_disagrees': 0}
        for label, mtext in mutations(text):
            name = 'StateValid' if label.startswith('state') else 'ParametersValid'
            key = 'state-assumptions' if name == 'StateValid' else 'parameters-assumptions'
            gm = G.generate(m, mtext, '')
            om = O.expected(mtext)
            mir = M.Spec(mtext).assumptions(key)
            mut['total'] += 1
            mut['tracked_by_generator'] += gm['predicates'][name]['lean'] == om[name]['lean'] != g['predicates'][name]['lean']
            mut['stale_rejected'] += predicate.classify(mir, predicate.read(predicate.extract(committed, name)))['status'] != 'PASS'
            mut['c_disagrees'] += predicate.classify(mir, C.kernel(f'{m}_state_valid' if name == 'StateValid' else f'{m}_parameters_valid')['returns'])['status'] != 'PASS'
        ok = mut['tracked_by_generator'] == mut['stale_rejected'] == mut['c_disagrees'] == mut['total']
        rec(md['checks'], 'assumption_mutations', 'PASS' if ok else 'FAIL', **mut)
        for status, stmt, fname, thms in IMPLICATIONS[m]:
            e = {'statement': stmt, 'theorems': [f'RLTValidity.Admissibility.{fname}.{t}' for t in thms] if fname else []}
            if status == 'PROVED':
                src = open(os.path.join(LEAN, f'{fname}.lean')).read()
                missing = [t for t in thms if not re.search(r'^theorem ' + re.escape(t) + r'\b', src, re.M)]
                e['status'] = 'PASS' if not missing else 'FAIL'
                e['evidence'] = 'kernel-checked (verify-001c.sh Lean stage)'
                if missing:
                    e['missing'] = missing
            else:
                e['status'] = 'OPEN'
            tot[e['status']] += 1
            md['implications'].append(e)
        tot['OPEN'] += len(ALWAYS_OPEN)
        rep['models'][m] = md
    rep['totals'] = tot
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    json.dump(rep, open(a.out, 'w'), indent=1, sort_keys=True, ensure_ascii=False)
    print('validity coverage:', ' '.join(f'{k}={v}' for k, v in tot.items()))
    return 0 if tot['FAIL'] == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
