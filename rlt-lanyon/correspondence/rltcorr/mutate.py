"""Systematic mutation testing of the correspondence checker.

Mutants are generated deterministically inside the source spans of the kernels the checker
compares (C function bodies, Lean definitions, the whole Racket specification), applied to
temporary copies, and the mutated triple is re-checked. Outcomes:

  DETECTED       at least one comparison or declaration becomes MISMATCH/FAIL
  OPEN_ONLY      no MISMATCH, but some comparison changes to OPEN (flagged, not demonstrated)
  SURVIVED       every classification is unchanged (a false negative)
  PARSE_FAILURE  a front end rejected the mutant (never counted as detection)

Negative controls (whitespace, equivalent numeric spellings) must preserve every PASS and
introduce no MISMATCH, OPEN or parse failure.
"""
import os, random, re, shutil, tempfile
from concurrent.futures import ProcessPoolExecutor
from . import model as M, report

K_PER_CATEGORY = 2

# Mutants that change the IR but not the real-valued function (where defined). OPEN is the
# correct checker verdict for them; each entry is justified from the published expressions.
EQUIVALENT_MUTANTS = {
    ('isothermal_euler_1d', 'c', 293, '+ -> -'):
        'flips the sign of wave2_rho * fmin(speed2, 0.0), which is identically 0 because speed2 = max|lambda| >= 0',
    ('isothermal_euler_1d', 'c', 293, '0.0 -> 1.0'):
        'fmin(speed1, 1.0) = fmin(speed1, 0.0) = speed1 because speed1 = -max|lambda| <= 0',
    ('isothermal_euler_3d', 'c', 874, '0.0 -> 1.0'):
        'fmin(speed1, 1.0) = fmin(speed1, 0.0) = speed1 because speed1 = -max|lambda| <= 0',
}
SEED = 20261210

NUM = r'(?<![\w.])(\d+\.\d*|\d+)(?![\w.])'


def c_spans(text, names):
    out = []
    for m in re.finditer(r'\b([a-z0-9_]+)\(([^)]*)\)\s*\{', text):
        if m.group(1) in names:
            j, depth = m.end(), 1
            while depth:
                depth += (text[j] == '{') - (text[j] == '}'); j += 1
            out.append((m.end(), j - 1))
    return out


def lean_spans(text, names):
    out = []
    heads = [(m.start(), m.group(1)) for m in re.finditer(r'^noncomputable def (\S+)', text, re.M)]
    tops = [m.start() for m in re.finditer(r'^(?:noncomputable def|def|theorem|structure|namespace|end)\b', text, re.M)] + [len(text)]
    for st, nm in heads:
        if nm in names:
            nxt = min(t for t in tops if t > st)
            body = text.index(':=', st)
            out.append((body + 2, nxt))
    return out


def in_spans(pos, spans):
    return any(a <= pos < b for a, b in spans)


def covered(spec, model):
    cn, ln = set(), set()
    for kind, section, rkey, lt, ct in M.KINDS:
        sch = spec.limiter_name if section == 'limiter' else spec.scheme_name
        for di in range(len(spec.coords)):
            d = 'xyz'[di]
            ln.add(lt.format(d=d)); cn.add(ct.format(m=model, s=sch, d=d))
    cn |= {f'{model}_state_valid', f'{model}_parameters_valid'}
    return cn, ln


def numeric_change(tok):
    if '.' in tok:
        v = float(tok)
        new = repr(v * 2 if v != 0 else 1.0)
        return new if new != tok else tok + '1'
    v = int(tok)
    return str(v * 2 if v != 0 else 1)


