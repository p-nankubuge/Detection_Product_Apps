-- Snowflake (database_id 14). Main session, 30 Dec. Window as in the SQL.
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-11 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1, 2),
tk AS (SELECT pk FROM td GROUP BY 1 HAVING COUNT(*) >= 30),
s AS (
  SELECT p.public_key AS pk, p.latest_risk_band AS risk, (p.sessions_verified > 0) AS ver, p.os_at_session_created AS os,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp, td.lv
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session = p.session
  WHERE p.session_last_timestamp >= '2026-11-11 00:00:00' AND p.session_last_timestamp < '2026-11-14 06:00:00'
    AND p.session_ts >= '2026-11-11 00:00:00' AND p.session_ts < '2026-11-14 00:00:00'
    AND p.public_key IN (SELECT pk FROM tk)),
f AS (SELECT s.*, SPLIT_PART(dp,'::',1) AS plat FROM s WHERE dp IS NOT NULL AND dp <> '')
SELECT LEFT(pk,8) AS key8, IFF(plat LIKE 'Linux localhost %','Linux localhost ...', IFF(REGEXP_LIKE(plat,'[a-z0-9]{9,13}'),'<random string>',plat)) AS plat, ANY_VALUE(os) AS os,
  COUNT(*) AS n, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, COUNT_IF(ver) AS v, COUNT_IF(lv=1) AS legit, COUNT_IF(lv=0 AND ver) AS nlv
FROM f
WHERE plat NOT IN ('--','Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5')
GROUP BY 1,2 HAVING COUNT(*) >= 20 OR COUNT_IF(lv IS NOT NULL) > 0 ORDER BY legit DESC, n DESC;
