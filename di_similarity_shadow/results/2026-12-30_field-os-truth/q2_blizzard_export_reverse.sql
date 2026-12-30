-- OS + OS version groups vs truth data, REVERSE route (used for Blizzard ROW Registration K2 sessions created 2026-11-09 12:00 -> 2026-11-12 00:00 UTC).
-- Snowflake (database_id 14). Same rule definitions as q1_main_template.sql. Instead of passing labels in, this exports:
--   G rows: aggregated counts per day x rule-flag code x Android bin (sessions, High, verified, challenged, challenged-not-solved);
--   X rows: for every session NOT in the two big neutral groups (all flags 0 and Android bin 'x' (not Android) or '10'),
--           the first 6 hex chars of MD5(session id), grouped by day x code. These are joined locally (scratchpad only) to the
--           Athena truth-data label prefixes (same 6-hex MD5 prefix). Labels not matched to an exported prefix fall in the neutral
--           groups ('x' or Android 10), which are therefore reported together for these chunks.
-- Reference k7 / kd / nd as in q1 (1-in-64 sample of all keys except synthetics), computed per target day.
WITH ref AS (
  SELECT TO_DATE(session_ts) AS d, COALESCE(os_at_session_created,'~') AS os, COALESCE(os_version_at_session_created,'~') AS v, public_key AS pk, COUNT(*) AS n
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-02 00:00:00' AND session_last_timestamp < '2026-11-12 06:00:00'
    AND session_ts >= '2026-11-02 00:00:00' AND session_ts < '2026-11-12 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0
  GROUP BY 1,2,3,4),
tg AS (SELECT column1::DATE AS t FROM VALUES ('2026-11-09'),('2026-11-10'),('2026-11-11')),
k7 AS (SELECT tg.t, os, v, COUNT(DISTINCT pk) AS k7 FROM tg JOIN ref ON ref.d >= DATEADD(day,-7,tg.t) AND ref.d < tg.t GROUP BY 1,2,3),
kd AS (SELECT d AS t, os, v, COUNT(DISTINCT pk) AS kd, SUM(n) AS nd FROM ref WHERE d >= '2026-11-09' GROUP BY 1,2,3),
s AS (
  SELECT TO_DATE(x.session_ts) AS t, LEFT(MD5(x.session),6) AS h, COALESCE(x.os_at_session_created,'~') AS os, COALESCE(x.os_version_at_session_created,'~') AS v,
    x.latest_risk_band AS risk, (x.sessions_verified > 0) AS ver, (x.was_challenged > 0) AS ch, COALESCE(x.sessions_solved > 0, FALSE) AS solved
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY x
  WHERE x.public_key = 'E8A75615-1CBA-5DFF-8032-D16BCF234E10'
    AND x.session_last_timestamp >= '2026-11-09 12:00:00' AND x.session_last_timestamp < '2026-11-12 06:00:00'
    AND x.session_ts >= '2026-11-09 12:00:00' AND x.session_ts < '2026-11-12 00:00:00'),
s2 AS (
  SELECT s.*, TRY_TO_NUMBER(SPLIT_PART(s.v,'.',1)) AS maj, COALESCE(TRY_TO_NUMBER(NULLIF(SPLIT_PART(s.v,'.',2),'')),0) AS mnr,
    (s.v IN ('~','','--')) AS nov, COALESCE(k7.k7,0) AS k7, COALESCE(kd.kd,0) AS kd, COALESCE(kd.nd,0) AS nd
  FROM s LEFT JOIN k7 ON k7.t = s.t AND k7.os = s.os AND k7.v = s.v LEFT JOIN kd ON kd.t = s.t AND kd.os = s.os AND kd.v = s.v),
f AS (
  SELECT t, h, risk, ver, ch, solved,
    IFF(os IN ('~','','--'),1,0)
    ||IFF(nov AND os IN ('Windows','OS X','macOS','Mac OS','iOS','iPadOS','Android'),1,0)
    ||IFF(os = 'Windows' AND v = '11',1,0)
    ||IFF(os = 'Android' AND NOT nov AND NOT COALESCE((maj = 4 AND mnr BETWEEN 0 AND 4) OR (maj = 5 AND mnr <= 1) OR (maj = 6 AND mnr = 0) OR (maj IN (7,8) AND mnr <= 1) OR (maj BETWEEN 9 AND 17), FALSE),1,0)
    ||IFF(os = 'Windows' AND v IN ('XP','Vista','7','8','8.1','Server 2003'),1,0)
    ||IFF(os = 'Android' AND REGEXP_LIKE(v, '(9|1[0-9])\\.0\\.0'),1,0)
    ||IFF(NOT nov AND os NOT IN ('~','','--') AND k7 < 20,1,0)
    ||IFF(os NOT IN ('~','','--') AND kd <= 5 AND nd >= 50,1,0)
    ||'|'||CASE WHEN os <> 'Android' THEN 'x' WHEN nov OR maj IS NULL THEN 'na' WHEN maj <= 8 THEN '<=8' WHEN maj >= 14 THEN '14+' ELSE maj::VARCHAR END AS code
  FROM s2)
SELECT 'G' AS t, t||'|'||code||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(ver)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT solved) AS r FROM f GROUP BY t, code
UNION ALL
SELECT 'X', t||'|'||code||'|'||LISTAGG(h, ',') WITHIN GROUP (ORDER BY h) FROM f WHERE code NOT IN ('00000000|x','00000000|10') GROUP BY t, code
