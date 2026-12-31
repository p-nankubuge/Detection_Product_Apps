# Query B v3 (31 Dec): like gen_sim2, for keys without (much) truth data. Adds two proxy labels:
#   F = session is in the sampled is_fp list from Athena arkoselabs.risk_band_assessments (challenged but scored low risk),
#       stored in Snowflake as query FPQ (12-char tail of the session-id prefix);
#   c = challenged (was_challenged > 0) and not in the FP list.
# Usage: python3 gen_sim3.py <name> <field-verdict query id>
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
FPQ='01c96ecb-0104-9f42-0011-84cf33e32852'
K={'att-1201':('FAD1C7FA-A58F-4D30-93D5-87D1A4E3C641',16), 'adobe-1201':('436DD567-5435-4B14-89A6-2F1188E11334',4),
   'aircanada-1201':('8BAAFE0D-A867-4813-96D5-ABAF2C0D9B93',1), 'gitlab-1201':('12D76D4C-5EDF-4EB4-A84D-042C497A9610',1)}
name, QID = sys.argv[1], sys.argv[2]
key, wls = K[name]
c=dict(key=key, day='2026-12-01', wl0='2026-11-24', wlkeys=[key])
t0=G.ts(c['day'],0); t1=G.ts(c['day'],24)
def ver(sfx): return (f"CASE WHEN fv.SID IS NULL THEN '-' WHEN fv.NB{sfx} > 0 OR fv.NS{sfx} >= 2 OR (fv.NS{sfx} = 1 AND fv.NM{sfx} >= 2) OR (fv.PLAT = 'desk' AND fv.NS{sfx} = 1 AND fv.NM{sfx} = 1) THEN 'B'"
     f" WHEN fv.NS{sfx} = 1 OR fv.NM{sfx} >= 3 THEN 'S' WHEN fv.NM{sfx} = 2 THEN 'M' ELSE 'O' END")
sess=G.sesssql(c,t0,t1)
fpx=(f"IFF(SUBSTR(SPLIT_PART(s.session,'.',1),6,12) IN (SELECT T FROM TABLE(RESULT_SCAN('{FPQ}'))),'F',IFF(s.was_challenged > 0,'c','-'))")
sess=sess.replace("lab.l AS lab\n","lab.l AS lab, "+ver('')+" AS v, "+ver('2')+" AS v2, "+fpx+" AS fpc\n").replace(
    "LEFT JOIN lab ON lab.k = s.session","LEFT JOIN lab ON lab.k = s.session JOIN TABLE(RESULT_SCAN('"+QID+"')) fv ON fv.SID = s.session")
assert "RESULT_SCAN('"+QID in sess and "AS fpc" in sess
wl=G.wlsql(c)
if wls > 1:
    wl=wl.replace("AND di_dictionary_num_matched_at_session_created = 63",f"AND di_dictionary_num_matched_at_session_created = 63 AND MOD(ABS(HASH(session)),{wls}) = 0")
    assert f"),{wls}) = 0" in wl
DC="DECODE(r.d,63,'6',31,'5',15,'4',7,'3',3,'2',1,'1','0')"
TAIL=(", g AS (SELECT "+DC+"||IFF(no_score,'n',band4)||r.v||r.v2||COALESCE(r.lab,'-')||r.fpc AS k, r.risk, r.verified FROM sess_raw r JOIN t ON t.h = r.h)\n"
      "SELECT LISTAGG(k||' '||n||' '||hi||' '||vf, ';') WITHIN GROUP (ORDER BY k) AS r FROM (SELECT k, COUNT(*) AS n, COUNT_IF(risk='High') AS hi, COUNT_IF(verified) AS vf FROM g GROUP BY k)\n")
HDR=f"""-- Similarity (T0) x field verdict (all / single-field) x today's dictionary x labels, {name}, key {key}, sessions created {t0} to {t1} UTC.
-- Sessions: those in field-verdict query {QID} (q8a / q8b; AT&T and Adobe = 1/10 sample by session-id digit).
-- Whitelist: Dict 63 signatures {c['wl0']} to {c['day']} on the key itself{f' (1/{wls} sample)' if wls>1 else ''}.
-- Labels: TD (L/N/-) and proxy (F = in sampled Athena is_fp list, stored as query {FPQ}; c = challenged, not in list; - = neither).
-- Output item: dict code + band + verdict(all) + verdict(single) + TD label + proxy label, then sessions, High, verified.
"""
sql=HDR+build(G.labsql(c,t0,t1), sess, wl, TAIL, G.CUTS)
open(f'q9_sim_x_layers_{name}.sql','w').write(sql)
m=G.execmin(sql); open(G.SP+f'q9_{name}_min.sql','w').write(m); print(name,len(m))
