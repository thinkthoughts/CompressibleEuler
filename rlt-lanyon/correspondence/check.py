#!/usr/bin/env python3
"""RLT-LANYON-001B correspondence checker (CLI).

Usage: python3 -I check.py [--root REPO] [--out DIR] [--models m1,m2] [--no-diff] [--no-mutations]

Writes DIR/<model>.json, DIR/mutations.json, DIR/expressions.csv, DIR/coverage.md and
DIR/summary.json (host-independent), plus DIR/host-dependent.json (informational).
Exit status 0 iff every REQUIRED check passes:
  R1 no MISMATCH and no declaration FAIL on the published files
  R2 no unsupported syntax on the published files
  R3 reference C builds reproduce the IR bit for bit on every tested input
  R4 every mutant DETECTED or a registered equivalent mutant; no SURVIVED, no PARSE_FAILURE
  R5 every negative control PRESERVED
OPEN items never fail the run; they stay visible in every report.
"""
import argparse, csv, json, math, os, sys
from fractions import Fraction
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from rltcorr import report, model as M, diffc, semantics, mutate, VERSION  # noqa: E402

MODELS = ['compressible_euler_1d', 'isothermal_euler_1d', 'compressible_euler_2d',
          'isothermal_euler_2d', 'compressible_euler_3d', 'isothermal_euler_3d']
REFERENCE_FLAG_SETS = 2   # first two: ISO C, no contraction (required); others informational
FLAG_SETS = [('-std=c11', '-O0', '-ffp-contract=off'), ('-std=c11', '-O2', '-ffp-contract=off'),
             ('-std=c11', '-O2', '-march=native'), ('-std=gnu11', '-O2'), ('-std=gnu11', '-O2', '-march=native'),
             ('-std=gnu11', '-O3', '-march=native', '-ffast-math')]

# Edge cases, defined by field name so they apply to every model.
# value: (rho, momentum components, energy, gas_gamma, vt)
CASES = {
    'negative_pressure': dict(rho=1.0, mom=2.0, energy=1.0, gas_gamma=1.4, vt=1.0),
    'zero_density':      dict(rho=0.0, mom=1.0, energy=1.0, gas_gamma=1.4, vt=1.0),
    'overflow':          dict(rho=1.0, mom=1.4e154, energy=1.7e308, gas_gamma=1.4, vt=1.0),   # p > 0 over R; mom*mom overflows
    'underflow':         dict(rho=1e300, mom=1e-200, energy=1.0, gas_gamma=1.4, vt=1.0),
    'nan_input':         dict(rho=1.0, mom=0.5, energy=float('nan'), gas_gamma=1.4, vt=1.0),
    'inf_input':         dict(rho=1.0, mom=float('inf'), energy=1e3, gas_gamma=1.4, vt=1.0),
}


def case_env(spec, case):
    v = CASES[case]
    env = {}
    for f in spec.state:
        x = v['rho'] if f == 'rho' else v['energy'] if f == 'energy' else v['mom']
        for sd in ('L', '', 'R'):
            env[('U', sd, f)] = x
    for f in spec.params:
        env[('P', '', f)] = v.get(f, 1.0)
    return env


def c_kernels(C, names):
    out = []
    for fname in names:
        fn = C.f['functions'].get(fname)
        if fn is None:
            continue
        k = C.kernel(fname)
        side = M.sides_for([(nm, C.group(ty)) for nm, ty in fn['params']], M.C_GROUP)
        inputs = {}
        for nm, ty in fn['params']:
            g = C.group(ty)
            if g:
                inputs.setdefault(ty, {})[nm] = (g, side[nm][1], [f for _, f in C.f['structs'][ty]])
        out.append((fname, fn['params'], k['outputs'], k['names'], k['returns'], {'inputs': inputs}))
    return out


def fmt(x):
    if isinstance(x, Fraction):
        if x == 0:
            return '0'
        from decimal import Decimal, Context
        dec = Context(prec=7).divide(Decimal(x.numerator), Decimal(x.denominator))
        return f'{dec:.6E}' if abs(x) > 10**6 or abs(x) < Fraction(1, 10**6) else f'{dec.normalize():f}'
    if isinstance(x, bool):
        return str(x).lower()
    if isinstance(x, float):
        return 'NaN' if math.isnan(x) else repr(x)
    return str(x)


