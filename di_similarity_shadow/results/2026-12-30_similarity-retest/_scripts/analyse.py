# Aggregate q1_main_<run>_result.txt into the retest tables (markdown on stdout). Triggers in band / trigger strings: T0 T1 T2 T3 T2r.
import sys, collections, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
T = ['T0', 'T1', 'T2', 'T3', 'T2r']
AGREE = {63: 'A', 31: 'B', 15: 'B', 7: 'C', 3: 'D', 1: 'D', -1: 'D'}; RK = {'A': 1, 'B': 2, 'C': 3, 'D': 4}
def load(run):
    sec = collections.defaultdict(list)
    for line in open(R + f'q1_main_{run}_result.txt'):
        if line.startswith('#') or '#' not in line: continue
        n, b = line.rstrip('\n').split('#', 1)
        sec[n] += [x.split('|') for x in b.split(';')] if b else []
    return sec
def pct(a, b): return f"{a/b:.1%}" if b else "-"
def run(run, labels_legit=True):
    s = load(run); out = []
    X = [(int(r[0]), r[1], *map(int, r[2:])) for r in s['X']]          # d, bb, n, high, ver, ch, chns
    XL = [(int(r[0]), r[1], r[2], int(r[3]), int(r[4])) for r in s['XL']]
    G3 = [(r[0], r[1], r[2], int(r[3]), int(r[4])) for r in s['G3']]
    ADD = [(r[0], r[1], r[2], r[3], int(r[4]), int(r[5])) for r in s['ADD']]
    VF = [(r[0], r[1], int(r[2]), int(r[3]), r[4], r[5], r[6], r[7], int(r[8]), int(r[9])) for r in s['VF']]
    lab_tot, labL, labN = map(int, s['LAB'][0])
    N = sum(x[2] for x in X); scored = sum(x[2] for x in X if x[1][0] != 'n')
    mL = sum(x[3] for x in XL if x[2] == 'L'); mN = sum(x[3] for x in XL if x[2] == 'N')
    ver = sum(x[4] for x in X)
    out.append(f"Sessions {N:,} (scored {scored:,}; verified {ver:,}). Labels in window {lab_tot:,} (Legit {labL:,}, Nonlegit {labN:,}); matched to sessions {mL+mN:,} (Legit {mL:,}, Nonlegit {mN:,}); label share of verified sessions {(mL+mN)/ver:.1%}.")
    res = {}
    rows = []
    for i, t in enumerate(T):
        D = [x for x in X if x[1][i] == 'D']; nD = sum(x[2] for x in D); hD = sum(x[3] for x in D)
        P = [x for x in X if x[1][i] not in 'Dn']; nP = sum(x[2] for x in P); hP = sum(x[3] for x in P)
        g = {}
        for md in ('desk', 'mob'):
            dn = sum(r[3] for r in G3 if r[0] == md and r[1][i] == 'D'); dh = sum(r[4] for r in G3 if r[0] == md and r[1][i] == 'D')
            pn = sum(r[3] for r in G3 if r[0] == md and r[1][i] == 'p'); ph = sum(r[4] for r in G3 if r[0] == md and r[1][i] == 'p')
            g[md] = (dh / dn) / (ph / pn) if dn and pn and ph else float('nan'); g[md+'n'] = (dn, dh, pn, ph)
        LD = sum(x[3] for x in XL if x[2] == 'L' and x[1][i] == 'D'); ND = sum(x[3] for x in XL if x[2] == 'N' and x[1][i] == 'D')
        g1 = sum(x[2] for x in X if x[0] in (1, 3)); g1ab = sum(x[2] for x in X if x[0] in (1, 3) and x[1][i] in 'AB')
        g5 = sum(x[2] for x in X if x[0] == 63); g5a = sum(x[2] for x in X if x[0] == 63 and x[1][i] == 'A')
        m1 = sum(x[2] for x in X if x[0] == -1); m1d = sum(x[2] for x in X if x[0] == -1 and x[1][i] == 'D')
        same = up = down = 0
        for x in X:
            b = x[1][i]
            if b == 'n': continue
            a = AGREE[x[0]]
            if RK[b] == RK[a]: same += x[2]
            elif RK[b] < RK[a]: up += x[2]
            else: down += x[2]
        res[t] = dict(nD=nD, hD=hD, nP=nP, hP=hP, g=g, LD=LD, ND=ND, g1=(g1ab, g1), g5=(g5a, g5), same=same, up=up, down=down)
        rows.append(f"| {t} | {nD:,} ({nD/N:.1%}) | {pct(hD,nD)} vs {pct(hP,nP)} | {g['desk']:.2f}x | {g['mob']:.2f}x | " +
                    (f"{pct(LD,mL)} ({LD}) | " if labels_legit else "") + f"{pct(ND,mN)} ({ND}) | {pct(g1ab,g1)} | {pct(g5a,g5)} | {same/scored:.1%} / {up/scored:.1%} / {down/scored:.1%} |")
    hdr = "| Trigger | Sessions in D | High% in D vs not D | G3 desktop | G3 mobile | " + ("Legit in D | " if labels_legit else "") + "Nonlegit in D | G1 (Dict 1/3 to A/B) | G5 (Dict 63 to A) | same / up / down |"
    out += ["", hdr, "|" + "---|" * (hdr.count('|') - 1)] + rows
    # G3 detail
    out += ["", "G3 detail (Band D by trigger vs not; sessions, High):"]
    for t in T:
        g = res[t]['g']; out.append(f"- {t}: desktop D {g['deskn'][0]:,} ({pct(g['deskn'][1], g['deskn'][0])} High) vs pass {g['deskn'][2]:,} ({pct(g['deskn'][3], g['deskn'][2])}); mobile D {g['mobn'][0]:,} ({pct(g['mobn'][1], g['mobn'][0])}) vs pass {g['mobn'][2]:,} ({pct(g['mobn'][3], g['mobn'][2])})")
    # labels per band
    out += ["", "Labels per band (" + ("Legit / Nonlegit" if labels_legit else "Nonlegit") + "):", "", "| Trigger | A | B | C | D | no score |", "|---|---|---|---|---|---|"]
    for i, t in enumerate(T):
        cells = []
        for b in 'ABCDn':
            l = sum(x[3] for x in XL if x[2] == 'L' and x[1][i] == b); n = sum(x[3] for x in XL if x[2] == 'N' and x[1][i] == b)
            cells.append(f"{l} / {n}" if labels_legit else f"{n}")
        out.append(f"| {t} | " + " | ".join(cells) + " |")
    # what each trigger adds vs T0
    out += ["", "What each trigger adds to Band D vs T0 (desktop; sessions where T0 is not D by trigger and the other trigger is), and removes:", "",
            "| Trigger | Added | High% | Legit | Nonlegit | Unlabelled | Removed (Legit / Nonlegit) |", "|---|---:|---:|---:|---:|---:|---|"]
    for i, t in enumerate(T[1:], 1):
        a = [r for r in ADD if r[1][0] == 'p' and r[1][i] == 'D']; rm = [r for r in ADD if r[1][0] == 'D' and r[1][i] == 'p']
        n = sum(r[4] for r in a); h = sum(r[5] for r in a)
        out.append(f"| {t} | {n:,} | {pct(h,n)} | {sum(r[4] for r in a if r[3]=='L')} | {sum(r[4] for r in a if r[3]=='N')} | {sum(r[4] for r in a if r[3]=='-'):,} | {sum(r[4] for r in rm):,} ({sum(r[4] for r in rm if r[3]=='L')} / {sum(r[4] for r in rm if r[3]=='N')}) |")
    # by part
    out += ["", "Added sessions by part (part letters: a = coarse UAxDP never seen as-is, v = a' version-safe, r = a'r rollout-safe, b = 2+ warnings; a session can carry several):", "",
            "| Trigger | Part that adds it | Sessions | High% | Legit | Nonlegit |", "|---|---|---:|---:|---:|---:|"]
    for i, t in enumerate(T[1:], 1):
        key = {'T1': 'a', 'T2': 'v', 'T3': None, 'T2r': 'r'}[t]
        a = [r for r in ADD if r[1][0] == 'p' and r[1][i] == 'D']
        def part(r):
            if 'b' in r[2]: return 'b (2+ warnings)' if not (key and key in r[2]) else 'both'
            return {'a': "a (coarse UAxDP)", 'v': "a' (version-safe)", 'r': "a'r (rollout-safe)"}[key] if key and key in r[2] else 'c only (SCRxGL as warning)'
        grp = collections.defaultdict(lambda: [0, 0, 0, 0])
        for r in a:
            k = part(r); grp[k][0] += r[4]; grp[k][1] += r[5]
            if r[3] == 'L': grp[k][2] += r[4]
            if r[3] == 'N': grp[k][3] += r[4]
        for k, v in sorted(grp.items()):
            out.append(f"| {t} | {k} | {v[0]:,} | {pct(v[1],v[0])} | {v[2]} | {v[3]} |")
    # version fix
    out += ["", "Version fix: sessions whose browser major is newer than the newest major of that family on the whitelist (same platform group) = fix applies (F);",
            "newer than the newest established major (>= 5% of the family's whitelist sessions) = rollout variant applies (R). Scored sessions only.", "",
            "| Group | Family | Major | WL newest | WL established | F | R | a fires | a' fires | a'r fires | Sessions | High% | Labels L/N |", "|---|---|---:|---:|---:|---|---|---:|---:|---:|---:|---:|---|"]
    agg = collections.defaultdict(lambda: [0, 0, 0, 0, 0, 0, 0])
    for (pg, fam, mj, mx, me, fx, fr, lab, n, h) in VF:
        k = (pg, fam, mj, mx, me, fx[0], fx[1]); v = agg[k]
        v[0] += n; v[1] += h
        if fr[0] == '1': v[2] += n
        if fr[1] == '1': v[3] += n
        if fr[2] == '1': v[4] += n
        if lab == 'L': v[5] += n
        if lab == 'N': v[6] += n
    for k, v in sorted(agg.items(), key=lambda kv: (-int(kv[0][5]), -kv[1][0])):
        out.append(f"| {k[0]} | {k[1]} | {k[2]} | {k[3]} | {k[4]} | {'Y' if k[5]=='1' else '-'} | {'Y' if k[6]=='1' else '-'} | {v[2]} | {v[3]} | {v[4]} | {v[0]:,} | {pct(v[1],v[0])} | {v[5]}/{v[6]} |")
    F = sum(v[0] for k, v in agg.items() if k[5] == '1'); Fd = sum(v[0] for k, v in agg.items() if k[5] == '1' and k[0] != 'Mobile')
    Fv = sum(v[3] for k, v in agg.items() if k[5] == '1' and k[0] != 'Mobile')
    Rr = sum(v[0] for k, v in agg.items() if k[6] == '1'); Rd = sum(v[0] for k, v in agg.items() if k[6] == '1' and k[0] != 'Mobile')
    out.append(f"\nFix applies to {F:,} scored sessions ({Fd:,} desktop-rule groups; a' fires on {Fv:,} of them). Rollout variant applies to {Rr:,} ({Rd:,} desktop-rule groups).")
    WN = s['WN']
    out += ["", "Whitelist newest / established major per platform group and family: " + "; ".join(f"{r[0]} {r[1]} {r[2]}/{r[3]} ({int(r[4]):,})" for r in WN)]
    # crosstab T0 and T2 and T3 (disagreement)
    for i, t in [(0, 'T0'), (2, 'T2'), (3, 'T3')]:
        out += ["", f"Crosstab {t}: today's dict (rows) x new band; n (row %, High%)", "", "| Dict | A | B | C | D | no score | Total |", "|---|---:|---:|---:|---:|---:|---:|"]
        for d in (-1, 1, 3, 7, 15, 31, 63):
            tot = sum(x[2] for x in X if x[0] == d)
            if not tot: continue
            cells = []
            for b in 'ABCDn':
                n = sum(x[2] for x in X if x[0] == d and x[1][i] == b); h = sum(x[3] for x in X if x[0] == d and x[1][i] == b)
                cells.append(f"{n:,} ({n/tot:.0%}; H {h/n:.0%})" if n else "0")
            out.append(f"| {d} | " + " | ".join(cells) + f" | {tot:,} |")
    # G1 by single field
    G1 = collections.defaultdict(lambda: [0] * 7)
    for r in s['G1']:
        dg = r[1] or '(none)'; v = G1[dg]; n = int(r[3]); v[0] += n; v[6] += int(r[4])
        for i in range(5):
            if r[2][i] == 'Y': v[1 + i] += n
    out += ["", "G1 by the single field that differs from the closest device (Dict 1 + 3): field | n | A/B under T0 T1 T2 T3 T2r | High%", "",
            "| Field | n | T0 | T1 | T2 | T3 | T2r | High% |", "|---|---:|---:|---:|---:|---:|---:|---:|"]
    for k, v in sorted(G1.items(), key=lambda kv: -kv[1][0]):
        out.append(f"| {k} | {v[0]:,} | " + " | ".join(pct(v[1+i], v[0]) for i in range(5)) + f" | {pct(v[6], v[0])} |")
    return "\n".join(out), res
if __name__ == '__main__':
    for r in sys.argv[1:]:
        print(f"\n## {r}\n"); print(run(r, labels_legit=not r.startswith('blizzard'))[0])
