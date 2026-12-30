-- Uber SMS K1 baseline per device class and window: share of challenged-and-verified sessions that carry a genuine label.
-- Needed because the share differs a lot by class and window (mobile 0.63% Nov vs 26% Dec). Main session, 30 Dec. No sample.
WITH td AS (SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year=2026 AND month IN (11,12) AND public_key LIKE '30000F36%'
  AND ((session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14') OR (session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05')) GROUP BY 1)
SELECT IFF(p.session_ts < '2026-12-01','1 Nov 11-13','2 Dec 2-4') AS win,
 CASE WHEN p.os_at_session_created IN ('iOS','iPadOS','Android') THEN 'mobile' WHEN p.os_at_session_created IN ('Windows','OS X','Linux','GNU/Linux','Ubuntu','Chrome OS') THEN 'desktop' ELSE 'other' END AS cls,
 COUNT(*) AS sessions, COUNT_IF(COALESCE(p.was_challenged,0)=1) AS challenged, COUNT_IF(COALESCE(p.was_challenged,0)=1 AND p.sessions_verified>0) AS chal_verified,
 ROUND(100*COUNT_IF(COALESCE(p.was_challenged,0)=1 AND p.sessions_verified>0)/NULLIF(COUNT_IF(COALESCE(p.was_challenged,0)=1),0),2) AS chal_pass_pct,
 COUNT_IF(td.lv=1 AND COALESCE(p.was_challenged,0)=1 AND p.sessions_verified>0) AS legit_chal_verified,
 ROUND(100*COUNT_IF(td.lv=1 AND COALESCE(p.was_challenged,0)=1 AND p.sessions_verified>0)/NULLIF(COUNT_IF(COALESCE(p.was_challenged,0)=1 AND p.sessions_verified>0),0),2) AS legit_pct_of_chal_verified
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session=p.session
WHERE p.public_key LIKE '30000F36%' AND ((p.session_last_timestamp >= '2026-11-11' AND p.session_last_timestamp < '2026-11-14 06:00:00' AND p.session_ts >= '2026-11-11' AND p.session_ts < '2026-11-14')
  OR (p.session_last_timestamp >= '2026-12-02' AND p.session_last_timestamp < '2026-12-05 06:00:00' AND p.session_ts >= '2026-12-02' AND p.session_ts < '2026-12-05'))
GROUP BY 1,2 ORDER BY 1,2;