def semantic_cases(spec, L, C, model):
    """x-direction flux and wave speeds at each edge case under the three semantics."""
    rows = []
    lk_f, ck_f = L.kernel(model, 'xFluxExprs'), C.kernel(f'{model}_x_flux')
    lk_w, ck_w = L.kernel(model, 'xWaveSpeedExprs'), C.kernel(f'{model}_x_wavespeed')
    rk_f, rk_w = spec.components('physics', 'fluxes', 0), spec.components('physics', 'wavespeeds', 0)
    valid = C.kernel(f'{model}_state_valid')['returns']
    for case in CASES:
        env = case_env(spec, case)
        exact = None
        if all(math.isfinite(x) for x in env.values()):
            exact = {k: (Fraction(7, 5) if k[2] == 'gas_gamma' and x == 1.4 else Fraction(x)) for k, x in env.items()}
        for item, rk, lk, ck in (('flux[x]', rk_f, lk_f, ck_f), ('wavespeed[x]', rk_w, lk_w, ck_w)):
            for idx in sorted(rk):
                row = {'case': case, 'item': item, 'component': list(idx)}
                row['lean_real'] = fmt(semantics.lean_real(lk['outputs'][idx], exact, set())) if exact else 'not representable (ℝ has no NaN/∞)'
                row['c_ieee'] = fmt(semantics.c_ieee(ck['outputs'][idx], env))
                try:
                    row['racket_flonum'] = fmt(semantics.racket_flo(rk[idx][0], env, set()))
                except semantics.Complex:
                    row['racket_flonum'] = 'complex (sqrt of a negative flonum)'
                rows.append(row)
        rows.append({'case': case, 'item': 'state_valid', 'component': [], 'lean_real': 'no Lean counterpart',
                     'c_ieee': fmt(semantics.c_ieee(valid, env)),
                     'racket_flonum': fmt(semantics.racket_flo(spec.assumptions('state-assumptions'), env, set()))})
    return rows


KIND_ORDER = ['declarations', 'flux', 'wavespeed', 'eigenvalues', 'diffusive_flux', 'waves', 'speeds',
              'left_reconstruction', 'right_reconstruction', 'left_fluctuation', 'right_fluctuation',
              'state-assumptions', 'parameters-assumptions', 'pressure', 'flux_jacobian', 'characteristic_speeds',
              'lean-only', 'c-only']


def group_key(c):
    if c['pair'] in ('lean-only', 'c-only'):
        return c['pair']
    return c['item'].split('[')[0]


def coverage(out_dir, models):
    cov, lines = {}, []
    for m in models:
        r = json.load(open(os.path.join(out_dir, f'{m}.json')))
        row = {}
        for c in r['comparisons']:
            k = group_key(c)
            cell = row.setdefault(k, {})
            tag = {'racket->lean': 'R-L', 'racket->c': 'R-C', 'lean->c': 'L-C', 'lean-internal': 'K',
                   'lean-only': 'L', 'c-only': 'C'}[c['pair']]
            cell.setdefault(tag, {}).setdefault(c['class'], 0)
            cell[tag][c['class']] += 1
        row['declarations'] = {'all': {}}
        for d in r['declarations']:
            k = 'EXACT' if d['status'] == 'PASS' else 'MISMATCH'
            row['declarations']['all'][k] = row['declarations']['all'].get(k, 0) + 1
        row['pressure'] = {'all': {}}
        for p in r['pressure']:
            k = 'EXACT' if p['status'] == 'PASS' else 'OPEN'
            row['pressure']['all'][k] = row['pressure']['all'].get(k, 0) + 1
        cov[m] = {'rows': row, 'model_status': r['model_status']}
    abbrev = {'EXACT': 'E', 'NORMALIZED': 'N', 'PROVED': 'P', 'MISMATCH': 'M', 'OPEN': 'O'}
    lines.append('Cells: pair tag, then counts by class (E EXACT, N NORMALIZED, P PROVED, M MISMATCH, O OPEN).')
    lines.append('Pairs: R-L Racket->Lean, R-C Racket->C, L-C Lean->C, K Lean-internal relation, L Lean-only, C C-only.\n')
    lines.append('| Item | ' + ' | '.join(models) + ' |')
    lines.append('|---|' + '---|' * len(models))
    for k in KIND_ORDER:
        cells = []
        for m in models:
            v = cov[m]['rows'].get(k)
            if not v or all(not x for x in v.values()):
                cells.append('n/a'); continue
            parts = []
            for tag, cls in v.items():
                if not cls:
                    continue
                parts.append((tag + ' ' if tag != 'all' else '') + ' '.join(f'{abbrev[c]}{n}' for c, n in sorted(cls.items())))
            cells.append('<br>'.join(parts))
        lines.append(f'| {k} | ' + ' | '.join(cells) + ' |')
    lines.append('| **model status** | ' + ' | '.join(cov[m]['model_status'] for m in models) + ' |')
    open(os.path.join(out_dir, 'coverage.md'), 'w').write('\n'.join(lines) + '\n')
    return {m: cov[m]['model_status'] for m in models}