def sites(lang, text, spans, spec):
    """Yield (category, start, end, replacement, description)."""
    state = spec.state
    ok = (lambda p: True) if lang == 'rkt' else (lambda p: in_spans(p, spans))
    res = []
    if lang in ('c', 'lean'):
        for m in re.finditer(r' ([+\-*/]) ', text):
            if ok(m.start()):
                rep = {'+': '-', '-': '+', '*': '/', '/': '*'}[m.group(1)]
                res.append(('arith_op', m.start(1), m.end(1), rep, f'{m.group(1)} -> {rep}'))
        for m in re.finditer(r'\((\w+) - (\w+)\)', text):
            if ok(m.start()) and m.group(1) != m.group(2):
                res.append(('sign_reversal', m.start(), m.end(), f'({m.group(2)} - {m.group(1)})', f'{m.group(0)} reversed'))
        fun = {'c': {'sqrt': 'fabs', 'fmax': 'fmin', 'fmin': 'fmax'}, 'lean': {'Real.sqrt': 'abs', 'max': 'min', 'min': 'max'}}[lang]
        for m in re.finditer(r'\b(Real\.sqrt|sqrt|fmax|fmin|max|min)\b', text):
            if ok(m.start()) and m.group(1) in fun and not (lang == 'lean' and text[m.start() - 1:m.start()] == '.'):
                res.append(('function', m.start(), m.end(), fun[m.group(1)], f'{m.group(1)} -> {fun[m.group(1)]}'))
    else:
        for m in re.finditer(r'\((\+|\*|/) ', text):
            rep = {'+': '-', '*': '/', '/': '*'}[m.group(1)]
            res.append(('arith_op', m.start(1), m.end(1), rep, f'({m.group(1)} -> ({rep}'))
        for m in re.finditer(r'\(- (\w+) (\w+)\)', text):
            if m.group(1) != m.group(2):
                res.append(('sign_reversal', m.start(), m.end(), f'(- {m.group(2)} {m.group(1)})', f'{m.group(0)} reversed'))
        for m in re.finditer(r'\((sqrt|max|min) ', text):
            rep = {'sqrt': 'abs', 'max': 'min', 'min': 'max'}[m.group(1)]
            res.append(('function', m.start(1), m.end(1), rep, f'{m.group(1)} -> {rep}'))
        for m in re.finditer(r'\((>) ', text):
            res.append(('comparator', m.start(1), m.end(1), '>=', '> -> >='))
    if lang == 'c':
        for m in re.finditer(r' > ', text):
            if ok(m.start()):
                res.append(('comparator', m.start() + 1, m.start() + 2, '>=', '> -> >='))
        for m in re.finditer(r'return \((\w+ > [\d.]+) && ', text):
            res.append(('remove_assumption', m.start(1), m.end(), '', f'drop conjunct {m.group(1)}'))
    if lang == 'rkt':
        for key in ('state-assumptions', 'parameters-assumptions'):
            m = re.search(r"'" + key + r" \(list (`\([^)]*\))( `\([^)]*\))+\)", text)
            if m:
                res.append(('remove_assumption', m.start(1), m.end(1) + 1, '', f'drop {m.group(1)} from {key}'))
    for m in re.finditer(NUM, text):
        if ok(m.start()) and (lang != 'lean' or True):
            res.append(('literal', m.start(), m.end(), numeric_change(m.group(1)), f'{m.group(1)} -> {numeric_change(m.group(1))}'))
    # identifier substitution: a state variable use replaced by another state variable of the same side
    names = '|'.join(sorted(state, key=len, reverse=True))
    for m in re.finditer(r'(?<![\w.>-])(' + names + r')(_L|_R)?(?![\w])', text):
        if not ok(m.start()):
            continue
        before = text[max(0, m.start() - 8):m.start()]
        after = text[m.end():m.end() + 4]
        if lang == 'c' and (before.endswith('double ') or after.startswith(';')):
            continue
        if lang == 'lean' and (before.endswith('let ') or after.lstrip().startswith(':=')):
            continue
        if lang == 'rkt' and (before.endswith("'state (list ") or text[max(0, m.start() - 40):m.start()].rfind("'state") > text[max(0, m.start() - 40):m.start()].rfind('`')):
            continue
        other = next(s for s in state if s != m.group(1))
        rep = other + (m.group(2) or '')
        res.append(('identifier', m.start(), m.end(), rep, f'{m.group(0)} -> {rep}'))
    return res


def declaration_swap(lang, text, spec, model):
    a, b = spec.state[0], spec.state[1]
    if lang == 'c':
        pat = f'  double {a};\n  double {b};\n'
        new = f'  double {b};\n  double {a};\n'
        anchor = text.find('typedef struct {\n' + pat)
        return None if anchor < 0 else text.replace('typedef struct {\n' + pat, 'typedef struct {\n' + new, 1)
    if lang == 'lean':
        pat = f'  {a} : Real\n  {b} : Real\n'
        i = text.find('structure State where\n' + pat)
        return None if i < 0 else text.replace('structure State where\n' + pat, 'structure State where\n' + f'  {b} : Real\n  {a} : Real\n', 1)
    m = re.search(r"'state \(list '(\w+) '(\w+)", text)
    return None if not m else text[:m.start()] + f"'state (list '{m.group(2)} '{m.group(1)}" + text[m.end():]


def controls(lang, text, spans):
    """Equivalence-preserving edits: (name, new text)."""
    out = []
    ok = (lambda p: True) if lang == 'rkt' else (lambda p: in_spans(p, spans))
    if lang == 'rkt':
        ws = re.sub(r'\(\+ ', '(+\n      ', text, count=3)
        num = text.replace(' 0.5 ', ' 5e-1 ', 1).replace(' 1.0)', ' 1.)', 1)
    elif lang == 'c':
        ws = re.sub(r' \+ ', '  +\n      ', text, count=3)
        num = text.replace('0.5 *', '5e-1 *', 1).replace('- 1.0)', '- 1.)', 1)
    else:
        ws = re.sub(r' \+ ', '  +   ', text, count=3)
        num = text.replace('(1 / 2 : Real)', '(0.5 : Real)', 1).replace(' - 1)', ' - 1.0)', 1)
    out.append(('whitespace', ws))
    out.append(('numeric_syntax', num))
    return out


