"""Compare today's DI, similarity (T0), per-field verdict (D-33) and the combination.
Reads raw/q4_<name>_result.txt. Each item: KEY n high verified.
KEY: [dict code 6=63,5=31,4=15,3=7,2=3,1=1,0=-1][T0 band A/B/C/D/n][verdict B/S/M/O/-][label L/N/-]
"""
import sys, collections
NAMES = [('figma-1106','Figma Registration K2, 6 Nov'),('figma-1113','Figma Registration K2, 13 Nov'),('blizzard-1109','Blizzard ROW Registration K2, 9 Nov')]
DOWN = {'A':'B','B':'C','C':'D','D':'D','n':'n'}
def comb(band, v, medium_down=False):
    if band == 'n': return 'n'
    if v == 'B': return 'D'
    if v == 'S': return 'C' if band in 'AB' else band
    if v == 'M' and medium_down: return DOWN[band]
    return band
RULES = [
 ('DI today: dict below 63', lambda d,b,v: d != '6'),
 ('DI today: dict 3 or lower', lambda d,b,v: d in '012'),
 ('Similarity alone: Band D', lambda d,b,v: b == 'D'),
 ('Similarity alone: Band C or D', lambda d,b,v: b in 'CD'),
 ('Field checks alone: Bad', lambda d,b,v: v == 'B'),
 ('Field checks alone: Bad or Strong', lambda d,b,v: v in 'BS'),
 ('Combined: Band D', lambda d,b,v: comb(b,v) == 'D'),
 ('Combined: Band C or D', lambda d,b,v: comb(b,v) in 'CD'),
 ('Combined (Medium = one band down): Band C or D', lambda d,b,v: comb(b,v,True) in 'CD'),
]
def load(n):
    rows=[]
    for it in open(f'raw/q4_{n}_result.txt').read().strip().split(';'):
        k,a,h,f = it.split(); rows.append((k,int(a),int(h),int(f)))
    return rows
def pct(a,b): return f'{100*a/b:.1f}%' if b else 'n/a'
out=[]
for n,title in NAMES:
    R=load(n); T=sum(r[1] for r in R); TH=sum(r[2] for r in R)
    L=sum(r[1] for r in R if r[0][3]=='L'); N=sum(r[1] for r in R if r[0][3]=='N')
    NV=sum(r[3] for r in R if r[0][3]=='N')
    out.append(f'\n### {title}\n\n{T:,} sessions, {TH:,} High ({pct(TH,T)}). Labels: {L:,} genuine (Legit), {N:,} fraud (Nonlegit), of which {NV:,} were let through (verified).\n')
    out.append('| Rule | Sessions flagged | Share of all sessions | High-risk rate of flagged | Genuine flagged | Genuine flagged % | Fraud flagged | Fraud flagged % | Let-through fraud flagged | Let-through fraud flagged % |')
    out.append('|---|---|---|---|---|---|---|---|---|---|')
    for name,f in RULES:
        S=[r for r in R if f(r[0][0],r[0][1],r[0][2])]
        s=sum(r[1] for r in S); h=sum(r[2] for r in S)
        l=sum(r[1] for r in S if r[0][3]=='L'); nn=sum(r[1] for r in S if r[0][3]=='N'); nv=sum(r[3] for r in S if r[0][3]=='N')
        out.append(f'| {name} | {s:,} | {pct(s,T)} | {pct(h,s)} | {l if L else "n/a"} | {pct(l,L) if L else "n/a"} | {nn} | {pct(nn,N)} | {nv} | {pct(nv,NV)} |')
    # disagreement table: dict group x combined band
    out.append('\nWhere they disagree (sessions, then High-risk rate):\n')
    out.append('| Group | Sessions | High-risk rate | Genuine | Fraud |')
    out.append('|---|---|---|---|---|')
    G=collections.OrderedDict([
     ('Dict 63, similarity Band A, fields Good (everyone agrees: fine)', lambda d,b,v: d=='6' and b=='A' and v in 'MO'),
     ('Dict 63 (DI says fine), but fields say Bad', lambda d,b,v: d=='6' and v=='B'),
     ('Dict 63 (DI says fine), but fields say Strong', lambda d,b,v: d=='6' and v=='S'),
     ('Dict 63 (DI says fine), but similarity says Band D', lambda d,b,v: d=='6' and b=='D'),
     ('Dict 3 or lower (DI suspicious), but Band A and fields Good', lambda d,b,v: d in '012' and b=='A' and v in 'MO'),
     ('Dict 3 or lower, and combined Band D', lambda d,b,v: d in '012' and comb(b,v)=='D'),
     ('Fields Bad but similarity Band A or B', lambda d,b,v: v=='B' and b in 'AB'),
     ('Similarity Band D but fields Good', lambda d,b,v: b=='D' and v in 'MO'),
    ])
    for name,f in G.items():
        S=[r for r in R if f(r[0][0],r[0][1],r[0][2])]
        s=sum(r[1] for r in S); h=sum(r[2] for r in S)
        l=sum(r[1] for r in S if r[0][3]=='L'); nn=sum(r[1] for r in S if r[0][3]=='N')
        out.append(f'| {name} | {s:,} | {pct(h,s)} | {l if L else "n/a"} | {nn} |')
    miss=sum(r[1] for r in R if r[0][2]=='-'); ns=sum(r[1] for r in R if r[0][1]=='n')
    out.append(f'\nNo field verdict (session not in the field-check result): {miss}. No similarity score: {ns}.')
print('\n'.join(out))
