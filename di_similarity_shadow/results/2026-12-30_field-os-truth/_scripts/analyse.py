# Aggregates the saved raw outputs (no session IDs) into per-rule and per-final-group label tables.
# Inputs: raw/q1_figma_2026-11-06.txt, raw/q1_figma_2026-11-13.txt, raw/q1_blizzard_2026-11-09_00-12.txt (label-in route, G rows
#         flags|abin|label|n|High|verified|challenged|chal_not_solved), raw/q2_blizzard_reverse_2026-11-09_12-24_to_11.txt (reverse route).
import os, collections, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'raw') + '/'
FL = ['B1 no OS', 'B2 no version (Win/macOS/iOS/iPadOS/Android)', 'B3 Windows "11"', 'B4 Android version never released',
      'S1 obsolete Windows (XP/Vista/7/8/8.1/Server 2003)', 'S2 Android x.0.0 (major>=9)', 'S3 unknown version (<20 keys in prior 7d)',
      'S4 concentrated (<=5 keys that day, >=50 sampled)']
recs = []  # key, day, flags, abin, n, high, ver, ch, cns, L, N   (N None = unknown for that row)
def q1(fn, key, day):
    agg = collections.defaultdict(lambda: [0]*7)
    for line in open(R + fn):
        p = line.strip().split('|')
        if p[0] != 'G': continue
        f, b, lb, n, hi, ve, ch, cns = p[1:9]
        a = agg[(f, b)]; a[0] += int(n); a[1] += int(hi); a[2] += int(ve); a[3] += int(ch); a[4] += int(cns)
        if lb == 'L': a[5] += int(n)
        if lb == 'N': a[6] += int(n)
    for (f, b), a in agg.items(): recs.append([key, day, f, b] + a)
q1('q1_figma_2026-11-06.txt', 'Figma', '2026-11-06'); q1('q1_figma_2026-11-13.txt', 'Figma', '2026-11-13')
q1('q1_blizzard_2026-11-09_00-12.txt', 'Blizzard', '2026-11-09a')
neutral_N = {}
for line in open(R + 'q2_blizzard_reverse_2026-11-09_12-24_to_11.txt'):
    if line.startswith('#'): continue
    p = line.strip().split('|')
    if p[0] == 'TOTAL':
        neutral_N[p[1]] = int(p[5].split('=')[1]); continue
    day, f, b, n, hi, ve, ch, cns, m = p
    recs.append(['Blizzard', day if day != '2026-11-09' else '2026-11-09b', f, b, int(n), int(hi), int(ve), int(ch), int(cns), 0, None if m == '-' else int(m)])
# rows with unknown N (neutral groups on reverse days): their N total is known only jointly
def pct(a, b): return f"{100*a/b:.1f}" if b else "-"
def rough(n): return " (rough, <30)" if n < 30 else ""
def stats(rows):
    s = [sum(r[i] for r in rows) for i in range(4, 10)]
    Nknown = all(r[10] is not None for r in rows)
    N = sum(r[10] for r in rows if r[10] is not None)
    return s, N, Nknown
def table(title, sel, keys=('Figma', 'Blizzard')):
    print(f"\n### {title}")
    for key in keys:
        allr = [r for r in recs if r[0] == key]
        base, baseN, _ = stats(allr)
        if key == 'Figma': base[5] += 384
        baseN += sum(v for d, v in neutral_N.items()) if key == 'Blizzard' else 0
        days = sorted(set(r[1] for r in allr))
        for day in days + ['pooled']:
            rows = [r for r in allr if (day == 'pooled' or r[1] == day) and sel(r)]
            if not rows: print(f"{key} {day}: 0 sessions"); continue
            (n, hi, ve, ch, cns, L), N, Nk = stats(rows)
            if n == 0: continue
            line = f"{key} {day}: sessions {n}, High {pct(hi,n)}%, verified {ve}, challenged {ch} (not solved {pct(cns,ch)}%)"
            if key == 'Figma' and title.startswith('FINAL Good') and day in ('2026-11-06', 'pooled'): L += 384; N += 22
            if key == 'Blizzard' and title.startswith('FINAL Good'):
                N += sum(v for d, v in neutral_N.items() if day == 'pooled' or day[:10] == d and day != '2026-11-09a'); Nk = True
            if key == 'Figma':
                lab = L + N
                line += f" | Legit {L}, Nonlegit {N}, Nonlegit share of labelled {pct(N,lab)}%{rough(lab)} | FP cost: {pct(L, base[5])}% of all Legit labels ({L}/{base[5]})"
            else:
                line += f" | Nonlegit {N}{'' if Nk else ' (+unknown share of neutral labels)'}, label rate {pct(N,ve)}% of verified{rough(N)}"
            print(line)
    # baselines
def baselines():
    print("\n### Key baselines")
    for key in ('Figma', 'Blizzard'):
        allr = [r for r in recs if r[0] == key]
        for day in sorted(set(r[1] for r in allr)) + ['pooled']:
            rows = [r for r in allr if day == 'pooled' or r[1] == day]
            (n, hi, ve, ch, cns, L), N, _ = stats(rows)
            if key == 'Blizzard': N += neutral_N.get(day[:10], 0) if day != 'pooled' and day != '2026-11-09a' else (sum(neutral_N.values()) if day == 'pooled' else 0)
            if key == 'Figma' and day in ('2026-11-06', 'pooled'): L += 384; N += 22
            extra = f"Legit {L}, Nonlegit {N}, Nonlegit share {pct(N, L+N)}%" if key == 'Figma' else f"Nonlegit {N}, label rate {pct(N, ve)}% of verified"
            print(f"{key} {day}: sessions {n}, High {pct(hi,n)}%, verified {ve} ({pct(ve,n)}%), challenged-not-solved {pct(cns,ch)}% | {extra}")
baselines()
for i, name in enumerate(FL): table(name, lambda r, i=i: r[2][i] == '1')
for b in ['<=8', '9', '10', '11', '12', '13', '14+', 'na']: table(f"Android bin {b} (no other flag considered)", lambda r, b=b: r[3] == b)
def bad(r): return '1' in r[2][:4]
def susp(r, cut):
    # Android "10" is the frozen value of Chrome's reduced UA, so it is never treated as obsolete.
    try: obs = r[3] not in ('x', 'na', '10') and (r[3] == '<=8' or (r[3] != '14+' and int(r[3]) <= cut))
    except ValueError: obs = False
    return not bad(r) and ('1' in r[2][4:] or obs)
for cut in (8, 9, 11, 12):
    table(f"FINAL Bad (B1-B4)", bad) if cut == 8 else None
    table(f"FINAL Suspicious, Android obsolete cut-off <= {cut}", lambda r, c=cut: susp(r, c))
    table(f"FINAL Good/neutral, Android cut-off <= {cut}", lambda r, c=cut: not bad(r) and not susp(r, c))
