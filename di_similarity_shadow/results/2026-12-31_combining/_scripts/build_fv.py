"""Query A v2 (31 Dec): per-session field verdict for several key-days in one run, with the
rules split into two layers so each layer's value can be measured:
  layer 2 = single-field rules (UA, BOT, DP, SCR, GL groups; D-21..D-27)
  layer 3 = cross-field combination rules (PLAT, HW, JA4 groups and V* browser-version x OS rules; D-28..D-31)
Output per session: nb/ns/nm over all rules, nb2/ns2/nm2 over layer-2 rules only.
Usage: python3 build_fv.py <marker> <ref_date> <key:day[:s]> ...   (':s' = labelled sessions + 1/256 sample, for huge keys)
"""
import sys, re, datetime
sys.path.insert(0, __file__.rsplit('/',1)[0])
from build_sql import build
mk, ref, kds = sys.argv[1], sys.argv[2], sys.argv[3:]
def nxt(d, n=1): return (datetime.date.fromisoformat(d)+datetime.timedelta(days=n)).isoformat()
parts=[]
for kd in kds:
    k, d, *o = kd.split(':')
    w = f"p.public_key = '{k}' AND p.session_last_timestamp >= '{d}' AND p.session_last_timestamp < '{nxt(d)} 06:00:00' AND p.session_ts >= '{d}' AND p.session_ts < '{nxt(d)}'"
    if o and o[0] == 's':
        w += (f" AND (MOD(ABS(HASH(p.session)),256) = 0 OR p.session IN (SELECT arkose_session_id FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY"
              f" WHERE public_key = '{k}' AND year = 2026 AND month IN ({int(d[5:7])},{int(d[5:7])+1}) AND session_create_timestamp >= '{d}' AND session_create_timestamp < '{nxt(d)}'))")
    parts.append(f"({w})")
k0, d0 = kds[0].split(':')[:2]
sql = build(d0, ref, 'sess', key=k0)
old = f"p.public_key = '{k0}'\n    AND p.di_highest_signature_at_session_created IS NOT NULL AND "
i = sql.index(old); j = sql.index('),', i)
sql = sql[:i] + "p.di_highest_signature_at_session_created IS NOT NULL AND (" + " OR ".join(parts) + ")" + sql[j:]
ps_old = re.search(r"ps AS \(SELECT sid,.*?FROM xs GROUP BY sid\),", sql, re.S).group(0)
ps_new = ("ps AS (SELECT sid, COUNT_IF(g='B') AS nb, COUNT(DISTINCT IFF(g='S',grp,NULL)) AS ns, COUNT(DISTINCT IFF(g='M',grp,NULL)) AS nm,\n"
          "    COUNT_IF(g='B' AND NOT c3) AS nb2, COUNT(DISTINCT IFF(g='S' AND NOT c3,grp,NULL)) AS ns2, COUNT(DISTINCT IFF(g='M' AND NOT c3,grp,NULL)) AS nm2\n"
          "  FROM (SELECT xs.*, grp IN ('PLAT','HW','JA4') OR rid LIKE 'V%' AS c3 FROM xs) GROUP BY sid),")
sql = sql.replace(ps_old, ps_new)
sql = sql.replace("COALESCE(ps.nm,0) AS nm FROM fl", "COALESCE(ps.nm,0) AS nm, COALESCE(ps.nb2,0) AS nb2, COALESCE(ps.ns2,0) AS ns2, COALESCE(ps.nm2,0) AS nm2 FROM fl")
t = sql.index(",\npr AS (")
sql = sql[:t] + f"\nSELECT '{mk}' AS mk, sid, plat, nb, ns, nm, nb2, ns2, nm2 FROM sess"
# drop the unused per-key baseline CTE
sql = re.sub(r",\nkb AS \(SELECT pk, plat, COUNT_IF\(high\)/COUNT\(\*\) AS hr FROM sess GROUP BY 1,2\)", "", sql)
hdr = (f"-- Field checks per session, split into layer 2 (single-field rules) and layer 3 (cross-field rules). Marker {mk}.\n"
       f"-- Key-days (all sessions unless ':s' = labelled + 1/256 sample): {' '.join(kds)}. JA4 family reference: {ref} (1/32 sample, all keys).\n"
       "-- Not read directly: the stored result is read back with RESULT_SCAN by q6.\n")
print(hdr + sql)
