# Generates the Snowflake main query for one key x one day (sessions created that day, UTC).
# Usage: python3 gen_main.py KEY DAY [labels_file] > out.sql
#   labels_file (scratchpad only, never in results): lines "L,<6hex>" / "N,<6hex>" = first 6 hex chars of MD5(session id).
# Without labels_file the lab CTE is a placeholder ({LABELS}) so the saved .sql carries no session data.
import sys, datetime as dt
KEY, DAY = sys.argv[1], sys.argv[2]
lab = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] != '-' else None
H0, H1 = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, 24)   # optional session-creation hour range within the day
d = dt.date.fromisoformat(DAY)
T0 = d.isoformat(); T1 = (d + dt.timedelta(days=1)).isoformat(); TL = T1 + ' 06:00:00'
R0 = (d - dt.timedelta(days=7)).isoformat()
S0 = f"{T0} {H0:02d}:00:00"; S1 = f"{T0} {H1:02d}:00:00" if H1 < 24 else f"{T1} 00:00:00"
if lab:
    toks = [l.strip() for l in open(lab) if l.strip()]
    tokN = ','.join(t[2:] for t in toks if t[0] == 'N') or 'zzzzzz'
    tokL = ','.join(t[2:] for t in toks if t[0] == 'L') or 'zzzzzz'
    print('-- checksum', sum(int(t[2:], 16) for t in toks), len(toks), file=sys.stderr)
else:
    tokN, tokL = '{NONLEGIT_PREFIXES}', '{LEGIT_PREFIXES}'
