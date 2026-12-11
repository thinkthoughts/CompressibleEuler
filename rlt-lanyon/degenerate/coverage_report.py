"""RLT-LANYON-001F coverage report (machine-readable PASS / FAIL / OPEN).

Every PASS item names Lean declarations; the script fails if one is absent. Lean, SymPy-oracle and
mutation evidence are kept separate.

Usage: python3 -I coverage_report.py --out report/coverage-001f.json
       --oracle report/oracle-degenerate.json --mutations report/mutations-001f.json
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'RLTDegenerate')
UPSTREAM = 'a736aa5f8b17efd225c4692404e2442361d06729'
BASE = 'e9c3502f75ec2a4370879e12946e3bf297283f82'


def declarations():
    names = set()
    for f in sorted(os.listdir(SRC)):
        stack = []
        for ln in open(os.path.join(SRC, f)):
            m = re.match(r'(namespace|section)\b ?(\S*)', ln)
            if m:
                stack.append(m.group(2) if m.group(1) == 'namespace' else '')
            elif re.match(r'end\b', ln):
                stack.pop()
            m = re.match(r'(?:theorem|noncomputable def|def|noncomputable abbrev) (\S+)', ln)
            if m:
                names.add('.'.join([x for x in stack if x] + [m.group(1)]))
    return names


def main():
    a = sys.argv
    decls = declarations()
    rows = []
    for model, m, comp in (('isothermal_euler_2d', 3, False), ('isothermal_euler_3d', 4, False),
                           ('compressible_euler_2d', 4, True), ('compressible_euler_3d', 5, True)):
        N = f'RLTDegenerate.{model}'
        var = [''] if model.endswith('2d') else ['0', '1', '2']
        cases = [('A', 'rho != 0, n != 0, X = 0, gamma != 1', m - 2, 2, 3, f'(3{", 1" * (m - 3)})'),
                 ('B', 'rho != 0, n != 0, gamma = 1 (X = 0)', m - 1, 1, 2, f'(2{", 1" * (m - 2)})')] if comp else \
                [('V', 'rho != 0, n != 0, vt = 0', m - 1, 1, 2, f'(2{", 1" * (m - 2)})')]
        for c, hyp, gm, rk, idx, jt in cases:
            thms = [f'{N}.similar{c}', f'{N}.finrank_ker{c}', f'{N}.rank{c}', f'{N}.index{c}', f'{N}.algebraic']
            thms += [f'{N}.ker{c}{v}' for v in var] + [f'{N}.jordan{c}{v}' for v in var] + [f'{N}.jbOf{c}{v}_det' for v in var]
            if c == 'A':
                thms += [f'{N}.sq_finrank_ker{c}', f'{N}.valid_zero_pressure']
            rows.append({'model': model, 'case': c, 'hypotheses': hyp, 'm': m, 'algebraic_multiplicity': m,
                         'geometric_multiplicity': gm, 'rank': rk, 'nilpotency_index': idx, 'jordan_type': jt,
                         'theorems': thms, 'status': 'PROVED'})
    for r in rows:
        if r['model'].startswith('compressible') and r['case'] == 'A':
            r['theorems'].append(f"RLTDegenerate.{r['model']}.conjecture_needs_gamma_ne_one")
    zd = [{'item': 'OPEN-E1', 'statement': 'for every n != 0 and every parameter, the totalised directional flux is discontinuous '
                                            '(hence not differentiable) at every rho = 0 state', 'status': 'PROVED',
           'theorems': [f'RLTDegenerate.{mm}.{t}' for mm in ('isothermal_euler_2d', 'isothermal_euler_3d', 'compressible_euler_2d',
                                                             'compressible_euler_3d')
                        for t in ('dir_not_continuousAt_rho_zero', 'dir_not_differentiableAt_rho_zero', 'dirFlux_mom')] +
           ['RLTDegenerate.compressible_not_continuous', 'RLTDegenerate.isothermal_not_continuous']},
          {'item': 'OPEN-E2', 'statement': 'for every gamma (no exceptional value), the 001A 1D flux map is discontinuous '
                                            '(hence not differentiable) at every rho = 0 state', 'status': 'PROVED',
           'theorems': ['RLTDegenerate.compressible_euler_1d.fluxMap_not_continuousAt_rho_zero',
                        'RLTDegenerate.compressible_euler_1d.fluxMap_not_differentiableAt_rho_zero']}]
    corrections = [{'claim': 'compressible: geometric multiplicity m-2 at X = 0, n != 0 (001E oracle, task table)',
                    'finding': 'true exactly when gamma != 1; at gamma = 1 (where X = 0 for every state) it is m-1',
                    'theorem': 'RLTDegenerate.compressible_euler_2d.conjecture_needs_gamma_ne_one',
                    'also': 'RLTDegenerate.compressible_euler_3d.conjecture_needs_gamma_ne_one'},
                   {'claim': 'compressible 1D zero density may need gamma != 0 or gamma != 1',
                    'finding': 'no exceptional parameter: discontinuity at every rho = 0 state for every gamma'}]
    open_items = [
        {'id': 'OPEN-F1', 'class': 'mathematical', 'statement': 'degenerate Jordan structure of the 1D models '
                                                                 '(compressible at X = 0, isothermal at vt = 0); outside the multidimensional scope'},
        {'id': 'OPEN-F3', 'class': 'by design', 'statement': 'IEEE-754 / published C behaviour'},
        {'id': 'OPEN-F4', 'class': 'by design', 'statement': 'physical validation'},
        {'id': 'OPEN-F5', 'class': 'process', 'statement': 'independent VPS replay of 001F'},
    ]
    missing = [t for r in rows for t in r['theorems'] if t not in decls] + [t for z in zd for t in z['theorems'] if t not in decls]
    missing += [c[k] for c in corrections for k in ('theorem', 'also') if k in c and c[k] not in decls]
    if missing:
        print('FAIL: registry names absent declarations:', missing)
        sys.exit(1)
    o = json.load(open(a[a.index('--oracle') + 1]))
    mm = json.load(open(a[a.index('--mutations') + 1]))
    rep = {'stage': 'RLT-LANYON-001F', 'upstream': UPSTREAM, 'starting_research_commit': BASE,
           'evidence_classes': {'lean': 'kernel-checked; axioms audited by verify-001f.sh',
                                'symbolic_oracle': 'SymPy (oracle_degenerate.py), separate from Lean',
                                'mutation': 'Lean rejection of mutated 001F text (mutation_check.py)'},
           'degenerate_eigenstructure': rows, 'zero_density': zd, 'corrections': corrections,
           'symbolic_oracle': {'F1_ranks_of_powers': {k: {c: v['ranks_of_powers'] for c, v in d.items()} for k, d in o['F1'].items()},
                               'F2_samples': {'agree': sum(x['agree'] for x in o['F2']), 'total': len(o['F2'])},
                               'F3_zero_density': {'agree': sum(x['agree'] for x in o['F3']), 'total': len(o['F3'])}},
           'mutations': [{k: r[k] for k in ('name', 'module', 'result', 'failed')} for r in mm],
           'open': open_items}
    rep['totals'] = {'eigenstructure_cases': {'PROVED': len(rows)}, 'zero_density_items': {'PROVED': len(zd)},
                     'corrections': len(corrections),
                     'oracle': {'F2': f"{rep['symbolic_oracle']['F2_samples']['agree']}/{len(o['F2'])}",
                                'F3': f"{rep['symbolic_oracle']['F3_zero_density']['agree']}/{len(o['F3'])}"},
                     'mutations': {s: sum(r['result'] == s for r in mm) for s in ('PASS', 'FAIL')}, 'FAIL': 0,
                     'OPEN': len(open_items)}
    out = a[a.index('--out') + 1]
    json.dump(rep, open(out, 'w'), indent=1, ensure_ascii=False)
    open(out, 'a').write('\n')
    print(json.dumps(rep['totals']))


if __name__ == '__main__':
    main()
