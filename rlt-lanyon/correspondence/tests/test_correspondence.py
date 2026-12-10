"""Regression, parser and mutation tests for the RLT-LANYON-001B checker.

Run: python3 -I -m unittest discover -s tests -v   (from rlt-lanyon/correspondence)
Mutations are applied to COPIES in a temporary directory; upstream files are hashed
before and after the suite to show they are unchanged.
"""
import hashlib, os, shutil, subprocess, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)
ROOT = os.path.abspath(os.path.join(PKG, '..', '..'))
sys.path.insert(0, PKG)
from rltcorr import report, racket, lean, cparse, semantics, model as M  # noqa: E402
from fractions import Fraction  # noqa: E402

M1D = 'compressible_euler_1d'
SRC = {'rkt': f'{ROOT}/specifications/{M1D}.rkt', 'lean': f'{ROOT}/proofs/{M1D}.lean', 'c': f'{ROOT}/implementations/{M1D}.c'}


def digest(paths):
    return {p: hashlib.sha256(open(p, 'rb').read()).hexdigest() for p in paths}


ALL_UPSTREAM = sorted(os.path.join(ROOT, d, f) for d in ('specifications', 'proofs', 'implementations')
                      for f in os.listdir(os.path.join(ROOT, d)))
BEFORE = digest(ALL_UPSTREAM)


def build(files):
    return report.build(M1D, files['rkt'], files['lean'], files['c'])


def mutate(kind, old, new, occurrence=1, src=None):
    """Copy the 1D triple to a temp dir and replace the `occurrence`-th `old` in one file."""
    src = src or SRC
    d = tempfile.mkdtemp(prefix='rltmut_')
    out = {}
    for k, p in src.items():
        q = os.path.join(d, os.path.basename(p)); shutil.copy(p, q); out[k] = q
    t = open(out[kind]).read()
    pos = -1
    for _ in range(occurrence):
        pos = t.find(old, pos + 1)
        if pos < 0:
            raise AssertionError(f'mutation anchor not found: {old!r}')
    t2 = t[:pos] + new + t[pos + len(old):]
    assert t2 != t
    open(out[kind], 'w').write(t2)
    return out


def find(rep, item, pair, comp=None):
    xs = [c for c in rep['comparisons'] if c['item'] == item and c['pair'] == pair and (comp is None or c['component'] == comp)]
    assert xs, (item, pair, comp)
    return xs


class Parsers(unittest.TestCase):
    def test_lean_precedence(self):
        p = lean.P(lean.tokenize('-a * b + c / d - e'), set())
        self.assertEqual(p.expr(), ('sub', ('add', ('mul', ('neg', ('var', 'a')), ('var', 'b')), ('div', ('var', 'c'), ('var', 'd'))), ('var', 'e')))

    def test_lean_ratio_literal(self):
        n = set(); p = lean.P(lean.tokenize('(1 / 2 : Real) * x'), n)
        self.assertEqual(p.expr(), ('mul', ('num', Fraction(1, 2), 'ratio'), ('var', 'x'))); self.assertIn('N2', n)

    def test_c_left_assoc(self):
        p = cparse.P(cparse.tokenize('a - b - c * d / e'))
        self.assertEqual(p.expr(), ('sub', ('sub', ('var', 'a'), ('var', 'b')), ('div', ('mul', ('var', 'c'), ('var', 'd')), ('var', 'e'))))

    def test_c_functions(self):
        p = cparse.P(cparse.tokenize('fmax(fabs(-x), sqrt(y))'))
        self.assertEqual(p.expr(), ('max', ('abs', ('neg', ('var', 'x'))), ('sqrt', ('var', 'y'))))

    def test_racket_nary_and_unquote(self):
        v = racket.load("(define d (let ([p `(* a b)]) (list `(+ ,p c 1.0))))")['d'][0]
        notes = set()
        self.assertEqual(racket.to_ir(v, notes), ('add', ('add', ('mul', ('var', 'a'), ('var', 'b')), ('var', 'c')), ('num', Fraction(1), 'dec')))
        self.assertIn('N4', notes)

    def test_racket_rejects_unknown_form(self):
        with self.assertRaises(Exception):
            racket.load('(define d (vector 1 2))')


