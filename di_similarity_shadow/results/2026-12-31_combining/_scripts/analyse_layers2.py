# Layered value-add on keys without full truth data (31 Dec). Reads raw/q9_<name>_result.txt.
# Item key: dict code + band + verdict(all) + verdict(single) + TD label (L/N/-) + proxy label (F/c/-), then sessions High verified.
#   F = sampled Athena risk_band_assessments is_fp session (challenged although the risk model scored it low) -> "likely genuine" proxy
#   c = challenged, not in the FP sample
import os
D=os.path.dirname(os.path.abspath(__file__))+'/../raw/'
NAMES=[('att-1201','AT&T Consumer Login Web K3, 1 Dec (1/10 sample)'),('adobe-1201','Adobe Sign Up K2, 1 Dec (1/10 sample)'),
       ('aircanada-1201','Air Canada Login K1, 1 Dec'),('gitlab-1201','GitLab Sign Up K1, 1 Dec')]
STEPS=[('Today DI: below 63',lambda d,b,v,v2:d!='6'),('Today DI: dict 3 or lower',lambda d,b,v,v2:d in '012'),
       ('1 Similarity',None),('2 + single-field',None),('3 + cross-field so far',None)]
def flag(step,net,d,b,v,v2):
    bad=('D',) if net=='n' else ('C','D'); vb=('B',) if net=='n' else ('B','S')
    if step==2: return b in bad
    if step==3: return b in bad or v2 in vb
    if step==4: return b in bad or v in vb
def pct(a,b): return f"{100*a/b:.1f}" if b else 'n/a'
out=[]
for nm,title in NAMES:
    p=D+f'q9_{nm}_result.txt'
    out.append(f"\n### {title}\n")
    if not os.path.exists(p): out.append("Not run.\n"); continue
    rows=[]
    for it in open(p).read().strip().split(';'):
        k,n,hi,vf=it.split(); rows.append((k,int(n),int(hi),int(vf)))
    N=sum(r[1] for r in rows); F=sum(r[1] for r in rows if r[0][5]=='F'); C=sum(r[1] for r in rows if r[0][5] in 'Fc')
    L=sum(r[1] for r in rows if r[0][4]=='L'); NL=sum(r[1] for r in rows if r[0][4]=='N')
    H=sum(r[2] for r in rows)
    out.append(f"Sessions: {N:,}. High risk: {pct(H,N)}%. Challenged: {C:,} ({pct(C,N)}%). In the false-positive sample: {F:,}. TD genuine labels: {L:,}. TD fraud labels: {NL:,}.\n")
    for net,label in [('n','Narrow net: flagged = Band D (field verdict Bad)'),('w','Wider net: flagged = Band C or D (field verdict Bad or Strong)')]:
        out.append(f"\n{label}\n\n| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |"
                   +(" TD genuine flagged (of 100) | TD fraud flagged (of 100) |" if L or NL else "")+"\n|---|---:|---:|---:|---:|---:|"+("---:|---:|" if L or NL else "")+"\n")
        prev=None
        for i,(sn,fn) in enumerate(STEPS):
            if net=='w' and i<2: continue
            sel=[r for r in rows if (fn(r[0][0],r[0][1],r[0][2],r[0][3]) if fn else flag(i,net,r[0][0],r[0][1],r[0][2],r[0][3]))]
            n=sum(r[1] for r in sel); hi=sum(r[2] for r in sel); vf=sum(r[3] for r in sel)
            ch=sum(r[1] for r in sel if r[0][5] in 'Fc'); f=sum(r[1] for r in sel if r[0][5]=='F')
            l=sum(r[1] for r in sel if r[0][4]=='L'); nl=sum(r[1] for r in sel if r[0][4]=='N')
            out.append(f"| {sn} | {pct(n,N)}% | {pct(hi,n)}% | {pct(ch,n)}% | {pct(vf,n)}% | {pct(f,F)} ({f} of {F}) |"+(f" {pct(l,L)} | {pct(nl,NL)} |" if L or NL else "")+"\n")
        out.append("\nWhat each step adds:\n\n| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |\n|---|---:|---:|---:|---:|\n")
        for i in (3,4):
            ex=[r for r in rows if flag(i,net,*r[0][:4]) and not flag(i-1,net,*r[0][:4])]
            n=sum(r[1] for r in ex); hi=sum(r[2] for r in ex); ch=sum(r[1] for r in ex if r[0][5] in 'Fc'); f=sum(r[1] for r in ex if r[0][5]=='F')
            out.append(f"| {STEPS[i][0]} | {n:,} | {pct(hi,n)}% | {pct(ch,n)}% | {f} |\n")
print(''.join(out))
