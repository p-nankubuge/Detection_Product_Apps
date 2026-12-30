-- Uber SMS K1 (30000F36), sessions created 2-4 Dec 2026, mobile OS only: are check-2b sessions challenged, or transparent (no challenge) and verified?
-- Path: WAS_CHALLENGED = 1 -> challenged; else WAS_TRANSPARENT = 1 -> transparent. No sample. Main session, 30 Dec.
WITH td AS (SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year=2026 AND month=12 AND public_key LIKE '30000F36%' AND session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05' GROUP BY 1),
s AS (SELECT p.os_at_session_created AS os, p.latest_risk_band AS risk, p.latest_product_mode AS mode,
  COALESCE(p.was_challenged,0)=1 AS chal, COALESCE(p.was_transparent,0)=1 AS transp, p.sessions_verified>0 AS ver, td.lv,
  SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp
 FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session=p.session
 WHERE p.public_key LIKE '30000F36%' AND p.session_last_timestamp >= '2026-12-02' AND p.session_last_timestamp < '2026-12-05 06:00:00'
   AND p.session_ts >= '2026-12-02' AND p.session_ts < '2026-12-05'),
f AS (SELECT *, os IN ('iOS','iPadOS','Android') AND TRY_TO_NUMBER(SPLIT_PART(dp,'::',10))>0 AND (SPLIT_PART(dp,'::',11)='0' OR SPLIT_PART(dp,'::',12)='0') AND SPLIT_PART(dp,'::',1)<>'--' AS c2b FROM s)
SELECT IFF(c2b,'C2b','other') AS grp, os IN ('iOS','iPadOS') AS ios, mode,
  IFF(chal,'challenged',IFF(transp,'transparent','neither')) AS path,
  COUNT(*) AS sessions, COUNT_IF(ver) AS verified, COUNT_IF(risk='High') AS high, COUNT_IF(lv=1) AS legit_labels
FROM f WHERE os IN ('iOS','iPadOS','Android') GROUP BY 1,2,3,4 ORDER BY 1, sessions DESC;
