-- Uber SMS K1 (30000F36) only. Uber labels only challenged sessions (q16 in field-device-params: 0 labels on 19.4M transparent sessions).
-- So for every rule where Uber was the "genuine" exception, compare like with like: among sessions that were CHALLENGED and then VERIFIED,
-- what share carry an Uber genuine label, vs the same share for all Uber sessions (row 'ALL')?
-- Also: how many rule hits went through transparently (no challenge) = what a penalty would actually change.
-- Two windows: sessions created 11-13 Nov and 2-4 Dec 2026. No sample. Main session, 30 Dec.
-- Screen rules are flagged independently here (not first-match as in field-screen q3), so counts can differ slightly from that file.
WITH td AS (
  SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11,12) AND public_key LIKE '30000F36%'
    AND ((session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14') OR (session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05'))
  GROUP BY 1),
s AS (
  SELECT IFF(p.session_ts < '2026-12-01','1 Nov 11-13','2 Dec 2-4') AS win,
    p.os_at_session_created AS os, p.latest_risk_band AS risk, COALESCE(p.latest_browser_detection_brave, FALSE) AS brave,
    COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver, td.lv,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',5) AS ua,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session = p.session
  WHERE p.public_key LIKE '30000F36%'
    AND ((p.session_last_timestamp >= '2026-11-11' AND p.session_last_timestamp < '2026-11-14 06:00:00' AND p.session_ts >= '2026-11-11' AND p.session_ts < '2026-11-14')
      OR (p.session_last_timestamp >= '2026-12-02' AND p.session_last_timestamp < '2026-12-05 06:00:00' AND p.session_ts >= '2026-12-02' AND p.session_ts < '2026-12-05'))),
f AS (
  SELECT s.*,
    SPLIT_PART(dp,'::',1) AS plat, SPLIT_PART(dp,'::',2) AS mob, SPLIT_PART(dp,'::',4) AS cd,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores, SPLIT_PART(dp,'::',8) AS wsql,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS tp, SPLIT_PART(dp,'::',11) AS te, SPLIT_PART(dp,'::',12) AS ts,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',1)) AS aw, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',2)) AS ah,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)) AS w, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2)) AS h,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chrome_major,
    os IN ('iOS','iPadOS','Android') AS mobile_os,
    os IN ('Windows','OS X','Linux','GNU/Linux','Ubuntu','Chrome OS') AS desktop_os
  FROM s),
fl AS (
  SELECT f.*, ARRAY_CONSTRUCT_COMPACT('ALL Uber sessions',
    IFF(plat = '--', 'D1 device_params values missing ("--")', NULL),
    IFF(plat IN ('Windows','Android'), 'D2a platform Windows / Android', NULL),
    IFF(plat = 'Win64', 'D2a platform Win64', NULL),
    IFF(plat <> '--' AND plat NOT IN ('Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5','Windows','Android','Win64') AND NOT plat LIKE 'Linux localhost %', 'D2b platform unknown / random string', NULL),
    IFF(cd = '32', 'D3a colour depth 32', NULL),
    IFF(cores = 1, 'D4b cores = 1', NULL),
    IFF(cores BETWEEN 3 AND 63 AND MOD(cores,2) = 1, 'D4c odd cores 3-63', NULL),
    IFF(tp = 1, 'D5b exactly 1 touch point', NULL),
    IFF(os = 'Android' AND plat LIKE 'Linux a%' AND tp = 0, 'C1b Android, 0 touch points', NULL),
    IFF(mob = '1' AND tp = 0 AND NOT (plat IN ('iPhone','iPod touch','iPad') OR (os = 'Android' AND plat LIKE 'Linux a%')), 'C1c mobile flag, 0 touch points', NULL),
    IFF(mobile_os AND tp > 0 AND (te = '0' OR ts = '0') AND plat <> '--', 'C2b phone: touch points, touch events off', NULL),
    IFF(plat IN ('iPhone','iPad','iPod touch') AND cd NOT IN ('24','--'), 'C4b iPhone/iPad colour depth not 24', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5a Linux desktop + software GPU', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND SPLIT_PART(scr,'::',1) = SPLIT_PART(scr,'::',2) AND NOT (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5b Linux desktop, no panel, hardware GPU', NULL),
    IFF(NOT brave AND plat = 'iPhone' AND cores <> 4, 'C6a iPhone cores not 4', NULL),
    IFF(NOT brave AND os = 'Android' AND (cores > 12 OR cores <= 2), 'C6d Android cores > 12 or <= 2', NULL),
    IFF(wsql = '1' AND chrome_major >= 119, 'C7c WebSQL on Chrome >= 119', NULL),
    IFF(mob = '1' AND desktop_os, 'C8a mobile flag, desktop OS', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) > 1000, 'S6 iOS with a monitor-sized screen', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) <= 1000 AND (w||','||h) NOT IN ('844,390','956,440','874,402','852,393','932,430','896,414','926,428','812,375','693,320','667,375','912,420','736,414','568,320','678,466','678,386','678,457','678,377','871,669','780,360'), 'S7 iOS size not on known list', NULL),
    IFF(desktop_os AND aw = w AND ah = h, 'S9 desktop: available = screen', NULL)
  ) AS rules FROM f)
SELECT win, r.value::STRING AS rule,
  COUNT(*) AS sessions,
  ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct,
  COUNT_IF(NOT chal) AS not_challenged,
  COUNT_IF(NOT chal AND ver) AS transparent_verified,
  COUNT_IF(chal) AS challenged,
  COUNT_IF(chal AND ver) AS chal_verified,
  ROUND(100*COUNT_IF(chal AND ver)/NULLIF(COUNT_IF(chal),0),2) AS chal_pass_pct,
  COUNT_IF(lv=1) AS legit_all,
  COUNT_IF(lv=1 AND chal AND ver) AS legit_chal_verified,
  ROUND(100*COUNT_IF(lv=1 AND chal AND ver)/NULLIF(COUNT_IF(chal AND ver),0),2) AS legit_pct_of_chal_verified
FROM fl, LATERAL FLATTEN(input => fl.rules) r
GROUP BY 1,2 ORDER BY 2,1;
