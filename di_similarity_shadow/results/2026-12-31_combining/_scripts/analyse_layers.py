"""Step-by-step value of each layer (31 Dec). Reads raw/q6_<name>_result.txt.
Item: KEY sessions high verified; KEY = dict code + T0 band + verdict(all rules) + verdict(single-field rules) + label.
Steps (each step = previous step OR something new):
  S1 similarity: Band D
  S2 + single-field checks: Band D, or single-field verdict Bad
  S3 + cross-field rules built so far (partial step 3): Band D, or verdict (all rules) Bad
Wider net version (Band C or D): Strong verdict also counts (spec: Strong caps the band at C).
Uber: unlabelled sessions are a 1/256 sample, labelled sessions are complete; shares and High rates use unlabelled sessions only there.
"""
import collections, sys
NAMES=[('figma-1104','Figma 4 Nov'),('figma-1106','Figma 6 Nov'),('figma-1110','Figma 10 Nov'),('figma-1113','Figma 13 Nov'),('figma-1117','Figma 17 Nov'),
       ('blizzard-1109','Blizzard 9 Nov'),('bumble-1110','Bumble SMS Mobile 10 Nov'),('uber-1110','Uber SMS 10 Nov')]
def load(n):
    try: txt=open(f'raw/q6_{n}_result.txt').read().strip()
    except FileNotFoundError: return None
    out=[]
    for it in txt.split(';'):
        k,a,h,f=it.split(); out.append((k,int(a),int(h),int(f)))
    return out
STEPS={
 'D':[('Today DI: below 63',lambda d,b,v,w: d!='6'),('Today DI: dict 3 or lower',lambda d,b,v,w: d in '012'),
      ('1 Similarity',lambda d,b,v,w: b=='D'),
      ('2 + single-field',lambda d,b,v,w: b=='D' or w=='B'),
      ('3 + cross-field so far',lambda d,b,v,w: b=='D' or v=='B')],
 'CD':[('1 Similarity',lambda d,b,v,w: b in 'CD'),
      ('2 + single-field',lambda d,b,v,w: b in 'CD' or w in 'BS'),
      ('3 + cross-field so far',lambda d,b,v,w: b in 'CD' or v in 'BS')]}
def stats(R,f,sample):
    S=[r for r in R if f(r[0][0],r[0][1],r[0][2],r[0][3])]
    base=[r for r in R if r[0][4]=='-'] if sample else R
    Sb=[r for r in S if r[0][4]=='-'] if sample else S
    T=sum(r[1] for r in base); s=sum(r[1] for r in Sb); h=sum(r[2] for r in Sb)
    L=sum(r[1] for r in R if r[0][4]=='L'); N=sum(r[1] for r in R if r[0][4]=='N')
    l=sum(r[1] for r in S if r[0][4]=='L'); n=sum(r[1] for r in S if r[0][4]=='N')
    return dict(T=T,s=s,h=h,L=L,N=N,l=l,n=n)
def p(a,b): return f'{100*a/b:.1f}%' if b else 'n/a'
def per100(a,b): return f'{100*a/b:.1f}' if b else 'n/a'
out=[]; pool=collections.defaultdict(lambda: collections.Counter())
for n,title in NAMES:
    R=load(n)
    if R is None: out.append(f'\n### {title}\n\nNot run.\n'); continue
    smp = n.startswith('uber')
    st0=stats(R,lambda *a: True,smp)
    out.append(f'\n### {title}\n\n{"Scored sessions (unlabelled sample, 1/256)" if smp else "Sessions"}: {st0["T"]:,}. Genuine labels: {st0["L"]:,}. Fraud labels: {st0["N"]:,}.\n')
    for net,lab in [('D','Narrow net: flagged = Band D'),('CD','Wider net: flagged = Band C or D')]:
        out.append(f'\n{lab}\n\n| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |\n|---|---:|---:|---:|---:|')
        for name,f in STEPS[net]:
            s=stats(R,f,smp)
            out.append(f'| {name} | {p(s["s"],s["T"])} | {p(s["h"],s["s"])} | {per100(s["l"],s["L"])} | {per100(s["n"],s["N"])} |')
            if n.startswith('figma'):
                c=pool[(net,name)]; c.update(dict(s=s['s'],T=s['T'],h=s['h'],l=s['l'],L=s['L'],n=s['n'],N=s['N']))
        # what each step adds on its own
        out.append(f'\nWhat each step adds (sessions flagged by this step that the step before did not flag):\n\n| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |\n|---|---:|---:|---:|---:|')
        st=[x for x in STEPS[net] if x[0][0] in '123']
        for (pn,pf),(cn,cf) in zip(st,st[1:]):
            s=stats(R,lambda d,b,v,w,cf=cf,pf=pf: cf(d,b,v,w) and not pf(d,b,v,w),smp)
            out.append(f'| {cn} | {s["s"]:,} | {p(s["h"],s["s"])} | {s["l"]} | {s["n"]} |')
out.append('\n### Figma, 5 days pooled\n')
for net,lab in [('D','Narrow net (Band D)'),('CD','Wider net (Band C or D)')]:
    out.append(f'\n{lab}\n\n| Step | Share flagged | High-risk rate | Genuine flagged (of 100) | Fraud flagged (of 100) | Fraud ÷ genuine |\n|---|---:|---:|---:|---:|---:|')
    for name,_ in STEPS[net]:
        c=pool[(net,name)]
        if not c: continue
        r=(c['n']/c['N'])/(c['l']/c['L']) if c['l'] else float('nan')
        out.append(f'| {name} | {p(c["s"],c["T"])} | {p(c["h"],c["s"])} | {per100(c["l"],c["L"])} | {per100(c["n"],c["N"])} | {r:.1f} |')
print('\n'.join(out))
