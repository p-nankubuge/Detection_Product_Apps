-- Uber SMS K1 genuine-labelled sessions with iPhone platform and cores != 4 (non-Brave), 11-13 Nov 2026. Main session, 30 Dec.
WITH td AS (SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) lv FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY WHERE year=2026 AND month IN (11,12) AND public_key LIKE '30000F36%' AND session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14' GROUP BY 1)
SELECT os_at_session_created os, browser_name_at_session_created br, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',5)) cores, SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',10) tp, LEFT(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',6),'::',6),50) rend, SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',3),'::',2) phys, latest_risk_band, COUNT(*) n
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p JOIN td ON td.session=p.session AND td.lv=1
WHERE session_last_timestamp >= '2026-11-11' AND session_last_timestamp < '2026-11-14 06:00:00' AND session_ts >= '2026-11-11' AND session_ts < '2026-11-14'
 AND public_key LIKE '30000F36%' AND SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',1)='iPhone'
 AND TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',4),'::',5)) <> 4 AND NOT COALESCE(latest_browser_detection_brave,FALSE)
GROUP BY ALL ORDER BY n DESC;
