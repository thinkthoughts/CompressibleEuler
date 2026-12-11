"""RLT-LANYON-001E symbolic oracle (SymPy) for arbitrary directions. Separate evidence class from Lean.

For the 2D/3D compressible and isothermal models, reading the upstream Lean definitions through the
001B reader (as the 001D oracle does):

  E1  A(n) = Σ nᵢ Aᵢ equals the SymPy Jacobian of F(n,·) = Σ nᵢ Fᵢ           (symbolic n)
  E2  det(A(n) − μI) = (−1)^m (μ−q)^(m−2) ((μ−q)² − (n·n) X)                 (symbolic n, state)
  E3  at exact sample states and directions: eigenvalues with algebraic multiplicity, geometric
      multiplicity, real diagonalizability; compared with the prediction
        n = 0          : A = 0, diagonalizable
        n ≠ 0, X > 0   : q ∓ √((n·n)X) simple, q with multiplicity m−2, diagonalizable
        n ≠ 0, X = 0   : q with multiplicity m, not diagonalizable; geometric multiplicity m−2
                         (compressible) or m−1 (isothermal). The first version of this oracle
                         predicted m−1 for both; the samples refuted that for compressible.
        n ≠ 0, X < 0   : two non-real roots, not diagonalizable
Directions: coordinate unit vectors, non-axis unit vectors, non-unit vectors, vectors with zero
components, and the zero vector. States: p > 0, p = 0, p < 0 (compressible); vt = 1, vt = 0 (isothermal).

Run with ``python3 -I``; prints JSON, exit 1 on any disagreement.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'hyperbolicity'))
import oracle_sympy as O  # noqa: E402  (001D reader helpers; reused read-only)
import sympy as sp  # noqa: E402

R = sp.Rational
DIRECTIONS = {
    2: {'e_x': (1, 0), 'e_y': (0, 1), 'unit (3/5,4/5)': (R(3, 5), R(4, 5)), 'nonunit (3,-4)': (3, -4),
        'nonunit (0,2)': (0, 2), 'zero': (0, 0)},
    3: {'e_x': (1, 0, 0), 'e_y': (0, 1, 0), 'e_z': (0, 0, 1), 'unit (1/3,2/3,2/3)': (R(1, 3), R(2, 3), R(2, 3)),
        'nonunit (1,-2,2)': (1, -2, 2), 'nonunit (0,2,-1)': (0, 2, -1), 'nonunit (0,0,-3)': (0, 0, -3),
        'zero': (0, 0, 0)},
}


def build(name):
    d, st, pa, S = O.model(name)
    dim = 3 if name.endswith('3d') else 2
    m = len(st)
    rows = ['flux_' + f for f in st]
    nv = sp.symbols('n0:%d' % dim, real=True)
    A = sp.zeros(m, m)
    Fn = [0] * m
    for k, dirn in enumerate('xyz'[:dim]):
        Jd = O.evaluate(d['defs'][f'{name}.{dirn}FluxJacobianExprs'], S)
        Fd = O.evaluate(d['defs'][f'{name}.{dirn}FluxExprs'], S)
        A += nv[k] * sp.Matrix(m, m, lambda i, j: Jd[(rows[i], 'd_' + st[j])])
        Fn = [Fn[i] + nv[k] * Fd[(rows[i],)] for i in range(m)]
    U = [S[f] for f in st]
    moms = [f for f in st if f.startswith('mom')]
    q = sum(nv[k] * S[moms[k]] / S['rho'] for k in range(dim))
    r = sum(x * x for x in nv)
    if 'energy' in S:
        g = S['gas_gamma']
        p = (g - 1) * (S['energy'] - sum(S[f] ** 2 for f in moms) / (2 * S['rho']))
        X = g * p / S['rho']
    else:
        X = S['vt'] ** 2
    return S, st, nv, A, Fn, U, q, r, X, dim, m


def check(name):
    S, st, nv, A, Fn, U, q, r, X, dim, m = build(name)
    E1 = all(sp.cancel(sp.together(A[i, j] - sp.diff(Fn[i], U[j]))) == 0 for i in range(m) for j in range(m))
    mu = sp.Symbol('mu')
    cp = (A - mu * sp.eye(m)).det(method='berkowitz')
    E2 = sp.cancel(sp.together(cp - (-1) ** m * (mu - q) ** (m - 2) * ((mu - q) ** 2 - r * X))) == 0
    moms = [f for f in st if f.startswith('mom')]
    base = {S['rho']: 1}
    for f, v in zip(moms, (2, 1, -1)):
        base[S[f]] = v
    ke = sum(base[S[f]] ** 2 for f in moms) / sp.Integer(2)
    if 'energy' in S:
        states = {'p>0': {**base, S['energy']: ke + 1, S['gas_gamma']: R(7, 5)},
                  'p=0': {**base, S['energy']: ke, S['gas_gamma']: R(7, 5)},
                  'p<0': {**base, S['energy']: ke - 1, S['gas_gamma']: R(7, 5)}}
    else:
        states = {'vt=1': {**base, S['vt']: 1}, 'vt=0': {**base, S['vt']: 0}}
    samples, ok3 = [], True
    for stag, sub in states.items():
        Xs = X.subs(sub)
        for dtag, n in DIRECTIONS[dim].items():
            subn = {**sub, **{nv[k]: n[k] for k in range(dim)}}
            An = A.subs(subn)
            ev = An.eigenvals()
            geo = {k: m - (An - k * sp.eye(m)).rank() for k in ev if k.is_real}
            diag = all(k.is_real for k in ev) and sum(geo.values()) == m
            qs, rs = q.subs(subn), r.subs(subn)
            if all(x == 0 for x in n):
                pred = {'eig': {sp.Integer(0): m}, 'diag': True}
                agree = An == sp.zeros(m, m) and ev == pred['eig'] and diag
            elif Xs > 0:
                s = sp.sqrt(rs * Xs)
                pred_eig = {sp.nsimplify(qs - s): 1, sp.nsimplify(qs): m - 2, sp.nsimplify(qs + s): 1}
                agree = ({sp.nsimplify(k): v for k, v in ev.items()} == pred_eig and diag
                         and geo[qs] == m - 2)
            elif Xs == 0:
                gm = m - 2 if 'energy' in S else m - 1
                agree = ev == {qs: m} and not diag and geo[qs] == gm
            else:
                agree = sum(1 for k in ev if not k.is_real) == 2 and not diag
            ok3 &= bool(agree)
            samples.append({'state': stag, 'X': str(Xs), 'direction': dtag, 'n': [str(x) for x in n],
                            'eigenvalues': {str(k): v for k, v in ev.items()},
                            'geometric': {str(k): v for k, v in geo.items()},
                            'real_diagonalizable': diag, 'agrees_with_prediction': bool(agree)})
    res = {'model': name, 'E1_dirJacobian_is_derivative': E1, 'E2_charpoly_formula': E2,
           'E3_samples_agree': ok3, 'samples': samples}
    return res, E1 and E2 and ok3


def main():
    out, allok = [], True
    for name in ('isothermal_euler_2d', 'isothermal_euler_3d', 'compressible_euler_2d', 'compressible_euler_3d'):
        r, ok = check(name)
        out.append(r)
        allok &= ok
        print(f"{name:24s} {'PASS' if ok else 'FAIL'} samples={len(r['samples'])}", file=sys.stderr)
    json.dump(out, sys.stdout, indent=1, sort_keys=True)
    print()
    sys.exit(0 if allok else 1)


if __name__ == '__main__':
    main()
