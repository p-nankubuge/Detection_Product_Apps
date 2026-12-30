-- Snowflake (database_id 14). Main session, 30 Dec. Window as in the SQL.
SELECT SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',1) AS plat, os_at_session_created AS os, LEFT(SPLIT_PART(di_highest_signature_at_session_created,'||',5),110) AS ua, COUNT(*) n, COUNT_IF(latest_risk_band='High') high
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
WHERE session_last_timestamp >= '2026-11-11' AND session_last_timestamp < '2026-11-14 06:00:00' AND session_ts >= '2026-11-11' AND session_ts < '2026-11-14'
 AND public_key LIKE '30000F36%'
 AND REGEXP_LIKE(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',1), '.*[a-z0-9]{9,13}.*')
 AND os_at_session_created = 'OS X'
GROUP BY 1,2,3 ORDER BY n DESC;
