#!/usr/bin/env python3
"""RLT-LANYON-001B correspondence checker (CLI).

Usage: python3 -I check.py [--root REPO] [--models m1,m2] [--out DIR] [--no-diff]
Writes DIR/<model>.json and DIR/summary.json; exit status 0 iff no FAIL anywhere.
"""
import argparse, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rltcorr import report, model as M, diffc, semantics, VERSION  # noqa: E402

MODELS = ['compressible_euler_1d', 'isothermal_euler_1d', 'compressible_euler_2d',
          'isothermal_euler_2d', 'compressible_euler_3d', 'isothermal_euler_3d']
# The first two flag sets are the reference (ISO C, no contraction): mismatches there count as FAIL.
# The remaining sets characterise build-dependent numeric behaviour and are reported, never counted.
REFERENCE_FLAG_SETS = 2
FLAG_SETS = [('-std=c11', '-O0', '-ffp-contract=off'), ('-std=c11', '-O2', '-ffp-contract=off'),
             ('-std=c11', '-O2', '-march=native'), ('-std=gnu11', '-O2'), ('-std=gnu11', '-O2', '-march=native'),
             ('-std=gnu11', '-O3', '-march=native', '-ffast-math')]

# 001A negative-pressure witness: rho=1, m=2, E=1, gamma=7/5 (C uses the double nearest 1.4)
WITNESS = {('U', '', 'rho'): 1.0, ('U', '', 'mom'): 2.0, ('U', '', 'energy'): 1.0, ('P', '', 'gas_gamma'): 1.4,
           ('U', 'L', 'rho'): 1.0, ('U', 'L', 'mom'): 2.0, ('U', 'L', 'energy'): 1.0,
           ('U', 'R', 'rho'): 1.0, ('U', 'R', 'mom'): 2.0, ('U', 'R', 'energy'): 1.0}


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


def witness_eval(rep, spec, L, C, model):
    """Evaluate the wave-speed / validity kernels at the 001A witness under each semantics."""
    if 'compressible' not in model:
        return None
    from fractions import Fraction
    env_exact = {k: (Fraction(7, 5) if k[2] == 'gas_gamma' else Fraction(int(v))) for k, v in WITNESS.items()}
    res = {'state': 'rho=1, mom=2, energy=1 (all sides); gas_gamma=7/5 (Lean, exact) / 1.4 (C, Racket: nearest binary64)'}
    rk = spec.components('physics', 'wavespeeds', 0)
    lk = L.kernel(model, 'xWaveSpeedExprs')
    ck = C.kernel(f'{model}_x_wavespeed')
    n = len(rk)
    res['wavespeed_x'] = []
    for i in range(n):
        idx = (i,)
        row = {'component': i}
        fl = set()
        row['lean_real(lean IR)'] = str(semantics.lean_real(lk['outputs'][idx], env_exact, fl))
        row['c_ieee(c IR)'] = repr(semantics.c_ieee(ck['outputs'][idx], WITNESS))
        fl = set()
        try:
            row['racket_flonum(racket IR)'] = repr(semantics.racket_flo(rk[idx][0], WITNESS, fl))
        except semantics.Complex:
            row['racket_flonum(racket IR)'] = 'complex (sqrt of negative flonum)'
        res['wavespeed_x'].append(row)
    sv = C.kernel(f'{model}_state_valid')['returns']
    res['c_state_valid'] = semantics.c_ieee(sv, WITNESS)
    res['racket_state_assumptions'] = semantics.racket_flo(spec.assumptions('state-assumptions'), WITNESS, set())
    p_ir = None
    for name, val in spec.trace:
        if name == 'p':
            from rltcorr import racket as RK
            p_ir = spec.resolve(RK.to_ir(val, set())); break
    res['pressure_lean_real'] = str(semantics.lean_real(p_ir, env_exact, set())) if p_ir else None
    res['lean_hypothesis_available'] = False
    return res


KIND_ORDER = ['declarations', 'flux', 'wavespeed', 'diffusive_flux', 'waves', 'speeds', 'left_reconstruction',
              'right_reconstruction', 'left_fluctuation', 'right_fluctuation', 'state-assumptions', 'parameters-assumptions', 'pressure']
PAIRS = ['racket->lean', 'racket->c', 'lean->c']