def classes(rep):
    d = {(c['item'], tuple(c['component']), c['pair']): c['class'] + (':' + c['reason'] if c.get('reason') and c['class'] == 'OPEN' else '')
         + (f"(probe {c['probe']['tested']})" if c.get('probe') and c['class'] == 'OPEN' else '') for c in rep['comparisons']}
    for x in rep['declarations']:
        d[('decl:' + x['item'], (), 'all')] = x['status']
    return d


def outcome(base, rep):
    if rep['errors']:
        return 'PARSE_FAILURE', rep['errors'][:1]
    b, m = classes(base), classes(rep)
    changed = {k: (b.get(k), m.get(k)) for k in set(b) | set(m) if b.get(k) != m.get(k)}
    if any(v[1] and (v[1].startswith('MISMATCH') or v[1] == 'FAIL') for v in changed.values()):
        return 'DETECTED', sorted(f'{k[0]}{list(k[1])} {k[2]}: {v[0]}->{v[1]}' for k, v in changed.items())[:4]
    if any(v[1] and v[1].startswith('OPEN') for v in changed.values()):
        return 'OPEN_ONLY', sorted(f'{k[0]}{list(k[1])} {k[2]}: {v[0]}->{v[1]}' for k, v in changed.items())[:4]
    if changed:
        return 'CHANGED_PASS', sorted(f'{k[0]}{list(k[1])} {k[2]}: {v[0]}->{v[1]}' for k, v in changed.items())[:4]
    return 'SURVIVED', []


def _job(args):
    model, files, kind, new_text, meta = args
    d = tempfile.mkdtemp(prefix='rltmut_')
    try:
        paths = {}
        for k, p in files.items():
            q = os.path.join(d, os.path.basename(p))
            if k == kind:
                open(q, 'w').write(new_text)
            else:
                shutil.copy(p, q)
            paths[k] = q
        try:
            rep = report.build(model, paths['rkt'], paths['lean'], paths['c'])
        except Exception as ex:  # noqa: BLE001  a crash is a parse failure, never a detection
            rep = {'errors': [f'checker exception: {ex!r}'], 'comparisons': [], 'declarations': []}
        return meta, rep
    finally:
        shutil.rmtree(d, ignore_errors=True)


def run(root, models, workers=2):
    results = []
    jobs, bases = [], {}
    for model in models:
        files = {'rkt': f'{root}/specifications/{model}.rkt', 'lean': f'{root}/proofs/{model}.lean', 'c': f'{root}/implementations/{model}.c'}
        spec = M.Spec(open(files['rkt']).read())
        bases[model] = report.build(model, files['rkt'], files['lean'], files['c'])
        cn, ln = covered(spec, model)
        for kind in ('rkt', 'lean', 'c'):
            text = open(files[kind]).read()
            spans = c_spans(text, cn) if kind == 'c' else lean_spans(text, ln) if kind == 'lean' else [(0, len(text))]
            by = {}
            for cat, a, b, rep, desc in sites(kind, text, spans, spec):
                by.setdefault(cat, []).append((a, b, rep, desc))
            for cat in sorted(by):
                rng = random.Random(f'{SEED}:{model}:{kind}:{cat}')
                picks = rng.sample(by[cat], min(K_PER_CATEGORY, len(by[cat])))
                for a, b, rep, desc in picks:
                    line = text.count('\n', 0, a) + 1
                    jobs.append((model, files, kind, text[:a] + rep + text[b:],
                                 {'model': model, 'file': kind, 'category': cat, 'line': line, 'mutation': desc, 'expect': 'DETECTED'}))
            sw = declaration_swap(kind, text, spec, model)
            if sw:
                jobs.append((model, files, kind, sw, {'model': model, 'file': kind, 'category': 'state_order',
                                                      'mutation': f'swap declared order of {spec.state[0]}, {spec.state[1]}', 'expect': 'DETECTED'}))
            for name, new in controls(kind, text, spans):
                if new != text:
                    jobs.append((model, files, kind, new, {'model': model, 'file': kind, 'category': 'control:' + name,
                                                           'mutation': name, 'expect': 'PRESERVED'}))
    with ProcessPoolExecutor(max_workers=workers) as ex:
        for meta, rep in ex.map(_job, jobs):
            base = bases[meta['model']]
            oc, detail = outcome(base, rep)
            if meta['expect'] == 'PRESERVED':
                meta['outcome'] = 'PRESERVED' if oc in ('SURVIVED', 'CHANGED_PASS') else oc
                meta['ok'] = meta['outcome'] == 'PRESERVED'
            else:
                key = (meta['model'], meta['file'], meta.get('line'), meta['mutation'])
                if oc == 'OPEN_ONLY' and key in EQUIVALENT_MUTANTS:
                    oc = 'EQUIVALENT_MUTANT'; meta['justification'] = EQUIVALENT_MUTANTS[key]
                meta['outcome'] = oc
                meta['ok'] = oc in ('DETECTED', 'EQUIVALENT_MUTANT')
            meta['detail'] = detail
            results.append(meta)
    return results
