# Query B (31 Dec): the similarity retest's scorer (T0 = current similarity rule, band4) for one key-day, joined to the
# per-session field verdicts stored by q3 (read back with RESULT_SCAN). Output: today dict | similarity band | field verdict | label
# -> sessions | High | verified. Uses the retest generator unchanged except the session source and the output tail.
import sys, os
RT='/home/user/Detection_Product_Apps/di_similarity_shadow/results/2026-12-30_similarity-retest/_scripts'
sys.path.insert(0, RT)
import gen as G
from build import build
import slim
_orig=slim.drop_items
def _safe(m, names):
    for nm in names:
        try: m=_orig(m,[nm])
        except AssertionError: pass   # column only exists in the retest's own output section
    return m
G.drop_items=_safe
QID=sys.argv[2]; name=sys.argv[1]
c=G.DAYS[name]; t0=G.ts(c['day'],0); t1=G.ts(c['day'],24)
VER=("CASE WHEN fv.SID IS NULL THEN '-' WHEN fv.NB > 0 OR fv.NS >= 2 OR (fv.NS = 1 AND fv.NM >= 2) OR (fv.PLAT = 'desk' AND fv.NS = 1 AND fv.NM = 1) THEN 'B'"
     " WHEN fv.NS = 1 OR fv.NM >= 3 THEN 'S' WHEN fv.NM = 2 THEN 'M' ELSE 'O' END")
sess=G.sesssql(c,t0,t1)
sess=sess.replace("lab.l AS lab\n","lab.l AS lab, "+VER+" AS v\n").replace(
    "LEFT JOIN lab ON lab.k = s.session","LEFT JOIN lab ON lab.k = s.session LEFT JOIN TABLE(RESULT_SCAN('"+QID+"')) fv ON fv.SID = s.session")
assert "RESULT_SCAN" in sess and " AS v" in sess
DC="DECODE(r.d,63,'6',31,'5',15,'4',7,'3',3,'2',1,'1','0')"
TAIL=(", g AS (SELECT "+DC+"||IFF(no_score,'n',band4)||r.v||COALESCE(r.lab,'-') AS k, r.risk, r.verified FROM sess_raw r JOIN t ON t.h = r.h)\n"
      "SELECT LISTAGG(k||' '||n||' '||hi||' '||vf, ';') WITHIN GROUP (ORDER BY k) AS r FROM (SELECT k, COUNT(*) AS n, COUNT_IF(risk='High') AS hi, COUNT_IF(verified) AS vf FROM g GROUP BY k)\n")
HDR=f"""-- Similarity (current similarity rule T0) x field checks (D-33 verdict) x today's dictionary, {name}, key {c['key']}, sessions created {t0} to {t1} UTC, all sessions.
-- Core and whitelist exactly as results/2026-12-30_similarity-retest (account dictionary, Dict 63 signatures {c['wl0']} to {c['day']}, keys {', '.join(c['wlkeys'])}).
-- Field verdicts: stored result of q3_field_verdict_per_session.sql (query id {QID}), read with RESULT_SCAN.
-- Verdict: B = Bad (any Bad rule, Strong in 2+ groups, Strong + Medium in 2+ groups, desktop Strong + 1 Medium); S = Strong suspicious (1 Strong group,
--   or Medium in 3+ groups); M = Medium suspicious (Medium in 2 groups); O = no label or 1 Medium; '-' = no field verdict.
-- Output item: dict code (6=63 5=31 4=15 3=7 2=3 1=1 0=-1) + band (A/B/C/D, n = no score) + verdict + label (L legit, N nonlegit, - none), then sessions, High, verified.
"""
sql=HDR+build(G.labsql(c,t0,t1), sess, G.wlsql(c), TAIL, G.CUTS)
open(f'q4_sim_x_fields_{name}.sql','w').write(sql)
m=G.execmin(sql); open(G.SP+f'q4_{name}_min.sql','w').write(m); print(name,len(m))
