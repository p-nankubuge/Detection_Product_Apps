-- Keys with truth-data labels in November 2026. Snowflake (database_id 14). Main session, 30 Dec.
WITH t AS (
  SELECT public_key, arkose_session_id, MAX_BY(is_legit_value, ingest_timestamp) AS lv, MIN(session_create_timestamp) AS ts
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (10, 11, 12)
    AND session_create_timestamp >= '2026-11-01 00:00:00' AND session_create_timestamp < '2026-12-01 00:00:00'
  GROUP BY 1,2)
SELECT public_key, COUNT(*) AS labels, COUNT_IF(lv=1) AS legit, COUNT_IF(lv=0) AS nonlegit, COUNT(DISTINCT TO_DATE(ts)) AS days, MIN(TO_DATE(ts)) AS first_d, MAX(TO_DATE(ts)) AS last_d
FROM t GROUP BY 1 ORDER BY labels DESC LIMIT 60;
