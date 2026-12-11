"""RLT-LANYON-001F symbolic oracle (SymPy). Separate evidence class from the Lean proofs.

  F1  ranks of (A(n) - qI)^k, k = 1..m, with n and the state symbolic, for each way X can vanish:
      compressible: E = ρ|u|²/2 (p = 0, γ symbolic), γ = 0, γ = 1; isothermal: vt = 0.
  F2  exact samples (unit, non-unit, partly zero directions; γ ∈ {7/5, 3, -1/2, 0, 1}): rank, nullity,
      nilpotency index of A(n) - qI, compared with the Lean classification
        γ ≠ 1 (X = 0): rank 2, nullity m-2, index 3;  γ = 1 or vt = 0: rank 1, nullity m-1, index 2.
  F3  zero density: the published directional flux evaluated with Lean's total division (x/0 = 0) at
      ρ = 0, against SymPy limits along the curves (t, m), (t², m + t n), (t², t n); a state passes if
      some component's limit is infinite or differs from the totalised value. Includes the cancellation
      cases γ = 3 with m ∥ n, γ = 1 with n·m = 0, and m = 0; also the 1D compressible flux (n = 1).

The 001E oracle sampled X = 0 only at γ = 7/5 and recorded nullity m-2 for the compressible models;
F1/F2 show that holds for γ ≠ 1 and that γ = 1 gives nullity m-1.

Run with ``python3 -I``; prints JSON; exit 1 on any disagreement.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'directional'))
sys.path.insert(0, os.path.join(HERE, '..', 'hyperbolicity'))
import oracle_directional as OD  # noqa: E402
import oracle_sympy as O  # noqa: E402
import sympy as sp  # noqa: E402

R = sp.Rational
MODELS = ('isothermal_euler_2d', 'isothermal_euler_3d', 'compressible_euler_2d', 'compressible_euler_3d')


def ranks_of_powers(M, m):
    out, P = [], sp.eye(m)
    for _ in range(m):
        P = (P * M).applyfunc(sp.cancel)
        out.append(P.rank(simplify=True))
    return out


def f1():
    res = {}
    for name in MODELS:
        S, st, nv, A, Fn, U, q, r, X, dim, m = OD.build(name)
        M = A - q * sp.eye(m)
        moms = [S[f] for f in st if f.startswith('mom')]
        if 'energy' in S:
            ke = sum(x * x for x in moms) / (2 * S['rho'])
            cases = {'p=0 (E = rho|u|^2/2), gamma symbolic': ({S['energy']: ke}, [2, 1] + [0] * (m - 2)),
                     'gamma=0': ({S['gas_gamma']: 0}, [2, 1] + [0] * (m - 2)),
                     'gamma=1': ({S['gas_gamma']: 1}, [1] + [0] * (m - 1))}
        else:
            cases = {'vt=0': ({S['vt']: 0}, [1] + [0] * (m - 1))}
        res[name] = {}
        for tag, (sub, expect) in cases.items():
            rk = ranks_of_powers(M.subs(sub), m)
            res[name][tag] = {'ranks_of_powers': rk, 'expected': expect, 'agree': rk == expect}
    return res


def f2():
    res, ok = [], True
    dirs = {2: [(1, 0), (R(3, 5), R(4, 5)), (3, -4), (0, 2)], 3: [(1, 0, 0), (R(1, 3), R(2, 3), R(2, 3)), (1, -2, 2), (0, 0, -3), (0, 2, -1)]}
    for name in MODELS:
        S, st, nv, A, Fn, U, q, r, X, dim, m = OD.build(name)
        moms = [S[f] for f in st if f.startswith('mom')]
        base = {S['rho']: 2}
        for f, v in zip(moms, (1, -3, 2)):
            base[f] = v
        if 'energy' in S:
            ke = sp.Rational(sum(base[x] ** 2 for x in moms), 2 * base[S['rho']])
            params = [({S['gas_gamma']: g, S['energy']: ke}, 'A') for g in (R(7, 5), 3, R(-1, 2), 0)]
            params += [({S['gas_gamma']: 0, S['energy']: 5}, 'A'), ({S['gas_gamma']: 1, S['energy']: 5}, 'B'),
                       ({S['gas_gamma']: 1, S['energy']: ke}, 'B')]
        else:
            params = [({S['vt']: 0}, 'V')]
        for sub, case in params:
            for n in dirs[dim]:
                subn = {**base, **sub, **{nv[k]: n[k] for k in range(dim)}}
                M = (A - q * sp.eye(m)).subs(subn)
                rk = M.rank()
                idx = next((k for k in range(1, m + 1) if M ** k == sp.zeros(m, m)), None)
                exp = (2, m - 2, 3) if case == 'A' else (1, m - 1, 2)
                agree = (rk, m - rk, idx) == exp and X.subs(subn) == 0
                ok &= agree
                res.append({'model': name, 'case': case, 'params': {str(k): str(v) for k, v in sub.items()},
                            'n': [str(x) for x in n], 'rank': rk, 'nullity': m - rk, 'index': idx,
                            'expected (rank, nullity, index)': list(exp), 'agree': agree})
    return res, ok


def total_eval(e, env):
    k = e[0]
    if k == 'num':
        return sp.Rational(e[1].numerator, e[1].denominator)
    if k == 'var':
        return env[e[1]]
    if k == 'neg':
        return -total_eval(e[1], env)
    a, b = total_eval(e[1], env), total_eval(e[2], env)
    if k == 'div':
        return sp.Integer(0) if b == 0 else a / b
    return {'add': a + b, 'sub': a - b, 'mul': a * b}[k]


def flux_tree(name, dirn):
    d = O.L.parse_file(open(os.path.join(O.ROOT, 'proofs', name + '.lean')).read())
    return d, d['defs'][f'{name}.{dirn}FluxExprs']


def dir_flux(name, dim, n, values, total):
    """Directional flux components at a state (dict field -> value)."""
    comps = None
    for k, dirn in enumerate('xyz'[:dim]):
        d, defn = flux_tree(name, dirn)
        env = {}
        for v, e in defn['lets'].items():
            if e[0] == 'var' and '.' in e[1]:
                env[v] = sp.sympify(values.get(e[1].split('.', 1)[1], 0))
            else:
                env[v] = total_eval(e, env) if total else O.to_sympy(e, env)
        outs = [k_ for k_ in defn['outputs'] if k_ != '__order__']
        vals = [total_eval(defn['outputs'][o], env) if total else O.to_sympy(defn['outputs'][o], env) for o in outs]
        comps = [n[k] * x for x in vals] if comps is None else [c + n[k] * x for c, x in zip(comps, vals)]
    return comps


def f3():
    t = sp.Symbol('t', positive=True)
    res, ok = [], True
    cases = []
    for name, dim in (('isothermal_euler_2d', 2), ('isothermal_euler_3d', 3), ('compressible_euler_2d', 2),
                      ('compressible_euler_3d', 3), ('compressible_euler_1d', 1), ('isothermal_euler_1d', 1)):
        comp = 'compressible' in name
        mf = (['mom'] if dim == 1 else ['momx', 'momy', 'momz'][:dim])
        dirs = [(1,)] if dim == 1 else ([(3, -4), (0, 2)] if dim == 2 else [(1, -2, 2), (0, 0, -3)])
        for n in dirs:
            nn = list(n)
            perp = ([-n[1], n[0]] if dim == 2 else ([n[1], -n[0], 0] if n[0] or n[1] else [1, 0, 0])) if dim > 1 else None
            states = [('m = 0', [0] * dim, R(7, 5)), ('generic', [1] * dim, R(7, 5))]
            if comp:
                states += [('gamma = 3, m parallel n', [2 * x for x in nn], 3), ('gamma = 1, m parallel n', nn, 1),
                           ('gamma = 0', [1] * dim, 0)]
                if perp:
                    states += [('gamma = 1, n.m = 0', perp, 1), ('gamma = 3, n.m = 0', perp, 3)]
            elif perp:
                states += [('n.m = 0', perp, None)]
            for tag, m0, g in states:
                cases.append((name, dim, comp, mf, n, tag, m0, g))
    for name, dim, comp, mf, n, tag, m0, g in cases:
        par = {'gas_gamma': g, 'energy': R(1, 2)} if comp else {'vt': 1}
        point = {'rho': 0, **{f: v for f, v in zip(mf, m0)}, **par}
        val = dir_flux(name, dim, n, point, total=True)
        curves = {'(t, m)': {'rho': t, **{f: v for f, v in zip(mf, m0)}},
                  '(t^2, m + t n)': {'rho': t ** 2, **{f: v + t * nk for f, v, nk in zip(mf, m0, n)}},
                  '(t^2, t n)': {'rho': t ** 2, **{f: t * nk for f, nk in zip(mf, n)}}}
        found = None
        for cname, cv in curves.items():
            comps = dir_flux(name, dim, n, {**cv, **par}, total=False)
            for i, (c, v0) in enumerate(zip(comps, val)):
                lim = sp.limit(sp.simplify(c), t, 0, '+')
                if lim.is_infinite or lim != v0:
                    found = {'curve': cname, 'component': i, 'limit': str(lim), 'value_at_rho_0': str(v0)}
                    break
            if found:
                break
        ok &= found is not None
        res.append({'model': name, 'n': [str(x) for x in n], 'state': tag, 'gamma': str(g), 'm': [str(x) for x in m0],
                    'discontinuity': found, 'agree': found is not None})
    return res, ok


def main():
    a = f1()
    ok1 = all(v['agree'] for c in a.values() for v in c.values())
    b, ok2 = f2()
    c, ok3 = f3()
    for tag, ok in (('F1 ranks of powers', ok1), ('F2 samples', ok2), ('F3 zero density', ok3)):
        print(f'{tag}: {"PASS" if ok else "FAIL"}', file=sys.stderr)
    json.dump({'F1': a, 'F2': b, 'F3': c}, sys.stdout, indent=1, sort_keys=True)
    print()
    sys.exit(0 if ok1 and ok2 and ok3 else 1)


if __name__ == '__main__':
    main()
