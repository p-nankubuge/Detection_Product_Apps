-- Examples of the unclear group: Android claim + desktop platform + software GPU (SwiftShader etc.) + touch + phone screen.
-- All keys except synthetics, 13 Nov 2026, 1-in-16 sample. Snowflake (database_id 14). Main session, 30 Dec. Second query (by key) = same filter grouped by public_key, touch points.
WITH s AS (
  SELECT public_key, latest_risk_band AS risk, (sessions_verified>0) AS ver, os_at_session_created AS os,
    SPLIT_PART(di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(di_highest_signature_at_session_created,'||',5) AS ua5,
    SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND os_at_session_created = 'Android'
    AND MOD(ABS(HASH(session)), 16) = 0
), f AS (
  SELECT s.*, SPLIT_PART(dp,'::',1) AS platform, TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS tp,
    LEAST(TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)), TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2))) AS ss
  FROM s
  WHERE (rend ILIKE '%swiftshader%' OR rend ILIKE '%llvmpipe%' OR rend ILIKE '%basic render%' OR rend ILIKE '%vmware%' OR rend ILIKE '%virtualbox%')
)
SELECT platform, tp, SPLIT_PART(scr,'::',2) AS phys_screen, LEFT(rend,60) AS renderer, LEFT(ua5,70) AS ua_part,
  COUNT(*) AS n16, COUNT(DISTINCT public_key) AS keys, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, ROUND(100*COUNT_IF(ver)/COUNT(*),1) AS ver_pct
FROM f
WHERE platform IN ('Win32','Win64','MacIntel','Linux x86_64') AND tp > 0 AND ss < 600
GROUP BY 1,2,3,4,5 ORDER BY n16 DESC LIMIT 40;
