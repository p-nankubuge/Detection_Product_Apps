# Blizzard 9 Nov step-2 check (31 Dec): which single-field rules make the single-field verdict Bad on sessions that
# similarity does NOT put in Band D (the 188 "extra" sessions of step 2). Reads stored query q7a (per-session verdicts + fired single-field rules).
import sys
sys.argv=['x','blizzard-1109']
src=open(__file__.rsplit('/',1)[0]+'/gen_sim2.py').read()
src=src.split("sql=HDR+build")[0]
exec(src)
QID='01c96ec4-0104-9f42-0011-84cf33e2e5f6'
sess=G.sesssql(c,t0,t1)
sess=sess.replace("lab.l AS lab\n","lab.l AS lab, "+ver('2')+" AS v2, fv.RL AS rl\n").replace(
    "LEFT JOIN lab ON lab.k = s.session","LEFT JOIN lab ON lab.k = s.session JOIN TABLE(RESULT_SCAN('"+QID+"')) fv ON fv.SID = s.session")
assert "fv.RL" in sess
wl=G.wlsql(c)
TAIL=(", g AS (SELECT IFF(no_score,'n',band4) AS b, r.rl, r.risk, r.verified, r.lab FROM sess_raw r JOIN t ON t.h = r.h WHERE r.v2 = 'B')\n"
      "SELECT LISTAGG(b||' | '||rl||' | '||n||' '||hi||' '||vf||' '||nl, ' ## ') WITHIN GROUP (ORDER BY b, n DESC) AS r FROM (SELECT b, rl, COUNT(*) AS n, COUNT_IF(risk='High') AS hi, COUNT_IF(verified) AS vf, COUNT_IF(lab='N') AS nl FROM g GROUP BY 1,2)\n")
HDR=f"""-- Blizzard 9 Nov: sessions whose single-field verdict is Bad, by similarity band and the single-field rules that fired.
-- Field verdicts + rules: stored result of q7a ({QID}). Output item: band | rules | sessions High verified fraud-labelled.
"""
sql=HDR+build(G.labsql(c,t0,t1), sess, wl, TAIL, G.CUTS)
open('q7b_blizzard_step2_rules.sql','w').write(sql)
m=G.execmin(sql); open(G.SP+'q7b_min.sql','w').write(m); print(len(m))
