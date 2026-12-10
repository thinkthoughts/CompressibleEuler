"""Differential test: parsed-C IR under c_ieee semantics vs the compiled published C.

Generates a harness that #includes the upstream C file unmodified (main renamed by the
preprocessor), feeds each paired kernel deterministic inputs, prints IEEE bit patterns,
and compares them with the evaluation of the parsed IR. Agreement is evidence that the
parser, binding resolution and inlining reproduce what the compiler executes for the
tested inputs; it is testing, not proof.
"""
import math, os, random, struct, subprocess, tempfile
from .semantics import c_ieee

GROUP_ORDER = ['C', 'U', 'P', 'D']


def bits(x):
    return struct.unpack('<Q', struct.pack('<d', x))[0]


def same(a_bits, b):
    if isinstance(b, bool):
        return a_bits == bits(float(b))      # harness prints (double)<bool>
    if math.isnan(b):
        x = struct.unpack('<d', struct.pack('<Q', a_bits))[0]
        return math.isnan(x)
    return a_bits == bits(b)


def inputs_for(model_report_vars, rng, special):
    env = {}
    for v in model_report_vars:
        g, sd, f = v
        if special and v in special:
            env[v] = special[v]; continue
        r = rng.random()
        if g == 'P':
            env[v] = 1.0 + rng.random() if f == 'gas_gamma' else rng.uniform(0.1, 3.0)
        elif f == 'rho':
            env[v] = 0.0 if r < 0.05 else (-rng.uniform(0.1, 2) if r < 0.1 else rng.uniform(0.05, 5.0))
        elif f == 'energy':
            env[v] = rng.uniform(-1, 20) if r < 0.2 else rng.uniform(0.5, 20)
        else:
            env[v] = 0.0 if r < 0.05 else rng.uniform(-6, 6)
    return env


def run(cpath, model, kernels, n_cases=400, seed=20261210, flags=('-std=c11', '-O2', '-ffp-contract=off'), specials=()):
    """kernels: list of (c function name, params [(name,type)], outputs {idx: IR}, names {idx: dotted}, returns IR|None)."""
    tmp = tempfile.mkdtemp(prefix='rltcorr_')
    lines = ['#define main upstream_main', f'#include "{os.path.abspath(cpath)}"', '#undef main',
             '#include <stdio.h>', '#include <string.h>', '#include <stdint.h>',
             'static double rd(void){unsigned long long u; if(scanf("%llx",&u)!=1) return 0; double d; memcpy(&d,&u,8); return d;}',
             'static void wr(double d){unsigned long long u; memcpy(&u,&d,8); printf("%016llx\\n",u);}',
             'int main(void){ int k; while(scanf("%d",&k)==1){ switch(k){']
    plan = []
    for ki, (fname, params, outs, names, ret, field_lists) in enumerate(kernels):
        decl, args, order = [], [], []
        for pname, ptype in params:
            if ptype in field_lists['inputs']:
                g, sd, fields = field_lists['inputs'][ptype][pname]
                decl.append(f'{ptype} {pname}_v;')
                for f in fields:
                    decl.append(f'{pname}_v.{f} = rd();'); order.append((g, sd, f))
                args.append(f'&{pname}_v')
            else:
                decl.append(f'{ptype} out_v; memset(&out_v,0,sizeof out_v);'); args.append('&out_v')
        body = ' '.join(decl)
        if ret is not None:
            body += f' wr((double){fname}({", ".join(args)}));'
        else:
            body += f' {fname}({", ".join(args)});'
            for idx in sorted(outs):
                body += f' wr(out_v.{names[idx]});'
        lines.append(f'case {ki}: {{ {body} break; }}')
        plan.append((fname, order, outs, ret))
    lines.append('}} return 0; }')
    src = os.path.join(tmp, 'h.c'); exe = os.path.join(tmp, 'h')
    open(src, 'w').write('\n'.join(lines))
    subprocess.run(['gcc', *flags, '-w', src, '-o', exe, '-lm'], check=True)
    rng = random.Random(seed)
    feed, expect = [], []
    for ki, (fname, order, outs, ret) in enumerate(plan):
        for case in range(n_cases + len(specials)):
            special = specials[case - n_cases] if case >= n_cases else None
            env = inputs_for(order, rng, special)
            feed.append(str(ki)); feed.extend('%016x' % bits(env[v]) for v in order)
            if ret is not None:
                expect.append((fname, '<return>', c_ieee(ret, env)))
            else:
                for idx in sorted(outs):
                    expect.append((fname, idx, c_ieee(outs[idx], env)))
    p = subprocess.run([exe], input='\n'.join(feed) + '\n', capture_output=True, text=True, check=True)
    got = [int(x, 16) for x in p.stdout.split()]
    if len(got) != len(expect):
        raise RuntimeError(f'harness output count {len(got)} != expected {len(expect)}')
    mismatches = [(f, str(i), hex(g), repr(v)) for (f, i, v), g in zip(expect, got) if not same(g, v)]
    nan_outputs = sum(1 for (_, _, v) in expect if isinstance(v, float) and math.isnan(v))
    return {'flags': list(flags), 'kernels': len(plan), 'values_compared': len(expect), 'mismatches': len(mismatches),
            'mismatch_examples': mismatches[:5], 'nan_values': nan_outputs, 'seed': seed, 'cases_per_kernel': n_cases + len(specials)}