SQL = f"""-- OS + OS version groups vs truth data. Snowflake (database_id 14). Key {KEY}, sessions created {S0} to {S1} (UTC).
-- Reference (all keys except synthetics, 1-in-64 sample by HASH(session)): k7 = distinct keys with the (os, version) in the 7 days
-- before the day ({R0} .. {T0}); kd / nd = distinct keys / sampled sessions with it on the day itself.
-- Labels: Athena truth_data_history labels for sessions created that day, passed as the first 6 hex chars of MD5(session id) + L/N;
-- M row also returns the number of prefixes passed and their checksum (sum of the hex values) to catch copy errors.
-- a prefix shared by 2+ sessions of the key-day is ambiguous and dropped (reported in row M).
-- Output G rows: rule flags | Android bin | label | sessions | High | verified | challenged | challenged-not-solved.
WITH lab AS (SELECT value AS h, 'N' AS l FROM TABLE(SPLIT_TO_TABLE('{tokN}', ','))
  UNION ALL SELECT value, 'L' FROM TABLE(SPLIT_TO_TABLE('{tokL}', ','))),
ref AS (
  SELECT TO_DATE(session_ts) AS d, COALESCE(os_at_session_created,'~') AS os, COALESCE(os_version_at_session_created,'~') AS v,
         public_key AS pk, COUNT(*) AS n
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '{R0} 00:00:00' AND session_last_timestamp < '{TL}'
    AND session_ts >= '{R0} 00:00:00' AND session_ts < '{T1} 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND MOD(ABS(HASH(session)), 64) = 0
  GROUP BY 1,2,3,4),
k7 AS (SELECT os, v, COUNT(DISTINCT pk) AS k7 FROM ref WHERE d < '{T0}' GROUP BY 1,2),
kd AS (SELECT os, v, COUNT(DISTINCT pk) AS kd, SUM(n) AS nd FROM ref WHERE d = '{T0}' GROUP BY 1,2),
s0 AS (
  SELECT session, LEFT(MD5(session),6) AS h, COALESCE(os_at_session_created,'~') AS os, COALESCE(os_version_at_session_created,'~') AS v,
         latest_risk_band AS risk, (sessions_verified > 0) AS ver, (was_challenged > 0) AS ch, COALESCE(sessions_solved > 0, FALSE) AS solved
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE public_key = '{KEY}'
    AND session_last_timestamp >= '{T0} 00:00:00' AND session_last_timestamp < '{TL}'
    AND session_ts >= '{S0}' AND session_ts < '{S1}'),
hc AS (SELECT h, COUNT(*) AS c FROM s0 GROUP BY 1),
s AS (
  SELECT s0.*, IFF(hc.c > 1 AND lab.l IS NOT NULL, 'A', COALESCE(lab.l, '-')) AS lb,
    TRY_TO_NUMBER(SPLIT_PART(s0.v,'.',1)) AS maj, COALESCE(TRY_TO_NUMBER(NULLIF(SPLIT_PART(s0.v,'.',2),'')),0) AS mnr,
    (s0.v IN ('~','','--')) AS nov, COALESCE(k7.k7,0) AS k7, COALESCE(kd.kd,0) AS kd, COALESCE(kd.nd,0) AS nd
  FROM s0 JOIN hc ON hc.h = s0.h LEFT JOIN lab ON lab.h = s0.h
  LEFT JOIN k7 ON k7.os = s0.os AND k7.v = s0.v LEFT JOIN kd ON kd.os = s0.os AND kd.v = s0.v),
f AS (
  SELECT *,
    (os IN ('~','','--')) AS b_noos,
    (nov AND os IN ('Windows','OS X','macOS','Mac OS','iOS','iPadOS','Android')) AS b_nover,
    (os = 'Windows' AND v = '11') AS b_win11,
    (os = 'Android' AND NOT nov AND NOT COALESCE(
        (maj = 4 AND mnr BETWEEN 0 AND 4) OR (maj = 5 AND mnr <= 1) OR (maj = 6 AND mnr = 0) OR (maj IN (7,8) AND mnr <= 1)
        OR (maj BETWEEN 9 AND 17), FALSE)) AS b_never,
    (os = 'Windows' AND v IN ('XP','Vista','7','8','8.1','Server 2003')) AS s_winobs,
    CASE WHEN os <> 'Android' THEN 'x' WHEN nov OR maj IS NULL THEN 'na' WHEN maj <= 8 THEN '<=8' WHEN maj >= 14 THEN '14+' ELSE maj::VARCHAR END AS abin,
    (os = 'Android' AND REGEXP_LIKE(v, '(9|1[0-9])\\\\.0\\\\.0')) AS s_x00,
    (NOT nov AND os NOT IN ('~','','--') AND k7 < 20) AS s_unk,
    (os NOT IN ('~','','--') AND kd <= 5 AND nd >= 50) AS s_conc
  FROM s)
SELECT 'M' AS t, (SELECT COUNT(*)||'|'||SUM(TRY_TO_NUMBER(h,'XXXXXX')) FROM lab)||'|'||COUNT_IF(lb IN ('L','N'))||'|'||COUNT_IF(lb='L')||'|'||COUNT_IF(lb='N')||'|'||COUNT_IF(lb='A')||'|'||COUNT(*)||'|'||COUNT_IF(ver)||'|'||COUNT_IF(risk='High') AS r FROM f
UNION ALL
SELECT 'G', IFF(b_noos,1,0)||IFF(b_nover,1,0)||IFF(b_win11,1,0)||IFF(b_never,1,0)||IFF(s_winobs,1,0)||IFF(s_x00,1,0)||IFF(s_unk,1,0)||IFF(s_conc,1,0)
   ||'|'||abin||'|'||lb||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(ver)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT solved)
  FROM f GROUP BY b_noos, b_nover, b_win11, b_never, s_winobs, s_x00, abin, s_unk, s_conc, lb
UNION ALL
SELECT 'U', os||'|'||v||'|'||IFF(b_never,'B','')||IFF(s_unk,'u','')||IFF(s_conc,'c','')||'|'||MAX(k7)||'|'||MAX(kd)||'|'||MAX(nd)||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(lb='L')||'|'||COUNT_IF(lb='N')
  FROM f WHERE b_never OR s_unk OR s_conc GROUP BY os, v, b_never, s_unk, s_conc QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 40
"""
print(SQL)
