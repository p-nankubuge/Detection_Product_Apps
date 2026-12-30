# Aggregates raw/q6_rules_by_label_snowflake_td.txt (aggregated rows only) into per-rule and final-group tables.
import os, collections
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'raw', 'q6_rules_by_label_snowflake_td.txt')
rows = []
for line in open(R).read().splitlines()[1:]:
    k, d, code, lb, *v = line.split('|'); rows.append((k, d, code, lb, list(map(int, v))))
RULES = ['J1 malformed', 'J2 missing', 'J3 TLS<=1.1', 'J4 SNI=IP', 'J5 no ALPN (00)', 'J6 ALPN h1', 'J7 counts outside range',
         'J8 unknown (<20 keys, prior 7d)', 'J9 concentrated (<=5 keys, >=50 sampled)', 'Jx ALPN not h1/h2/h3/00']
def p(a, b): return f"{100*a/b:.1f}" if b else "-"
def stat(sel, key, day=None):
    t = [0]*6; L = N = 0
    for k, d, code, lb, v in rows:
        if k != key or (day and d != day) or not sel(code): continue
        for i in range(6): t[i] += v[i]
        if lb == 'L': L += v[0]
        if lb == 'N': N += v[0]
    return t, L, N
base = {k: stat(lambda c: True, k) for k in ('Figma', 'Blizzard')}
days = {k: sorted(set(d for kk, d, *_ in rows if kk == k)) for k in base}
def line(name, sel):
    out = [f"\n### {name}"]
    for key in ('Figma', 'Blizzard'):
        for day in days[key] + [None]:
            (n, hi, ve, ch, cns, va), L, N = stat(sel, key, day)
            if day and n == 0: continue
            lab = f"{day or 'pooled'}"
            s = f"{key} {lab}: sessions {n}, High {p(hi,n)}%, verified {ve}, unverified {n-ve}, challenged {ch} (not solved {p(cns,ch)}%)"
            if key == 'Figma':
                bL = stat(lambda c: True, key, day)[1]
                s += f" | Legit {L}, Nonlegit {N}, unlabelled {n-L-N} | share of all Legit labels hit {p(L,bL)}% ({L}/{bL}) | Nonlegit share of labelled {p(N,L+N)}%{' (rough, <30)' if L+N < 30 else ''}"
            else:
                s += f" | Nonlegit {N}, unlabelled {n-N} | label rate {p(N,ve)}% of verified{' (rough, <30 verified)' if ve < 30 else ''}"
            out.append(s)
    print('\n'.join(out))
print("## Baselines")
line('All sessions', lambda c: True)
for i, r in enumerate(RULES): line(r, lambda c, i=i: c[i] == '1')
bad = lambda c: c[0] == '1' or c[2] == '1' or c[3] == '1'
sus = lambda c: not bad(c) and (c[8] == '1')
print("\n## Final groups (proposal: Bad = J1|J3|J4; Suspicious = J9; everything else Neutral)")
line('FINAL Bad', bad); line('FINAL Suspicious', sus); line('FINAL Neutral', lambda c: not bad(c) and not sus(c))
print("\n## Alternative Suspicious sets for comparison")
line('ALT J5 or J6 (no ALPN or h1)', lambda c: c[4] == '1' or c[5] == '1')
line('ALT J8 and not J5/J6', lambda c: c[7] == '1' and c[4] == '0' and c[5] == '0')
line('ALT any rule', lambda c: c != '0000000000')