class Baseline(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rep = build(SRC)

    def test_no_fail(self):
        self.assertEqual(self.rep['summary']['fail'], 0)
        self.assertEqual(self.rep['errors'], [])

    def test_counts(self):
        s = self.rep['summary']['by_class']
        self.assertEqual((s.get('EXACT'), s.get('NORMALIZED'), s.get('MISMATCH', 0)), (37, 46, 0))
        self.assertEqual(self.rep['model_status'], 'PARTIAL')

    def test_validity_open_in_lean(self):
        for key in ('state-assumptions', 'parameters-assumptions'):
            r = find(self.rep, key, 'racket->lean')[0]
            self.assertEqual((r['class'], r['reason']), ('OPEN', 'MISSING_COUNTERPART'))
            self.assertEqual(find(self.rep, key, 'racket->c')[0]['class'], 'EXACT')

    def test_literal_normalization_recorded(self):
        c = find(self.rep, 'flux[x]', 'racket->lean', [1])[0]
        self.assertEqual(c['class'], 'NORMALIZED')
        self.assertTrue(any('1/2' in x for x in c['literal_normalizations']))

    def test_pressure_inlined_everywhere(self):
        self.assertTrue(all(p['status'] == 'PASS' for p in self.rep['pressure']))


class NegativePressureWitness(unittest.TestCase):
    """001A witness rho=1, m=2, E=1, gamma=7/5 under the three semantics."""
    def test_three_semantics(self):
        spec = M.Spec(open(SRC['rkt']).read())
        L = M.LeanModel(open(SRC['lean']).read(), spec.model)
        C = M.CModel(open(SRC['c']).read(), spec.model)
        exact = {('U', '', 'rho'): 1, ('U', '', 'mom'): 2, ('U', '', 'energy'): 1, ('P', '', 'gas_gamma'): Fraction(7, 5)}
        flo = {k: float(v) for k, v in exact.items()}
        lk = L.kernel(M1D, 'xWaveSpeedExprs')['outputs'][(0,)]
        ck = C.kernel(f'{M1D}_x_wavespeed')['outputs'][(0,)]
        rk = spec.components('physics', 'wavespeeds', 0)[(0,)][0]
        self.assertEqual(semantics.lean_real(lk, exact, set()), 2)
        import math
        self.assertTrue(math.isnan(semantics.c_ieee(ck, flo)))
        with self.assertRaises(semantics.Complex):
            semantics.racket_flo(rk, flo, set())
        self.assertIs(semantics.c_ieee(C.kernel(f'{M1D}_state_valid')['returns'], flo), True)


# (file, anchor, replacement, occurrence, item, pair, component, expected status, expected class)
MUTATIONS = [
    ('c', '(energy - (0.5 * ((mom * mom) / rho)))', '(energy - (0.25 * ((mom * mom) / rho)))', 1, 'flux[x]', 'lean->c', [1], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('c', 'fmax(fmax(', 'fmin(fmax(', 1, 'waves[x]', 'racket->c', [0, 0], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('c', 'return (rho > 0.0 && energy > 0.0);', 'return (rho > 0.0 && energy >= 0.0);', 1, 'state-assumptions', 'racket->c', [], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('c', '((rho_R - rho_L) - ((mom_R - mom_L)', '((rho_R - rho_L) - ((mom_L - mom_R)', 1, 'waves[x]', 'lean->c', [0, 0], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('c', 'double mom = U->mom;', 'double mom = U->energy;', 2, 'flux[x]', 'racket->c', [0], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('c', 'double mom = U->mom;', 'double mom = U->momentum;', 2, 'flux[x]', 'racket->c', [0], 'FAIL', 'MISMATCH:UNBOUND_IDENTIFIER'),
    ('c', '(((mom * mom) / rho) + ((gas_gamma - 1.0)', '((mom * (mom / rho)) + ((gas_gamma - 1.0)', 1, 'flux[x]', 'racket->c', [1], 'OPEN', 'OPEN:UNPROVED_EQUIVALENCE'),
    ('c', '((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * ((mom * mom) / rho))))) /\n    rho)', '((((gas_gamma - 1.0) * (energy - (0.5 * ((mom * mom) / rho)))) * gas_gamma) /\n    rho)', 1, 'wavespeed[x]', 'lean->c', [0], 'OPEN', 'OPEN:UNPROVED_EQUIVALENCE'),
    ('c', 'flux->flux_mom = (((mom * mom) / rho) + ((gas_gamma - 1.0)', 'flux->flux_mom = (((mom * mom) / rho) + ((gas_gamma - 1)', 1, 'flux[x]', 'racket->c', [1], 'PASS', 'NORMALIZED'),
    ('lean', 'flux_mom := (((mom * mom) / rho) + ((gas_gamma - 1) * (energy - ((1 / 2 : Real)', 'flux_mom := (((mom * mom) / rho) + ((gas_gamma - 1) * (energy - ((1 / 3 : Real)', 1, 'flux[x]', 'racket->lean', [1], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('lean', 'mu1 := ((mom / rho) - (Real.sqrt', 'mu1 := ((mom / rho) - (abs', 1, 'wavespeed[x]', 'racket->lean', [0], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('lean', 'let mom := U.mom', 'let mom := U.rho', 1, 'flux[x]', 'racket->lean', [0], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('lean', 'let mom := U.mom', 'let mom := U.momx', 1, 'flux[x]', 'racket->lean', [0], 'FAIL', 'MISMATCH:UNBOUND_IDENTIFIER'),
    ('rkt', "'fluxes (let ([p `(* (- gas_gamma 1.0)", "'fluxes (let ([p `(* (- gas_gamma 2.0)", 1, 'flux[x]', 'racket->c', [1], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('rkt', "'state-assumptions (list `(> rho 0.0) `(> energy 0.0))", "'state-assumptions (list `(> rho 0.0) `(> energy 0.0) `(> mom 0.0))", 1, 'state-assumptions', 'racket->c', [], 'FAIL', 'MISMATCH:STRUCTURAL'),
    ('rkt', '`(+ (/ mom rho) (sqrt (/ (* gas_gamma ,p) rho)))', '`(+ (/ mom rho) (sqrt (/ (* gas_gamma ,p) rho_L)))', 1, 'wavespeed[x]', 'racket->lean', [2], 'FAIL', 'MISMATCH:STRUCTURAL'),
]


class Mutations(unittest.TestCase):
    def test_mutations(self):
        results = []
        for (kind, old, new, occ, item, pair, compo, status, cls) in MUTATIONS:
            rep = build(mutate(kind, old, new, occ))
            got = find(rep, item, pair, compo)[0]
            label = got['class'] + (':' + got['reason'] if got.get('reason') else '')
            results.append((kind, old[:40], got['status'], label))
            with self.subTest(mutation=old[:50]):
                self.assertEqual(rep['errors'], [])          # a detection must never be a parse failure
                self.assertEqual((got['status'], label), (status, cls))
                if status != 'PASS':
                    self.assertGreater(sum(1 for c in rep['comparisons'] if c['status'] != 'PASS'), 2)

    def test_declaration_order_mutation(self):
        rep = build(mutate('c', '  double mom;\n  double energy;\n} compressible_euler_1d_state;', '  double energy;\n  double mom;\n} compressible_euler_1d_state;'))
        self.assertEqual([d['status'] for d in rep['declarations'] if d['item'] == 'state'], ['FAIL'])

    def test_parse_failure_is_not_detection(self):
        # writing to a field absent from the declared output struct is rejected by the front end:
        # the comparisons become OPEN:UNSUPPORTED_SYNTAX, never MISMATCH
        rep = build(mutate('c', '  flux->flux_energy = ', '  flux->unused_energy = '))
        self.assertTrue(rep['errors'])
        flux = [c for c in rep['comparisons'] if c['item'] == 'flux[x]' and c['pair'] != 'racket->lean']
        self.assertTrue(flux and all(c['class'] == 'OPEN' and c['reason'] == 'UNSUPPORTED_SYNTAX' for c in flux))
        self.assertEqual(rep['model_status'], 'INCOMPLETE (unsupported syntax)')

    def test_negative_controls(self):
        base = {(c['item'], tuple(c['component']), c['pair']): c['status'] for c in build(SRC)['comparisons']}
        for kind, old, new in (('c', '0.5 *', '5e-1 *'), ('c', ' + ', '  +\n     '), ('lean', '(1 / 2 : Real)', '(0.5 : Real)'),
                               ('rkt', ' 1.0)', ' 1.)'), ('rkt', '(+ ', '(+\n   ')):
            rep = build(mutate(kind, old, new))
            with self.subTest(control=(kind, old)):
                self.assertEqual(rep['errors'], [])
                self.assertEqual({(c['item'], tuple(c['component']), c['pair']): c['status'] for c in rep['comparisons']}, base)


class HistoricalDefect(unittest.TestCase):
    """Commit e814887: isothermal_euler_3d used `mom_L` for `momz_L` in all three files."""
    def test_e814887_rejected(self):
        d = tempfile.mkdtemp(prefix='rlthist_')
        files = {}
        for k, sub, ext in (('rkt', 'specifications', 'rkt'), ('lean', 'proofs', 'lean'), ('c', 'implementations', 'c')):
            path = f'{sub}/isothermal_euler_3d.{ext}'
            txt = subprocess.run(['git', '-C', ROOT, 'show', f'e814887:{path}'], capture_output=True, text=True, check=True).stdout
            files[k] = os.path.join(d, os.path.basename(path)); open(files[k], 'w').write(txt)
        rep = report.build('isothermal_euler_3d', files['rkt'], files['lean'], files['c'])
        bad = [c for c in rep['comparisons'] if c.get('reason') == 'UNBOUND_IDENTIFIER']
        self.assertTrue(bad)
        self.assertTrue(all('mom_L' in ' '.join(c['unbound']) for c in bad))
        self.assertGreater(rep['summary']['fail'], 0)


class UpstreamUnchanged(unittest.TestCase):
    def test_zz_hashes(self):
        self.assertEqual(digest(ALL_UPSTREAM), BEFORE)


if __name__ == '__main__':
    unittest.main()
