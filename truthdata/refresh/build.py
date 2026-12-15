"""Daily truthdata refresh. See README.md for the order of steps.
  python3 build.py keys      raw/volume.json (+ raw/names.json)  -> ../keys_30d.json, raw/keys.json
  python3 build.py classify  raw/ttrates.json                    -> ../tt_class.json, ../tt_raw.txt
  python3 build.py page      raw/funnel.json, raw/gap.json, raw/fp.json -> ../funnel_30d.json, ../gap_buckets_30d.json, ../fp_30d.json, ../index.html
"""
import json, os, re, sys, datetime as dt
from sql import EXCLUDE
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, '..'); RAW = os.path.join(H, 'raw')
LOGO = os.path.join(H, 'arkose-labs-logo-colour.svg')  # official asset from the arkose-brand skill
rd = lambda n: json.load(open(os.path.join(RAW, n)))
rows_of = lambda x: x['rows'] if isinstance(x, dict) else x

def keys():
    old = {k[0]: k for k in json.load(open(os.path.join(OUT, 'keys_30d.json')))}
    names = rd('names.json') if os.path.exists(os.path.join(RAW, 'names.json')) else {}
    out, missing = [], []
    for r in rows_of(rd('volume.json')):
        pk = r['public_key']
        if pk in EXCLUDE: continue
        nm = names.get(pk) or (old[pk][1:3] if pk in old else None)
        if not nm: missing.append(pk); nm = [pk, 'Unknown account']
        out.append([pk, nm[0], nm[1], int(r['nonlegit']), int(r['legit']), r['last_date']])
    json.dump(out, open(os.path.join(OUT, 'keys_30d.json'), 'w'), indent=0)
    json.dump([{'pk': k[0]} for k in out], open(os.path.join(RAW, 'keys.json'), 'w'))
    print(f'{len(out)} keys'); print('MISSING NAMES (look up in Dataswan, add to raw/names.json as {pk: [name, account]}, rerun):' if missing else 'all names known', *missing)

def classify():
    rs = rows_of(rd('ttrates.json')); tot = next(r for r in rs if r['tt'] == '_totals')
    L, NL, L2, NL2 = (int(tot[k]) for k in ('lh', 'nh', 'l2', 'n2'))
    out, raw = [], []
    for r in rs:
        if r['tt'] == '_totals' or int(r['nh']) == 0: continue
        lh, nh, l2, n2 = (int(r[k]) for k in ('lh', 'nh', 'l2', 'n2'))
        if l2 + n2 >= 100: lr, nr, basis = l2 / L2 * 100, n2 / NL2 * 100, 'Figma+Payoneer'
        else: lr, nr, basis = lh / L * 100, nh / NL * 100, 'All keys'
        lift = nr / lr if lr > 0 else None
        tier = 'FP-prone' if lr >= 3 or (lift is not None and lift < 2) else 'Strong' if lr == 0 or lift >= 5 else 'Moderate'
        out.append(dict(tt=r['tt'], lr=round(lr, 3), nr=round(nr, 3), lift=None if lift is None else round(lift, 1), basis=basis, tier=tier, nh=nh))
        raw.append(f"{r['tt']} {lh} {nh} {l2} {n2}")
    out.sort(key=lambda t: -t['nh'])
    json.dump(out, open(os.path.join(OUT, 'tt_class.json'), 'w'), indent=0)
    open(os.path.join(OUT, 'tt_raw.txt'), 'w').write('\n'.join(raw) + '\n')
    print({t: sum(1 for x in out if x['tier'] == t) for t in ('Strong', 'Moderate', 'FP-prone')})

