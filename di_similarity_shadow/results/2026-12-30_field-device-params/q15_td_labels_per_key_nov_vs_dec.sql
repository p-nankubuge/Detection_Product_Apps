-- Truth-data labels per key in the two test windows (sessions created 11-13 Nov vs 2-4 Dec 2026). Main session, 30 Dec.
-- Explains why rule results moved between windows: the label mix changed.
WITH td AS (SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY WHERE year=2026 AND month IN (11,12)
  AND ((session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14') OR (session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05'))
  GROUP BY 1,2),
w AS (SELECT td.pk, IFF(t.session_create_timestamp < '2026-12-01','nov','dec') AS win, td.lv FROM td
  JOIN (SELECT arkose_session_id, MIN(session_create_timestamp) AS session_create_timestamp FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
        WHERE year=2026 AND month IN (11,12)
        AND ((session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14') OR (session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05'))
        GROUP BY 1) t ON t.arkose_session_id = td.session)
SELECT LEFT(pk,8) AS key8, COUNT_IF(win='nov') AS nov_labels, COUNT_IF(win='nov' AND lv=1) AS nov_legit,
  COUNT_IF(win='dec') AS dec_labels, COUNT_IF(win='dec' AND lv=1) AS dec_legit
FROM w GROUP BY 1 HAVING COUNT(*) >= 30 ORDER BY nov_labels + dec_labels DESC;
