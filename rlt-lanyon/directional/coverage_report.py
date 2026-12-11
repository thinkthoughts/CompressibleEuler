"""RLT-LANYON-001E coverage report (machine-readable PASS / FAIL / OPEN).

Every PASS cell names Lean declarations; the script fails if a named declaration is absent, so the
registry cannot drift from the proofs. Lean, SymPy-oracle and mutation evidence are kept separate.

Usage: python3 -I coverage_report.py --out report/coverage-001e.json
       --oracle report/oracle-directional.json --mutations report/mutations-001e.json
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'RLTDirectional')
UPSTREAM = 'a736aa5f8b17efd225c4692404e2442361d06729'
BASE = '0f96e711046b35201c3caf8632a5aa2fd4e15d07'
MODELS = {'isothermal_euler_2d': ('isothermal', 2), 'isothermal_euler_3d': ('isothermal', 3),
          'compressible_euler_2d': ('compressible', 2), 'compressible_euler_3d': ('compressible', 3)}
D = ['x', 'y', 'z']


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
            elif re.match(r'end\b', ln):
                stack.pop()
            m = re.match(r'(?:theorem|noncomputable def|def) (\S+)', ln)
            if m:
                names.add('.'.join([x for x in stack if x] + [m.group(1)]))
    return names


def cells(model, kind, dim):
    N = f'RLTDirectional.{model}'
    var = [''] if dim == 2 else ['0', '1', '2']
    m = dim + (2 if kind == 'compressible' else 1)
    crit = ('RealDiagonalizable A(n) <-> radicand > 0 (n != 0, rho != 0); under Valid <-> p > 0'
            if kind == 'compressible' else 'RealDiagonalizable A(n) <-> vt != 0 (n != 0, rho != 0); Valid suffices')
    c = {
        'E1_directional_derivative': {'hyp': 'rho != 0; every n', 'theorems': [f'{N}.dir_hasFDerivAt', f'{N}.dir_fderiv'],
                                      'note': 'composed from the 001D coordinate derivative theorems'},
        'E2_characteristic_polynomial': {'hyp': 'rho != 0; every n',
                                         'statement': f'det(A(n) - mu I) = (-1)^{m} (mu - q)^{m - 2} ((mu - q)^2 - (n.n) X)',
                                         'theorems': [f'{N}.dir_det']},
        'E3_roots': {'hyp': 'rho != 0; every n', 'theorems': [f'{N}.dir_roots']},
        'E4_multiplicities': {'hyp': 'rho != 0',
                              'statement': 'split over q -+ sqrt((n.n)X) with q of multiplicity m-2 iff X >= 0 (n != 0); '
                                           'single root q of multiplicity m iff (n.n)X = 0; acoustic separation iff X > 0',
                              'theorems': [f'{N}.dir_det_split_iff', f'{N}.dir_det_degenerate', f'{N}.dir_acoustic_separated_iff']},
        'E5_eigenbasis': {'hyp': 'rho != 0, n != 0, ' + ('radicand > 0' if kind == 'compressible' else 'vt != 0'),
                          'theorems': [f'{N}.dir_diagonalization', f'{N}.dir_advective_eigenvectors'] +
                          [f'{N}.dir_eigen_core{v}' for v in var] + [f'{N}.eigvecOf{v}_det' for v in var] +
                          [f'{N}.shear{v}_orthogonal' for v in var] +
                          [f'{N}.dir_col{v}_{j}' for v in var for j in range(m)]},
        'E6_criterion': {'hyp': 'rho != 0, n != 0', 'statement': crit,
                         'theorems': [f'{N}.dir_diagonalizable_iff', f'{N}.dir_ne_smul_one'] + (
                             [f'{N}.dir_diagonalizable_iff_pressure_pos', f'{N}.all_directions_iff']
                             if kind == 'compressible' else [f'{N}.dir_diagonalizable_of_valid'])},
        'E7_zero_direction': {'hyp': 'none (every state, including rho = 0)',
                              'statement': 'A(0) = 0, F(0, .) = 0, RealDiagonalizable A(0)', 'theorems': [f'{N}.dir_zero']},
        'E8_coordinate_axes_vs_001D': {'hyp': 'none',
                                       'theorems': [f'{N}.dirJac_single_{d}' for d in D[:dim]] +
                                       [f'{N}.dirFluxMap_single_{d}' for d in D[:dim]] +
                                       [f'{N}.proj_single_{d}' for d in D[:dim]] +
                                       ([f'{N}.dirEigvec_single_{d}' for d in D[:dim]] if dim == 2 else
                                        [f'{N}.dirEigvec{k}_single_{D[k]}' for k in range(3)]) +
                                       ([f'{N}.dir_criterion_recovers_001D'] if kind == 'compressible' else [])},
        'E9_boundary_witnesses': {'hyp': 'explicit states',
                                  'theorems': ([f'{N}.witness_pos_pressure', f'{N}.witness_neg_pressure',
                                                f'{N}.witness_zero_pressure'] if kind == 'compressible'
                                               else [f'{N}.witness_vt_zero'])},
        'E10_rho_zero_not_differentiable': {'hyp': 'rho = 0 (every such state, every parameter)',
                                            'statement': 'the totalised Lean coordinate flux (and the directional flux on each axis) '
                                                         'is differentiable at no state with rho = 0',
                                            'theorems': [f'{N}.{d}_not_differentiableAt_rho_zero' for d in D[:dim]] +
                                            [f'{N}.dir_single_{d}_not_differentiableAt_rho_zero' for d in D[:dim]]},
    }
    for v in c.values():
        v['status'] = 'PASS'
    return c


def main():
    a = sys.argv
    out = a[a.index('--out') + 1]
    decls = declarations()
    props = {mdl: cells(mdl, *km) for mdl, km in MODELS.items()}
    R = 'RLTDirectional.Refutations'
    questions = [
        {'id': 'Q1', 'question': 'A(n) is the Fréchet derivative of F(n,.)', 'status': 'PROVED',
         'scope': 'all four models, every n, rho != 0'},
        {'id': 'Q2', 'question': 'det(A(n) - mu I) = (-1)^m (mu-q)^(m-2) ((mu-q)^2 - rX) (conjectured target)',
         'status': 'PROVED', 'scope': 'all four models, every n, rho != 0; proved from the published matrices'},
        {'id': 'Q3', 'question': 'compressible: Valid, n != 0 -> (RealDiagonalizable A(n) <-> p > 0)', 'status': 'PROVED',
         'scope': 'compressible 2D and 3D'},
        {'id': 'Q4', 'question': 'isothermal: rho != 0, n != 0 -> (RealDiagonalizable A(n) <-> vt != 0); Valid suffices',
         'status': 'PROVED', 'scope': 'isothermal 2D and 3D'},
        {'id': 'Q5', 'question': 'A(0) = 0 and is real-diagonalizable regardless of pressure or vt', 'status': 'PROVED',
         'scope': 'all four models, every state'},
        {'id': 'Q6', 'question': 'explicit eigenbasis for n != 0 without dividing by |n|; geometric multiplicity m-2 of q',
         'status': 'PROVED', 'scope': '2D: one basis; 3D: three bases, one for each nonzero component of n'},
        {'id': 'Q7', 'question': '001D OPEN-D1: rho != 0 necessary for the derivative theorems', 'status': 'PROVED',
         'scope': 'totalised Lean coordinate fluxes of isothermal 1D and all 10 multidimensional directions: '
                  'differentiable at no rho = 0 state; directional flux along each axis likewise'},
    ]
    refutations = [
        {'claim_refuted': 'compressible criterion without n != 0', 'theorem': f'{R}.C2.criterion_needs_nonzero_direction'},
        {'claim_refuted': 'compressible 3D criterion without n != 0', 'theorem': f'{R}.C3.criterion_needs_nonzero_direction'},
        {'claim_refuted': 'isothermal 2D criterion without n != 0', 'theorem': f'{R}.I2.criterion_needs_nonzero_direction'},
        {'claim_refuted': 'isothermal 3D criterion without n != 0', 'theorem': f'{R}.I3.criterion_needs_nonzero_direction'},
        {'claim_refuted': 'isothermal 2D: rho != 0 and n != 0 suffice (non-unit n = (3,-4))', 'theorem': f'{R}.I2.rho_ne_zero_not_sufficient'},
        {'claim_refuted': 'isothermal 3D: rho != 0 and n != 0 suffice (n = (0,0,-3))', 'theorem': f'{R}.I3.rho_ne_zero_not_sufficient'},
    ]
    for r in refutations:
        r['status'] = 'PASS'
    extra = [f'RLTDirectional.isothermal_euler_1d.x_not_differentiableAt_rho_zero']
    open_items = [
        {'id': 'OPEN-E1', 'class': 'mathematical',
         'statement': 'rho = 0 for the directional flux at a general non-axis n != 0 (only coordinate axes are proved)'},
        {'id': 'OPEN-E2', 'class': 'mathematical',
         'statement': 'rho = 0 for the compressible 1D flux of 001A (outside the 001D derivative theorems)'},
        {'id': 'OPEN-E3', 'class': 'mathematical (oracle-only finding)',
         'statement': 'geometric multiplicity of q at X = 0, n != 0: m-2 (compressible) and m-1 (isothermal) in the oracle samples; '
                      'not proved in Lean (Lean proves non-diagonalizability there)'},
        {'id': 'OPEN-E4', 'class': 'by design', 'statement': 'IEEE-754 / published C behaviour of directional quantities'},
        {'id': 'OPEN-E5', 'class': 'by design', 'statement': 'physical validation'},
        {'id': 'OPEN-E6', 'class': 'process', 'statement': 'independent VPS replay of 001E'},
    ]
    missing = [t for c in props.values() for v in c.values() for t in v['theorems'] if t not in decls]
    missing += [r['theorem'] for r in refutations if r['theorem'] not in decls] + [t for t in extra if t not in decls]
    if missing:
        print('FAIL: registry names absent declarations:', missing)
        sys.exit(1)
    rep = {'stage': 'RLT-LANYON-001E', 'upstream': UPSTREAM, 'starting_research_commit': BASE,
           'evidence_classes': {'lean': 'kernel-checked; axioms audited by verify-001e.sh',
                                'symbolic_oracle': 'SymPy (oracle_directional.py), separate from Lean',
                                'mutation': 'Lean rejection of mutated 001E definitions (mutation_check.py)'},
           'questions': questions, 'properties': props, 'refutations': refutations,
           'rho_zero_isothermal_1d': extra, 'open': open_items}
    o = json.load(open(a[a.index('--oracle') + 1]))
    rep['symbolic_oracle'] = {m['model']: {'E1': m['E1_dirJacobian_is_derivative'], 'E2': m['E2_charpoly_formula'],
                                           'E3_samples': len(m['samples']), 'E3_agree': m['E3_samples_agree']} for m in o}
    mm = json.load(open(a[a.index('--mutations') + 1]))
    rep['mutations'] = [{k: r[k] for k in ('name', 'module', 'result', 'failed')} for r in mm]
    rep['totals'] = {'questions': {s: sum(q['status'] == s for q in questions) for s in ('PROVED', 'REFUTED', 'OPEN')},
                     'property_cells': {'PASS': sum(len(c) for c in props.values()), 'FAIL': 0},
                     'refutations': {'PASS': len(refutations)},
                     'oracle_samples': {'agree': sum(len(m['samples']) for m in o if m['E3_samples_agree'])},
                     'mutations': {s: sum(r['result'] == s for r in mm) for s in ('PASS', 'FAIL')},
                     'OPEN': len(open_items)}
    json.dump(rep, open(out, 'w'), indent=1, ensure_ascii=False)
    open(out, 'a').write('\n')
    print(json.dumps(rep['totals']))


if __name__ == '__main__':
    main()