def write_csv(out_dir, models):
    with open(os.path.join(out_dir, 'expressions.csv'), 'w', newline='') as fh:
        w = csv.writer(fh, lineterminator='\n')
        w.writerow(['model', 'item', 'component', 'pair', 'class', 'reason', 'rules', 'lean_field', 'c_field', 'kernel_theorem', 'proof'])
        for m in models:
            r = json.load(open(os.path.join(out_dir, f'{m}.json')))
            for c in r['comparisons']:
                w.writerow([m, c['item'], '.'.join(map(str, c['component'])), c['pair'], c['class'], c.get('reason', ''),
                            ' '.join(c.get('rules', [])), c.get('lean_field') or '', c.get('c_field') or '',
                            c.get('kernel_theorem') or '', ' '.join(c.get('theorems', []))])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default=os.path.abspath(os.path.join(HERE, '..', '..')))
    ap.add_argument('--models', default=','.join(MODELS))
    ap.add_argument('--out', default=os.path.join(HERE, 'out'))
    ap.add_argument('--no-diff', action='store_true')
    ap.add_argument('--no-mutations', action='store_true')
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    models = a.models.split(',')
    rlt_dir = os.path.join(a.root, 'rlt-lanyon')
    summary = {'checker_version': VERSION, 'rules': report.RULES, 'excluded_normalizations': report.EXCLUDED,
               'classes': ['EXACT', 'NORMALIZED', 'PROVED', 'MISMATCH', 'OPEN'], 'models': {}, 'required': {}}
    host = {}
    req = {'R1_no_mismatch': True, 'R2_no_unsupported_syntax': True, 'R3_reference_c_bit_identical': True,
           'R4_mutants_detected': True, 'R5_controls_preserved': True}
    for m in models:
        r, l, c = f'{a.root}/specifications/{m}.rkt', f'{a.root}/proofs/{m}.lean', f'{a.root}/implementations/{m}.c'
        rep = report.build(m, r, l, c, rlt_dir=rlt_dir, corr_lean=os.path.join(HERE, 'lean', f'Corr_{m}.lean'))
        for k in ('racket', 'lean', 'c'):
            rep['sources'][k]['path'] = os.path.relpath(rep['sources'][k]['path'], a.root)
        spec = M.Spec(open(r).read()); L = M.LeanModel(open(l).read(), spec.model); C = M.CModel(open(c).read(), spec.model)
        if not a.no_diff and not rep['errors']:
            fnames = []
            for kind, section, rkey, lt, ct in M.KINDS:
                sch = spec.limiter_name if section == 'limiter' else spec.scheme_name
                for di in range(len(spec.coords)):
                    fnames.append(ct.format(m=spec.model, s=sch, d='xyz'[di]))
            fnames = sorted(set(fnames)) + [f'{spec.model}_state_valid', f'{spec.model}_parameters_valid']
            ks = c_kernels(C, fnames)
            specials = [case_env(spec, cs) for cs in CASES]
            runs = [diffc.run(c, spec.model, ks, flags=fs, specials=specials) for fs in FLAG_SETS]
            rep['c_differential'] = runs[:REFERENCE_FLAG_SETS]
            rep['c_differential_edge_cases'] = list(CASES)
            host[m] = runs[REFERENCE_FLAG_SETS:]
            if any(d['mismatches'] for d in rep['c_differential']):
                req['R3_reference_c_bit_identical'] = False
        rep['semantic_cases'] = semantic_cases(spec, L, C, spec.model)
        if rep['summary']['fail']:
            req['R1_no_mismatch'] = False
        if rep['errors']:
            req['R2_no_unsupported_syntax'] = False
        json.dump(rep, open(os.path.join(a.out, f'{m}.json'), 'w'), indent=1, sort_keys=True, default=str)
        summary['models'][m] = {'model_status': rep['model_status'], 'by_class': rep['summary']['by_class'],
                                'by_pair': {k: v for k, v in rep['summary'].items() if ':' in k},
                                'sources': {k: v['sha256'] for k, v in rep['sources'].items()},
                                'c_differential_reference': [(d['flags'], d['values_compared'], d['mismatches'])
                                                             for d in rep.get('c_differential', [])]}
        print(f"{m}: {rep['model_status']} " + ' '.join(f'{k}={v}' for k, v in sorted(rep['summary']['by_class'].items())))
    if not a.no_mutations:
        muts = mutate.run(a.root, models)
        json.dump({'seed': mutate.SEED, 'k_per_category': mutate.K_PER_CATEGORY,
                   'equivalent_mutant_registry': {' | '.join(map(str, k)): v for k, v in mutate.EQUIVALENT_MUTANTS.items()},
                   'mutants': muts}, open(os.path.join(a.out, 'mutations.json'), 'w'), indent=1, sort_keys=True)
        tally = {}
        for x in muts:
            tally[f"{x['expect']}:{x['outcome']}"] = tally.get(f"{x['expect']}:{x['outcome']}", 0) + 1
        summary['mutations'] = tally
        req['R4_mutants_detected'] = all(x['ok'] for x in muts if x['expect'] == 'DETECTED')
        req['R5_controls_preserved'] = all(x['ok'] for x in muts if x['expect'] == 'PRESERVED')
        print('mutations:', ' '.join(f'{k}={v}' for k, v in sorted(tally.items())))
    summary['coverage'] = coverage(a.out, models)
    write_csv(a.out, models)
    totals = {}
    for m in models:
        for k, v in summary['models'][m]['by_class'].items():
            totals[k] = totals.get(k, 0) + v
    summary['totals_by_class'] = totals
    summary['required'] = req
    if host:
        import platform, subprocess
        cpu = open('/proc/cpuinfo').read() if os.path.exists('/proc/cpuinfo') else ''
        json.dump({'note': 'Informational: numeric behaviour of the unmodified published C under non-reference builds. '
                           'Depends on the CPU (FMA) and compiler; never counted.',
                   'gcc': subprocess.run(['gcc', '--version'], capture_output=True, text=True).stdout.split('\n')[0],
                   'machine': platform.machine(), 'cpu_has_fma': ' fma ' in cpu,
                   'runs': {m: [{k: d[k] for k in ('flags', 'values_compared', 'mismatches', 'mismatch_examples')} for d in v]
                            for m, v in host.items()}},
                  open(os.path.join(a.out, 'host-dependent.json'), 'w'), indent=1, sort_keys=True)
    json.dump(summary, open(os.path.join(a.out, 'summary.json'), 'w'), indent=1, sort_keys=True, default=str)
    print('totals:', ' '.join(f'{k}={v}' for k, v in sorted(totals.items())))
    print('required:', ' '.join(f"{k}={'PASS' if v else 'FAIL'}" for k, v in req.items()))
    ok = all(req.values())
    print('RESULT:', 'PASS' if ok else 'FAIL')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