def coverage(out_dir, models):
    """Per model x item: 'pass/total' for each representation pair (or n/a)."""
    cov = {}
    for m in models:
        r = json.load(open(os.path.join(out_dir, f'{m}.json')))
        row = {}
        for c in r['comparisons']:
            k = c['item'].split('[')[0]
            cell = row.setdefault(k, {p: [0, 0, 0] for p in PAIRS})[c['pair']]
            cell[0] += c['status'] == 'PASS'; cell[1] += c['status'] == 'OPEN'; cell[2] += c['status'] == 'FAIL'
        row['declarations'] = {'all': [sum(d['status'] == 'PASS' for d in r['declarations']), 0,
                                       sum(d['status'] == 'FAIL' for d in r['declarations'])]}
        row['pressure'] = {'all': [sum(p['status'] == 'PASS' for p in r['pressure']),
                                   sum(p['status'] == 'OPEN' for p in r['pressure']), 0]}
        cov[m] = row
    lines = ['| Item | ' + ' | '.join(models) + ' |', '|---|' + '---|' * len(models)]
    for k in KIND_ORDER:
        cells = []
        for m in models:
            v = cov[m].get(k)
            if not v:
                cells.append('n/a'); continue
            parts = []
            for p, (ps, op, fl) in v.items():
                if ps + op + fl == 0:
                    continue
                tag = {'racket->lean': 'R-L', 'racket->c': 'R-C', 'lean->c': 'L-C', 'all': ''}[p]
                s = f'{ps}' + (f'+{op} OPEN' if op else '') + (f' {fl} FAIL' if fl else '')
                parts.append(f'{tag} {s}'.strip())
            cells.append('<br>'.join(parts) if parts else 'n/a')
        lines.append(f'| {k} | ' + ' | '.join(cells) + ' |')
    open(os.path.join(out_dir, 'coverage.md'), 'w').write('\n'.join(lines) + '\n')
    return cov


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default=os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')))
    ap.add_argument('--models', default=','.join(MODELS))
    ap.add_argument('--out', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'))
    ap.add_argument('--no-diff', action='store_true')
    ap.add_argument('--files', nargs=3, metavar=('RKT', 'LEAN', 'C'), help='check one explicit file triple (mutation tests)')
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    summary = {'checker_version': VERSION, 'rules': report.RULES, 'excluded_normalizations': report.EXCLUDED, 'models': {}}
    triples = []
    if a.files:
        triples.append((os.path.basename(a.files[2])[:-2], *a.files))
    else:
        for m in a.models.split(','):
            triples.append((m, f'{a.root}/specifications/{m}.rkt', f'{a.root}/proofs/{m}.lean', f'{a.root}/implementations/{m}.c'))
    total_fail = 0
    host = {}
    for m, r, l, c in triples:
        rep = report.build(m, r, l, c)
        for k in ('racket', 'lean', 'c'):
            rep['sources'][k]['path'] = os.path.relpath(rep['sources'][k]['path'], a.root) if not a.files else rep['sources'][k]['path']
        spec = M.Spec(open(r).read()); L = M.LeanModel(open(l).read(), spec.model); C = M.CModel(open(c).read(), spec.model)
        if not a.no_diff and not rep['errors']:
            names = sorted({x['item'] for x in rep['comparisons']})
            fnames = []
            for kind, section, rkey, lt, ct in M.KINDS:
                sch = spec.limiter_name if section == 'limiter' else spec.scheme_name
                for di in range(len(spec.coords)):
                    fnames.append(ct.format(m=spec.model, s=sch, d='xyz'[di]))
            fnames += [f'{spec.model}_state_valid', f'{spec.model}_parameters_valid']
            ks = c_kernels(C, fnames)
            runs = [diffc.run(c, spec.model, ks, flags=fs, specials=[WITNESS]) for fs in FLAG_SETS]
            rep['c_differential'] = runs[:REFERENCE_FLAG_SETS]
            host[m] = runs[REFERENCE_FLAG_SETS:]
        try:
            rep['witness'] = witness_eval(rep, spec, L, C, spec.model)
        except Exception as ex:  # noqa: BLE001
            rep['witness'] = {'error': repr(ex)}
        fails = rep['summary']['fail'] + sum(d['mismatches'] for d in rep.get('c_differential', [])[:REFERENCE_FLAG_SETS])
        rep['summary']['fail_including_differential'] = fails
        total_fail += fails
        json.dump(rep, open(os.path.join(a.out, f'{m}.json'), 'w'), indent=1, sort_keys=True, default=str)
        summary['models'][m] = {**rep['summary'], 'sources': {k: v['sha256'] for k, v in rep['sources'].items()},
                                'c_differential_reference': [(d['flags'], d['values_compared'], d['mismatches']) for d in rep.get('c_differential', [])]}
        print(f"{m}: fail={fails} " + ' '.join(f'{k}={v}' for k, v in sorted(rep['summary'].items()) if ':' in k))
    summary['coverage'] = coverage(a.out, [t[0] for t in triples])
    if host:
        import platform, subprocess
        cpu = open('/proc/cpuinfo').read() if os.path.exists('/proc/cpuinfo') else ''
        json.dump({'note': 'Informational: numeric behaviour of the unmodified published C under non-reference builds. '
                           'Results depend on the CPU (FMA availability) and compiler; never counted as PASS/FAIL.',
                   'gcc': subprocess.run(['gcc', '--version'], capture_output=True, text=True).stdout.split('\n')[0],
                   'machine': platform.machine(), 'cpu_has_fma': ' fma ' in cpu,
                   'runs': {m: [{k: d[k] for k in ('flags', 'values_compared', 'mismatches', 'mismatch_examples')} for d in v]
                            for m, v in host.items()}},
                  open(os.path.join(a.out, 'host-dependent.json'), 'w'), indent=1, sort_keys=True)
    summary['total_fail'] = total_fail
    json.dump(summary, open(os.path.join(a.out, 'summary.json'), 'w'), indent=1, sort_keys=True, default=str)
    print('RESULT:', 'PASS' if total_fail == 0 else 'FAIL', f'(total_fail={total_fail})')
    return 0 if total_fail == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