def page():
    K = json.load(open(os.path.join(OUT, 'keys_30d.json')))
    F = [[r['public_key'], int(r['nonlegit']), int(r['n']), int(r['ch'] or 0), int(r['ch_ver'] or 0), int(r['tr'] or 0), int(r['tr_ver'] or 0)] for r in rows_of(rd('funnel.json')) if r['public_key'] not in EXCLUDE]
    B = {}
    for r in rows_of(rd('gap.json')):
        if r['public_key'] in EXCLUDE: continue
        B.setdefault(r['public_key'], {})[r['bucket']] = int(r['n'])
    nt = sum(f[5] for f in F if f[1] == 1); nb = sum(sum(d.values()) for d in B.values())
    if nt != nb: sys.exit(f'CHECK FAILED: transparent fraud {nt} in funnel vs {nb} in gap buckets')
    json.dump(F, open(os.path.join(OUT, 'funnel_30d.json'), 'w'))
    json.dump(B, open(os.path.join(OUT, 'gap_buckets_30d.json'), 'w'), indent=0)
    T = json.load(open(os.path.join(OUT, 'tt_class.json')))
    fun = {}
    for r in F: fun.setdefault(r[0], {})['nl' if r[1] == 1 else 'l'] = dict(n=r[2], c=r[3], cv=r[4], t=r[5])
    z = dict(n=0, c=0, cv=0, t=0); rows = []
    for pk, name, acct, _, _, last in K:
        if pk in EXCLUDE: continue
        f = fun.get(pk, {}); b = B.get(pk, {})
        rows.append(dict(pk=pk, name=name, acct=acct, last=last, nl=f.get('nl', z), l=f.get('l', z), b={k: b.get(k, 0) for k in ['strong', 'moderate', 'weak', 'keyonly', 'none', 'holdout']}))
    fpf = os.path.join(RAW, 'fp.json')
    FPC = [{k: (r[k] if k == 'public_key' else int(r[k] or 0)) for k in ('public_key', 'ch', 'fp', 'fp_bad', 'fp_good', 'nofp_good', 'nofp_bad')}
           for r in rows_of(json.load(open(fpf)))] if os.path.exists(fpf) else json.load(open(os.path.join(OUT, 'fp_30d.json')))
    FPC = [r for r in FPC if r['public_key'] not in EXCLUDE]
    json.dump(FPC, open(os.path.join(OUT, 'fp_30d.json'), 'w'), indent=0)
    nm = {k[0]: (k[1], k[2]) for k in K}
    fpc = [dict(pk=r['public_key'], name=nm.get(r['public_key'], (r['public_key'], ''))[0], acct=nm.get(r['public_key'], ('', ''))[1],
                **{k: r[k] for k in ('ch', 'fp', 'fp_bad', 'fp_good', 'nofp_good', 'nofp_bad')}) for r in FPC]
    tts = [{k: t[k] for k in ('tt', 'tier', 'nr', 'lr', 'lift', 'basis', 'nh')} for t in T]
    svg = open(LOGO).read(); svg = svg[svg.find('<svg'):]
    svg = svg.replace('<svg', '<svg role="img" aria-label="Arkose Labs" style="height:28px;width:auto;display:block"', 1)
    today = dt.datetime.now(dt.timezone.utc).date()
    d = lambda x: f'{x.day} {x:%b %Y}'
    data = json.dumps(dict(rows=rows, tts=tts, fpc=fpc), separators=(',', ':')).replace('</', '<\\/')
    s = open(os.path.join(H, 'page.html')).read()
    for a, b in {'__SVG__': svg, '__NKEYS__': str(len(rows)), '__FROM__': d(today - dt.timedelta(days=30)), '__TO__': d(today - dt.timedelta(days=1)),
                 '__ASOFJS__': f'{today.year},{today.month - 1},{today.day}', '__ASOF__': d(today), '__DATA__': data}.items():
        s = s.replace(a, b)
    open(os.path.join(OUT, 'index.html'), 'w').write(s)
    print(f'index.html written: {len(rows)} keys, {nt} transparent fraud sessions')

{'keys': keys, 'classify': classify, 'page': page}[sys.argv[1]]()
