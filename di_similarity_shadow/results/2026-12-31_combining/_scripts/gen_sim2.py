# Query B v2 (31 Dec): similarity (T0) for one key-day, joined to the stored per-session field verdicts of q5a/q5b
# (two verdicts: all rules, and single-field rules only). Output item: KEY sessions high verified, KEY =
# dict code (6=63 5=31 4=15 3=7 2=3 1=1 0=-1) + T0 band (A-D, n = no score) + verdict all rules + verdict single-field only + label (L/N/-).
import sys
RT='/home/user/Detection_Product_Apps/di_similarity_shadow/results/2026-12-30_similarity-retest/_scripts'
sys.path.insert(0, RT)
import gen as G
from build import build
import slim
_orig=slim.drop_items
def _safe(m, names):
    for nm in names:
        try: m=_orig(m,[nm])
        except AssertionError: pass
    return m
G.drop_items=_safe
FIG=['A207F8A1-ED09-4325-ACE6-C8E26A458FBA','955D26AF-E956-4106-A4EF-2F63304776D9']
QA='01c96ea1-0104-9f42-0011-84cf33e13b02'; QB='01c96ea3-0104-9f42-0011-84cf33e16a02'
DAYS={
 'figma-1104':dict(key=FIG[0], day='2026-11-04', wl0='2026-10-28', wlkeys=FIG, q=QA),
 'figma-1106':dict(key=FIG[0], day='2026-11-06', wl0='2026-10-30', wlkeys=FIG, q=QA),
 'figma-1110':dict(key=FIG[0], day='2026-11-10', wl0='2026-11-03', wlkeys=FIG, q=QA),
 'figma-1113':dict(key=FIG[0], day='2026-11-13', wl0='2026-11-06', wlkeys=FIG, q=QA),
 'figma-1117':dict(key=FIG[0], day='2026-11-17', wl0='2026-11-10', wlkeys=FIG, q=QA),
 'blizzard-1109':dict(G.DAYS['blizzard-1109'], q=QA),
 'bumble-1110':dict(key='CC3F2AEA-6C11-493B-A83B-7BA702D7525F', day='2026-11-10', wl0='2026-11-03', wlkeys=['CC3F2AEA-6C11-493B-A83B-7BA702D7525F'], q=QB),
 'uber-1110':dict(key='30000F36-CADF-490C-929A-C6A7DD8B33C4', day='2026-11-10', wl0='2026-11-03', wlkeys=['30000F36-CADF-490C-929A-C6A7DD8B33C4'], q=QB, sample=True),
}
name=sys.argv[1]; c=DAYS[name]; QID=c['q']; t0=G.ts(c['day'],0); t1=G.ts(c['day'],24)
def ver(sfx): return (f"CASE WHEN fv.SID IS NULL THEN '-' WHEN fv.NB{sfx} > 0 OR fv.NS{sfx} >= 2 OR (fv.NS{sfx} = 1 AND fv.NM{sfx} >= 2) OR (fv.PLAT = 'desk' AND fv.NS{sfx} = 1 AND fv.NM{sfx} = 1) THEN 'B'"
     f" WHEN fv.NS{sfx} = 1 OR fv.NM{sfx} >= 3 THEN 'S' WHEN fv.NM{sfx} = 2 THEN 'M' ELSE 'O' END")
sess=G.sesssql(c,t0,t1)
sess=sess.replace("lab.l AS lab\n","lab.l AS lab, "+ver('')+" AS v, "+ver('2')+" AS v2\n").replace(
    "LEFT JOIN lab ON lab.k = s.session","LEFT JOIN lab ON lab.k = s.session JOIN TABLE(RESULT_SCAN('"+QID+"')) fv ON fv.SID = s.session")
wl=G.wlsql(c)
if c.get('sample'):
    # Uber K1: 14-37 million sessions a day. Sessions: q5b already holds only labelled + 1/256 sample, and the inner JOIN keeps those.
    # Whitelist: 1/16 sample of the 7-day Dict 63 sessions (relative frequencies kept; rare signatures can drop out).
    wl=wl.replace("AND di_dictionary_num_matched_at_session_created = 63","AND di_dictionary_num_matched_at_session_created = 63 AND MOD(ABS(HASH(session)),16) = 0")
assert "RESULT_SCAN" in sess
DC="DECODE(r.d,63,'6',31,'5',15,'4',7,'3',3,'2',1,'1','0')"
TAIL=(", g AS (SELECT "+DC+"||IFF(no_score,'n',band4)||r.v||r.v2||COALESCE(r.lab,'-') AS k, r.risk, r.verified FROM sess_raw r JOIN t ON t.h = r.h)\n"
      "SELECT LISTAGG(k||' '||n||' '||hi||' '||vf, ';') WITHIN GROUP (ORDER BY k) AS r FROM (SELECT k, COUNT(*) AS n, COUNT_IF(risk='High') AS hi, COUNT_IF(verified) AS vf FROM g GROUP BY k)\n")
HDR=f"""-- Similarity (T0) x field verdict (all rules, and single-field rules only) x today's dictionary x label, {name}, key {c['key']}, sessions created {t0} to {t1} UTC.
-- Whitelist: Dict 63 signatures {c['wl0']} to {c['day']} on keys {', '.join(c['wlkeys'])}{' (1/16 sample)' if c.get('sample') else ''}.
-- Field verdicts: stored result of query {QID} (q5a / q5b), read with RESULT_SCAN; inner join, so only sessions in that result are scored.
-- Output item: dict code + band + verdict(all) + verdict(single-field) + label, then sessions, High, verified.
"""
sql=HDR+build(G.labsql(c,t0,t1), sess, wl, TAIL, G.CUTS)
open(f'q6_sim_x_layers_{name}.sql','w').write(sql)
m=G.execmin(sql); open(G.SP+f'q6_{name}_min.sql','w').write(m); print(name,len(m))
