-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
WITH s AS (
  SELECT latest_risk_band risk, os_at_session_created os, latest_browser_detection_brave brave,
    SPLIT_PART(di_highest_signature_at_session_created,'||',4) dp,
    SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',3),'::',2) phys
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13' AND session_last_timestamp < '2026-11-14 06:00:00' AND session_ts >= '2026-11-13' AND session_ts < '2026-11-14'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0),
f AS (SELECT s.*, SPLIT_PART(dp,'::',1) plat, TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) cores, SPLIT_PART(dp,'::',10) tp FROM s WHERE dp LIKE '%::%')
SELECT 'cores by platform' what, plat AS grp, IFF(brave,'brave','not brave') sub, cores::STRING val, COUNT(*) n, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) hi
FROM f WHERE plat IN ('Win32','MacIntel','iPhone','iPad','Linux x86_64','Linux aarch64','Linux armv81','Linux armv8l') GROUP BY ALL HAVING COUNT(*) >= 30
UNION ALL
SELECT 'MacIntel touch x screen', tp, os, IFF(phys IN ('1024,768','1080,810','1112,834','1133,744','1180,820','1194,834','1210,834','1366,1024','1376,1032','1024,1366','1032,1376'),'iPad size',phys), COUNT(*), ROUND(100*COUNT_IF(risk='High')/COUNT(*),1)
FROM f WHERE plat='MacIntel' AND tp <> '0' GROUP BY ALL HAVING COUNT(*) >= 5
ORDER BY 1,2,3,5 DESC;
