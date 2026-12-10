"""RLT-LANYON-001D symbolic oracle (SymPy). Evidence class: SYMBOLIC ORACLE, separate from Lean.

Reads the upstream Lean definitions (proofs/*.lean, parsed by the 001B reader) and, for each of the
six models and every direction, checks independently of the Lean kernel:

  D1  published Jacobian == SymPy derivative of the published flux        (exact, rational functions)
  D2  det(J - mu I) factorises as  (mu-u)^k ((mu-u)^2 - X)  with X = radicand of the published speeds
  D3  each published characteristic speed is a root (exact, at sqrt(X))
  D4  algebraic multiplicity of each listed speed == its count in the published list (sample states)
  D5  geometric multiplicities (nullity of J - lambda I) at sampled states with X > 0, X = 0, X < 0

Prints a JSON summary; exit status 1 on any failed check. Run with ``python3 -I``.
"""
import json
import os
import sys
from fractions import Fraction

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'correspondence'))

import sympy as sp  # noqa: E402
from rltcorr import lean as L  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
MODELS = {
    'isothermal_euler_1d': ('x',), 'isothermal_euler_2d': ('x', 'y'), 'isothermal_euler_3d': ('x', 'y', 'z'),
    'compressible_euler_1d': ('x',), 'compressible_euler_2d': ('x', 'y'), 'compressible_euler_3d': ('x', 'y', 'z'),
}


def to_sympy(e, env):
    k = e[0]
    if k == 'num':
        return sp.Rational(e[1].numerator, e[1].denominator)
    if k == 'var':
        return env[e[1]]
    if k == 'neg':
        return -to_sympy(e[1], env)
    if k == 'sqrt':
        return sp.sqrt(to_sympy(e[1], env))
    a, b = to_sympy(e[1], env), to_sympy(e[2], env)
    return {'add': a + b, 'sub': a - b, 'mul': a * b, 'div': a / b}[k]


def model(name):
    d = L.parse_file(open(os.path.join(ROOT, 'proofs', name + '.lean')).read())
    st = [f for f, _ in d['structures'][f'{name}.State']]
    pa = [f for f, _ in d['structures'][f'{name}.Parameters']]
    syms = {f: sp.Symbol(f, real=True) for f in st + pa}
    return d, st, pa, syms


def evaluate(defn, syms):
    env = {}
    for v, e in defn['lets'].items():
        if e[0] == 'var' and '.' in e[1]:
            env[v] = syms.get(e[1].split('.', 1)[1], sp.Symbol(e[1].replace('.', '_')))
        else:
            env[v] = to_sympy(e, env)
    return {k: to_sympy(e, env) for k, e in defn['outputs'].items() if k != '__order__'}


def check(name):
    d, st, pa, S = model(name)
    res = {'model': name, 'directions': {}}
    ok = True
    n = len(st)
    for dirn in MODELS[name]:
        F = evaluate(d['defs'][f'{name}.{dirn}FluxExprs'], S)
        Jd = evaluate(d['defs'][f'{name}.{dirn}FluxJacobianExprs'], S)
        lam = evaluate(d['defs'][f'{name}.{dirn}FluxJacobianEigenExprs'], S)
        rows = ['flux_' + f for f in st]
        J = sp.Matrix(n, n, lambda i, j: Jd[(rows[i], 'd_' + st[j])])
        Fv = [F[(r,)] for r in rows]
        U = [S[f] for f in st]
        D1 = all(sp.cancel(sp.together(J[i, j] - sp.diff(Fv[i], U[j]))) == 0 for i in range(n) for j in range(n))
        mu = sp.Symbol('mu', real=True)
        u = S['mom' + dirn if 'mom' + dirn in S else 'mom'] / S['rho']
        lams = [lam[(f'lambda{i + 1}',)] for i in range(n)]
        sq = [a for a in sp.preorder_traversal(lams[0]) if isinstance(a, sp.Pow) and a.exp == sp.Rational(1, 2)]
        X = sq[0].base if sq else (S['vt'] ** 2)
        charp = (J - mu * sp.eye(n)).det(method='berkowitz')
        target = (-1) ** n * (mu - u) ** (n - 2) * ((mu - u) ** 2 - X)
        D2 = sp.cancel(sp.together(charp - target)) == 0
        # sample states: rho=1, momx..=(2,1,3)[:k], parameters chosen so X>0, X=0, X<0 (compressible)
        samples = []
        base = {S['rho']: 1}
        moms = [f for f in st if f.startswith('mom')]
        for f, v in zip(moms, [2, 1, 3]):
            base[S[f]] = v
        ke = sp.Rational(1, 2) * sum(base[S[f]] ** 2 for f in moms)
        if 'energy' in S:
            # E = ke + 10/7 gives X = gamma (gamma-1) (E-ke)/rho = 4/5 * ... ; choose E so that X = 4
            for tag, E in (('X>0', ke + sp.Rational(50, 7)), ('X=0', ke), ('X<0', ke - 1)):
                samples.append((tag, {**base, S['energy']: E, S['gas_gamma']: sp.Rational(7, 5)}))
        else:
            samples.append(('X>0', {**base, S['vt']: 1}))
        geo = {}
        for tag, sub in samples:
            Js = J.subs(sub)
            ev = Js.eigenvals()
            real_ev = {k: m for k, m in ev.items() if k.is_real}
            gm = {str(k): n - (Js - k * sp.eye(n)).rank() for k in real_ev}
            listed = {}
            for l in lams:
                val = sp.nsimplify(l.subs(sub)) if sp.re(l.subs(sub)) == l.subs(sub) else None
                listed[str(val)] = listed.get(str(val), 0) + 1
            diag = sum(gm.values()) == n
            geo[tag] = {'eigenvalues(alg)': {str(k): m for k, m in ev.items()}, 'geometric': gm,
                        'real_diagonalizable': diag, 'listed_counts': listed}
        D3 = all(sp.simplify((J.subs(sub) - l.subs(sub) * sp.eye(n)).det()) == 0
                 for _, sub in samples for l in lams)
        D4 = all(geo[t]['listed_counts'] == {k: v for k, v in geo[t]['eigenvalues(alg)'].items()}
                 for t in geo if t == 'X>0')
        expect_diag = {'X>0': True, 'X=0': False, 'X<0': False}
        D5 = all(geo[t]['real_diagonalizable'] == expect_diag[t] for t in geo)
        r = {'D1_jacobian_is_derivative': D1, 'D2_charpoly_factorisation': D2, 'D3_listed_speeds_are_roots': D3,
             'D4_alg_multiplicity_matches_list': D4, 'D5_diagonalizable_iff_X_pos(samples)': D5,
             'radicand': str(X), 'samples': geo}
        ok &= D1 and D2 and D3 and D4 and D5
        res['directions'][dirn] = r
    return res, ok


def main():
    out, allok = [], True
    for m in MODELS:
        r, ok = check(m)
        out.append(r)
        allok &= ok
        flags = {d: [k for k, v in r['directions'][d].items() if k.startswith('D') and v is not True]
                 for d in r['directions']}
        print(f"{m:24s} {'PASS' if ok else 'FAIL'} {flags if not ok else ''}", file=sys.stderr)
    json.dump(out, sys.stdout, indent=1, sort_keys=True, default=str)
    print()
    sys.exit(0 if allok else 1)


if __name__ == '__main__':
    main()
