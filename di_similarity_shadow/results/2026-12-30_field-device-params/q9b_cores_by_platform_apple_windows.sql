-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
WITH s AS (
  SELECT latest_risk_band risk, latest_browser_detection_brave brave, browser_name_at_session_created br,
    SPLIT_PART(di_highest_signature_at_session_created,'||',4) dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13' AND session_last_timestamp < '2026-11-14 06:00:00' AND session_ts >= '2026-11-13' AND session_ts < '2026-11-14'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0),
f AS (SELECT s.*, SPLIT_PART(dp,'::',1) plat, TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) cores FROM s WHERE dp LIKE '%::%')
SELECT plat, IFF(brave,'brave',IFF(br ILIKE '%safari%','safari','other')) sub, cores, COUNT(*) n, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) hi
FROM f WHERE plat IN ('Win32','MacIntel','iPhone','iPad') GROUP BY ALL HAVING COUNT(*) >= 40 ORDER BY 1,2,4 DESC;
