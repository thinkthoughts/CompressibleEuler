"""RLT-LANYON-001D mathematical coverage report (machine-readable).

Every PASS entry names Lean declarations; the script fails if a named declaration is absent from the
sources, so the registry cannot drift from the proofs. Lean evidence, SymPy-oracle evidence and
mutation evidence are recorded in separate sections.

Usage: python3 -I coverage_report.py --out report/coverage-001d.json
       [--oracle report/oracle-sympy.json] [--mutations report/mutations-001d.json]
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'RLTHyperbolicity')
UPSTREAM = 'a736aa5f8b17efd225c4692404e2442361d06729'
BASE = '2b7d23d'


def declarations():
    names = set()
    for f in sorted(os.listdir(SRC)):
        if not f.endswith('.lean'):
            continue
        stack = []
        for ln in open(os.path.join(SRC, f)):
            m = re.match(r'(namespace|section)\b ?(\S*)', ln)
            if m:
                stack.append(m.group(2) if m.group(1) == 'namespace' else '')
            elif re.match(r'end (\S+)', ln):
                stack.pop()
            m = re.match(r'(?:theorem|noncomputable def|def) (\S+)', ln)
            if m:
                names.add('.'.join([x for x in stack if x] + [m.group(1)]))
    return names


MULTI = {
    'compressible_euler_2d': ('compressible', ['x', 'y']),
    'compressible_euler_3d': ('compressible', ['x', 'y', 'z']),
    'isothermal_euler_2d': ('isothermal', ['x', 'y']),
    'isothermal_euler_3d': ('isothermal', ['x', 'y', 'z']),
}


def ns(model):
    return f'RLTHyperbolicity.{model}'


def properties(model, kind, d):
    N = ns(model)
    P = {
        'P1_jacobian_is_frechet_derivative_of_flux': {
            'hypotheses': ['rho != 0'], 'kind': 'substantive',
            'theorems': [f'{N}.{d}_hasFDerivAt', f'{N}.{d}_hasFDerivAt_state', f'{N}.{d}_fderiv']},
        'P2_published_speeds_are_eigenvalues': {
            'hypotheses': ['rho != 0'], 'kind': 'substantive',
            'theorems': [f'{N}.{d}_roots', f'{N}.{d}_eigenpairs']},
        'P3_characteristic_polynomial_factorisation_with_multiplicity': {
            'hypotheses': ['rho != 0'] + (['radicand >= 0 (iff)'] if kind == 'compressible' else []),
            'kind': 'substantive',
            'theorems': [f'{N}.{d}_det'] + ([f'{N}.{d}_det_eq_prod_iff'] if kind == 'compressible'
                                            else [f'{N}.{d}_det_shape'])},
        'P4_complete_real_eigenbasis': {
            'hypotheses': ['rho != 0', 'radicand > 0' if kind == 'compressible' else 'vt != 0 (det R = ±2 vt)'],
            'kind': 'substantive',
            'theorems': [f'{N}.{d}_diagonalization' if kind == 'compressible' else f'{N}.{d}_eigen',
                         f'{N}.{d}_eigenpairs']},
        'P5_exact_diagonalizability_criterion': {
            'hypotheses': ['rho != 0'], 'kind': 'substantive',
            'statement': ('RealDiagonalizable J <-> radicand > 0; under Valid <-> p > 0'
                          if kind == 'compressible' else 'RealDiagonalizable J <-> vt != 0; Valid suffices'),
            'theorems': [f'{N}.{d}_diagonalizable_iff'] + (
                [f'{N}.{d}_diagonalizable_iff_pressure_pos', f'{N}.{d}_valid_not_diagonalizable',
                 f'{N}.{d}_valid_zero_pressure_not_diagonalizable']
                if kind == 'compressible' else
                [f'{N}.{d}_diagonalizable_of_valid', f'{N}.{d}_vt_zero_not_diagonalizable'])},
        'D_definitional_facts': {
            'hypotheses': [], 'kind': 'definitional (rfl)',
            'theorems': ([f'{N}.{d}_lambda_eq'] if kind == 'compressible' else []) +
                        [f'{N}.{d}_mu_eq_lambda'] +
                        ([f'{N}.{d}_repeated'] if not (kind == 'isothermal' and model.endswith('2d')) else [])},
    }
    if kind == 'compressible':
        P['P6_acoustic_separation_under_Valid'] = {
            'hypotheses': ['Valid'], 'kind': 'substantive', 'statement': 'lambda1 < lambda2 and lambda_{n-1} < lambda_n <-> p > 0',
            'theorems': [f'{N}.{d}_acoustic_separated_iff']}
    else:
        P['P6_acoustic_separation_under_Valid'] = {
            'hypotheses': ['Valid'], 'kind': 'substantive', 'theorems': [f'{N}.{d}_ordered']}
    for v in P.values():
        v['status'] = 'PASS'
    return P


def main():
    args = sys.argv
    out = args[args.index('--out') + 1]
    oracle = args[args.index('--oracle') + 1] if '--oracle' in args else None
    muts = args[args.index('--mutations') + 1] if '--mutations' in args else None
    decls = declarations()

    I1 = ns('isothermal_euler_1d')
    original = [
        {'id': '001C-OPEN-M1', 'model': 'isothermal_euler_1d',
         'statement_001C': 'Jacobian = derivative of the flux', 'status': 'PROVED',
         'hypotheses': ['rho != 0'],
         'theorems': [f'{I1}.x_hasFDerivAt', f'{I1}.x_hasFDerivAt_state', f'{I1}.x_fderiv',
                      f'{I1}.x_hyperbolic_of_valid', f'{I1}.x_diagonalizable_iff'],
         'note': "uses 001C's jacMatrix unchanged, so 001C charEq_iff / strictly_ordered / diagonalization apply"},
    ]
    k = 2
    for model, (kind, dirs) in MULTI.items():
        N = ns(model)
        thms = []
        for d in dirs:
            thms += [f'{N}.{d}_roots', f'{N}.{d}_det', f'{N}.{d}_diagonalizable_iff']
            thms += ([f'{N}.{d}_diagonalizable_iff_pressure_pos'] if kind == 'compressible'
                     else [f'{N}.{d}_diagonalizable_of_valid'])
        thms.append(f'{N}.all_directions_diagonalizable_iff' if kind == 'compressible'
                    else f'{N}.all_directions_diagonalizable')
        original.append({
            'id': f'001C-OPEN-M{k}', 'model': model,
            'statement_001C': ('listed eigenvalues are the Jacobian eigenvalues; real diagonalizability under Valid and p > 0'
                               if kind == 'compressible' else
                               'listed eigenvalues are the Jacobian eigenvalues; real diagonalizability'),
            'status': 'PROVED', 'directions': dirs, 'theorems': thms,
            'result': ('under Valid, every directional Jacobian is real-diagonalizable iff p > 0 (necessary and sufficient); '
                       'listed speeds are eigenvalues for every rho != 0'
                       if kind == 'compressible' else
                       'Valid suffices; exact criterion vt != 0 for rho != 0; listed speeds are eigenvalues for every rho != 0')})
        k += 1

    additional = []
    for model, (kind, dirs) in MULTI.items():
        for d in dirs:
            additional.append({'model': model, 'direction': d,
                               'statement': 'published Jacobian = Fréchet derivative of published flux',
                               'status': 'PROVED', 'hypotheses': ['rho != 0'],
                               'theorems': [f'{ns(model)}.{d}_hasFDerivAt']})

    props = {m: {d: properties(m, kind, d) for d in dirs} for m, (kind, dirs) in MULTI.items()}

    R = 'RLTHyperbolicity.Refutations'
    refutations = [
        {'claim_refuted': 'Valid alone gives a real eigenbasis (compressible 2D, x and y)', 'theorem': f'{R}.C2.valid_not_sufficient'},
        {'claim_refuted': 'Valid alone gives a real eigenbasis (compressible 3D, x, y and z)', 'theorem': f'{R}.C3.valid_not_sufficient'},
        {'claim_refuted': 'Valid and p >= 0 suffice (compressible 2D x)', 'theorem': f'{R}.C2.nonneg_pressure_not_sufficient'},
        {'claim_refuted': 'Valid and p >= 0 suffice (compressible 3D z)', 'theorem': f'{R}.C3.nonneg_pressure_not_sufficient'},
        {'claim_refuted': 'strict hyperbolicity (pairwise distinct listed speeds)', 'theorem': f'{R}.C2.never_strictly_hyperbolic'},
        {'claim_refuted': 'strict hyperbolicity (compressible 3D z)', 'theorem': f'{R}.C3.never_strictly_hyperbolic'},
        {'claim_refuted': 'strict hyperbolicity (isothermal 3D x)', 'theorem': f'{R}.I3.never_strictly_hyperbolic'},
        {'claim_refuted': 'repeated speeds imply defective eigenvectors', 'theorem': f'{R}.C2.diagonalizable_with_repeated_speeds'},
        {'claim_refuted': 'repeated speeds imply defective eigenvectors (compressible 3D z)', 'theorem': f'{R}.C3.diagonalizable_with_repeated_speeds'},
        {'claim_refuted': 'factorisation over the published list holds for every rho != 0', 'theorem': f'{R}.C2.factorisation_needs_nonneg_radicand'},
        {'claim_refuted': 'rho != 0 alone gives an eigenbasis (isothermal 2D)', 'theorem': f'{R}.I2.rho_ne_zero_not_sufficient'},
        {'claim_refuted': 'rho != 0 alone gives an eigenbasis (isothermal 3D)', 'theorem': f'{R}.I3.rho_ne_zero_not_sufficient'},
    ]
    for r in refutations:
        r['status'] = 'PASS'

    open_items = [
        {'id': 'OPEN-D1', 'class': 'mathematical (additional)',
         'statement': 'necessity of rho != 0 for the derivative theorems (non-differentiability of the flux at rho = 0)'},
        {'id': 'OPEN-D2', 'class': 'mathematical (additional)',
         'statement': 'hyperbolicity in an arbitrary direction n: real diagonalizability of n_x A_x + n_y A_y (+ n_z A_z); '
                      'only coordinate directions are covered'},
        {'id': 'OPEN-D3', 'class': 'by design', 'statement': 'IEEE-754 / published C behaviour of Jacobians and speeds'},
        {'id': 'OPEN-D4', 'class': 'by design', 'statement': 'physical validation (entropy condition, admissible physical regimes)'},
        {'id': 'OPEN-D5', 'class': 'process', 'statement': 'independent VPS replay of 001D'},
    ]

    missing = []
    for o in original + additional:
        missing += [t for t in o['theorems'] if t not in decls]
    for m in props.values():
        for d in m.values():
            for p in d.values():
                missing += [t for t in p['theorems'] if t not in decls]
    missing += [r['theorem'] for r in refutations if r['theorem'] not in decls]
    if missing:
        print('FAIL: registry names absent declarations:', missing)
        sys.exit(1)

    n_props = sum(len(d) for m in props.values() for d in m.values())
    totals = {'original_obligations': {s: sum(o['status'] == s for o in original) for s in ('PROVED', 'REFUTED', 'OPEN')},
              'additional_derivative_obligations': {'PROVED': len(additional)},
              'property_cells': {'PASS': n_props, 'FAIL': 0},
              'refutations': {'PASS': len(refutations)},
              'OPEN': len(open_items)}
    rep = {'stage': 'RLT-LANYON-001D', 'upstream': UPSTREAM, 'starting_research_commit': BASE,
           'evidence_classes': {'lean': 'kernel-checked; axioms audited by verify-001d.sh',
                                'symbolic_oracle': 'SymPy, separate from Lean (oracle_sympy.py)',
                                'mutation': 'Lean rejection of mutated upstream definitions (mutation_check.py)'},
           'original_obligations': original, 'additional_derivative_obligations': additional,
           'properties': props, 'refutations': refutations, 'open': open_items, 'totals': totals}
    if oracle:
        o = json.load(open(oracle))
        rep['symbolic_oracle'] = {
            m['model']: {d: {k: v for k, v in r.items() if k.startswith('D')} for d, r in m['directions'].items()}
            for m in o}
    if muts:
        mm = json.load(open(muts))
        rep['mutations'] = [{k: r[k] for k in ('name', 'model', 'definition', 'result', 'failed')} for r in mm]
        rep['totals']['mutations'] = {s: sum(r['result'] == s for r in mm) for s in ('PASS', 'FAIL')}
    json.dump(rep, open(out, 'w'), indent=1, ensure_ascii=False, sort_keys=False)
    open(out, 'a').write('\n')
    print(json.dumps(rep['totals']))


if __name__ == '__main__':
    main()
