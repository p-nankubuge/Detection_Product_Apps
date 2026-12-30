-- Snowflake (database_id 14). Main session, 30 Dec. Window as in the SQL.
WITH s AS (
  SELECT public_key, latest_risk_band AS risk, SPLIT_PART(di_highest_signature_at_session_created,'||',4) AS dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 64) = 0
    AND dp IS NOT NULL AND dp <> ''),
f AS (SELECT s.*, ARRAY_SIZE(SPLIT(dp,'::')) AS np, SPLIT_PART(dp,'::',1) AS plat, SPLIT_PART(dp,'::',5) AS cores,
   SPLIT_PART(dp,'::',10) AS tp, SPLIT_PART(dp,'::',11) AS tf, SPLIT_PART(dp,'::',12) AS tf2, SPLIT_PART(dp,'::',13) AS fh FROM s)
SELECT 'parts' AS what, np::STRING AS val, COUNT(*) n, COUNT(DISTINCT public_key) keys, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) hi FROM f GROUP BY 1,2
UNION ALL SELECT 'platform', plat, COUNT(*), COUNT(DISTINCT public_key), ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) FROM f GROUP BY 1,2 HAVING COUNT(*) < 2000
UNION ALL SELECT 'cores', cores, COUNT(*), COUNT(DISTINCT public_key), ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) FROM f WHERE NOT (cores IN ('2','4','6','8','10','12','14','16','18','20','22','24','28','32')) GROUP BY 1,2
UNION ALL SELECT 'touch pts|flag11|flag12', tp||'|'||tf||'|'||tf2, COUNT(*), COUNT(DISTINCT public_key), ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) FROM f GROUP BY 1,2
UNION ALL SELECT 'fonthash shape', IFF(REGEXP_LIKE(fh,'[0-9A-F]{5}'),'5 upper hex', REGEXP_REPLACE(REGEXP_REPLACE(fh,'[0-9]','9'),'[a-zA-Z]','x')), COUNT(*), COUNT(DISTINCT public_key), ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) FROM f GROUP BY 1,2
ORDER BY 1, 3 DESC;
