-- Snowflake. Android "x.0.0" (major >= 9) examples, all keys except synthetics, sessions created 2026-11-13, 1-in-64 sample.
-- (a) top UA / browser / version combinations
WITH s AS (SELECT public_key, os_version_at_session_created v, browser_name_at_session_created b, browser_version_at_session_created bv,
    LEFT(ua_at_session_created, 230) ua, latest_risk_band r, sessions_verified
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0
    AND os_at_session_created = 'Android' AND REGEXP_LIKE(os_version_at_session_created, '(9|1[0-9])\\.0\\.0'))
SELECT public_key, v, b, bv, ua, COUNT(*) n, COUNT_IF(r='High') hi, COUNT_IF(sessions_verified > 0) ver,
       SUM(COUNT(*)) OVER () tot, COUNT(DISTINCT public_key) OVER () keys
FROM s GROUP BY 1,2,3,4,5 ORDER BY n DESC LIMIT 30;
-- (b) per key: share of the key's Android sessions in x.0.0 format, High % x.0.0 vs other Android, verify
WITH s AS (SELECT public_key, REGEXP_LIKE(os_version_at_session_created, '(9|1[0-9])\\.0\\.0') x00, latest_risk_band r, sessions_verified,
    sessions_verify_attempted, browser_name_at_session_created b
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0 AND os_at_session_created = 'Android'),
k AS (SELECT public_key FROM s WHERE x00 GROUP BY 1)
SELECT s.public_key, COUNT(*) android_n, COUNT_IF(x00) x00_n, ROUND(100*COUNT_IF(x00)/COUNT(*),1) x00_pct,
  ROUND(100*COUNT_IF(x00 AND r='High')/NULLIF(COUNT_IF(x00),0),1) x00_high, ROUND(100*COUNT_IF(NOT x00 AND r='High')/NULLIF(COUNT_IF(NOT x00),0),1) other_high,
  COUNT_IF(x00 AND sessions_verify_attempted>0) x00_va, COUNT_IF(x00 AND sessions_verified>0) x00_ver, LISTAGG(DISTINCT IFF(x00, b, NULL), ',') x00_browsers
FROM s JOIN k USING (public_key) GROUP BY 1 ORDER BY x00_n DESC;
