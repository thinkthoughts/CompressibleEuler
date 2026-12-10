"""RLT-LANYON-001C tests: generated validity predicates, oracle, C witness, mutations.

Run: python3 -I -m unittest discover -s tests -p 'test_validity.py' -v
"""
import hashlib, os, re, sys, unittest
from unittest import mock
HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)
ROOT = os.path.abspath(os.path.join(PKG, '..', '..'))
sys.path.insert(0, PKG); sys.path.insert(0, HERE)
import gen_validity as G  # noqa: E402
import oracle_validity as O  # noqa: E402
from rltcorr import predicate, compare, model as M, racket  # noqa: E402

MODELS = G.MODELS


def src(m):
    return open(f'{ROOT}/specifications/{m}.rkt').read()


def c_pred(m, name):
    C = M.CModel(open(f'{ROOT}/implementations/{m}.c').read(), m)
    fn = f'{m}_state_valid' if name == 'StateValid' else f'{m}_parameters_valid'
    return C.kernel(fn)['returns']


def gen(m, text):
    return G.generate(m, text, hashlib.sha256(text.encode()).hexdigest())


def spec_ir(text, name):
    key = 'state-assumptions' if name == 'StateValid' else 'parameters-assumptions'
    return M.Spec(text).assumptions(key)


def committed(m):
    return open(f'{PKG}/lean/RLTValidity/Gen/{m}.lean').read()


class Generated(unittest.TestCase):
    def test_committed_equals_generator(self):
        for m in MODELS:
            with self.subTest(model=m):
                self.assertEqual(committed(m), gen(m, src(m))['lean_text'])

    def test_oracle_agreement(self):
        for m in MODELS:
            g, o = gen(m, src(m)), O.expected(src(m))
            for name in ('StateValid', 'ParametersValid'):
                with self.subTest(model=m, predicate=name):
                    self.assertEqual(g['predicates'][name]['lean'], o[name]['lean'])
                    self.assertEqual(g['predicates'][name]['deep'], o[name]['deep'])

    def test_three_way_correspondence(self):
        # generated Lean text (read back) vs Racket IR vs published C predicate
        for m in MODELS:
            for name in ('StateValid', 'ParametersValid'):
                lean_ir = predicate.read(predicate.extract(committed(m), name))
                with self.subTest(model=m, predicate=name):
                    self.assertEqual(predicate.classify(spec_ir(src(m), name), lean_ir)['status'], 'PASS')
                    self.assertEqual(predicate.classify(lean_ir, c_pred(m, name))['status'], 'PASS')


from rltcorr.vmutate import mutations  # noqa: E402


class Mutations(unittest.TestCase):
    def test_assumption_mutations(self):
        n = 0
        for m in MODELS:
            base = gen(m, src(m))
            for label, mtext in mutations(src(m)):
                n += 1
                g = gen(m, mtext)
                name = 'StateValid' if label.startswith('state') else 'ParametersValid'
                with self.subTest(model=m, mutation=label):
                    # (a) the generated predicate changes
                    self.assertNotEqual(g['predicates'][name]['lean'], base['predicates'][name]['lean'])
                    # (b) the generator tracks the mutated specification (independent oracle)
                    self.assertEqual(g['predicates'][name]['lean'], O.expected(mtext)[name]['lean'])
                    self.assertEqual(g['predicates'][name]['deep'], O.expected(mtext)[name]['deep'])
                    # (c) the fresh predicate corresponds to the mutated specification
                    self.assertEqual(predicate.classify(spec_ir(mtext, name), predicate.read(g['predicates'][name]['lean']))['status'], 'PASS')
                    # (d) the stale committed predicate is rejected against the mutated specification
                    stale = predicate.read(predicate.extract(committed(m), name))
                    r = predicate.classify(spec_ir(mtext, name), stale)
                    self.assertNotEqual(r['status'], 'PASS')
                    self.assertIn(r['class'], ('MISMATCH', 'OPEN'))
                    # (e) the unchanged published C predicate also disagrees with the mutated specification
                    self.assertNotEqual(predicate.classify(spec_ir(mtext, name), c_pred(m, name))['status'], 'PASS')
        self.assertEqual(n, 42)

    def test_stale_rejections_are_mismatches(self):
        # every stale rejection is a demonstrated MISMATCH, not merely OPEN
        for m in MODELS:
            for label, mtext in mutations(src(m)):
                name = 'StateValid' if label.startswith('state') else 'ParametersValid'
                a, b = spec_ir(mtext, name), predicate.read(predicate.extract(committed(m), name))
                if a is None:
                    continue   # empty list vs non-empty: MISSING_COUNTERPART (OPEN), asserted above
                with self.subTest(model=m, mutation=label):
                    self.assertEqual(predicate.classify(a, b)['class'], 'MISMATCH')


class SharedDefects(unittest.TestCase):
    """A defect shared by both generator paths must still be caught (oracle and C witness)."""

    def test_reader_defect(self):
        real = racket.load

        def bad_load(text):
            out = real(text)
            for d in out.values():
                if isinstance(d, dict) and 'state-assumptions' in d:
                    d['state-assumptions'] = [[racket.Sym('>=')] + x[1:] for x in d['state-assumptions']]
            return out
        m = 'compressible_euler_1d'
        with mock.patch.object(racket, 'load', bad_load):
            g = gen(m, src(m))
        p = g['predicates']['StateValid']
        self.assertTrue(p['lean'].count('≥') == 2 and all('.ge ' in x for x in p['deep']))   # both paths agree
        self.assertNotEqual(p['lean'], O.expected(src(m))['StateValid']['lean'])               # oracle disagrees
        self.assertEqual(predicate.classify(predicate.read(p['lean']), c_pred(m, 'StateValid'))['class'], 'MISMATCH')

    def test_renderer_defect(self):
        m = 'compressible_euler_1d'
        with mock.patch.dict(G.REL, {'gt': '≥'}):
            g = gen(m, src(m))
        p = g['predicates']['StateValid']
        self.assertNotEqual(p['lean'], O.expected(src(m))['StateValid']['lean'])
        self.assertEqual(p['deep'], O.expected(src(m))['StateValid']['deep'])     # deep path unaffected
        self.assertEqual(predicate.classify(predicate.read(p['lean']), c_pred(m, 'StateValid'))['class'], 'MISMATCH')

    def test_oracle_rejects_unsupported(self):
        with self.assertRaises(ValueError):
            O.expected(src('compressible_euler_1d').replace('`(> rho 0.0)', '`(> (* rho rho) 0.0)'))

    def test_reader_rejects_foreign_predicate(self):
        with self.assertRaises(ValueError):
            predicate.read('U.rho > (0 : ℝ) ∨ U.energy > (0 : ℝ)')


if __name__ == '__main__':
    unittest.main()
