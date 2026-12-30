-- Snowflake (database_id 14). Main session, 30 Dec. Window as in the SQL.
WITH td AS (SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) lv FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY WHERE year=2026 AND month IN (11,12) AND public_key LIKE '30000F36%' AND session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14' GROUP BY 1)
SELECT os_at_session_created os, IFF(td.lv=1,'legit','other') lab, ANY_VALUE(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',1)) plat_example, ANY_VALUE(LEFT(SPLIT_PART(di_highest_signature_at_session_created,'||',5),60)) ua_example, ANY_VALUE(SPLIT_PART(di_highest_signature_at_session_created,'||',3)) screen_example, COUNT(*) n, COUNT_IF(latest_risk_band='High') high, COUNT_IF(sessions_verified>0) ver
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session=p.session
WHERE session_last_timestamp >= '2026-11-11' AND session_last_timestamp < '2026-11-14 06:00:00' AND session_ts >= '2026-11-11' AND session_ts < '2026-11-14'
 AND public_key LIKE '30000F36%'
 AND REGEXP_LIKE(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',1), '[a-z0-9]{9,13}')
GROUP BY 1,2 ORDER BY n DESC;
