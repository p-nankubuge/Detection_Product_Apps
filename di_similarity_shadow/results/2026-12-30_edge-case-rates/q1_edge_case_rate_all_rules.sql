-- Edge-case rate per rule (user rule, 30 Dec): of the sessions with this trait that got through (verified), what share were real people?
-- Counted on keys that send genuine labels. Uber labels only challenged sessions, so on Uber the denominator is challenged-and-verified hits;
-- on the other genuine-label keys it is all verified hits. edge_pct = genuine / denominator. Threshold agreed: < 0.5% -> may be Bad or Strong Suspicious.
-- Windows: sessions created 11-13 Nov and 2-4 Dec 2026, all TD keys with >= 30 labels in the window. No sample. Main session, 30 Dec.
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv,
    IFF(MIN(session_create_timestamp) < '2026-12-01','1 Nov 11-13','2 Dec 2-4') AS win
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11,12)
    AND ((session_create_timestamp >= '2026-11-11' AND session_create_timestamp < '2026-11-14') OR (session_create_timestamp >= '2026-12-02' AND session_create_timestamp < '2026-12-05'))
  GROUP BY 1,2),
gk AS (SELECT win, pk FROM td GROUP BY 1,2 HAVING COUNT(*) >= 30 AND COUNT_IF(lv = 1) > 0),
s AS (
  SELECT IFF(p.session_ts < '2026-12-01','1 Nov 11-13','2 Dec 2-4') AS win, p.public_key AS pk, p.public_key LIKE '30000F36%' AS uber,
    p.os_at_session_created AS os, p.browser_name_at_session_created AS br, COALESCE(p.latest_browser_detection_brave, FALSE) AS brave,
    COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver, td.lv,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',5) AS ua,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  JOIN gk ON gk.pk = p.public_key AND gk.win = IFF(p.session_ts < '2026-12-01','1 Nov 11-13','2 Dec 2-4')
  LEFT JOIN td ON td.session = p.session
  WHERE ((p.session_last_timestamp >= '2026-11-11' AND p.session_last_timestamp < '2026-11-14 06:00:00' AND p.session_ts >= '2026-11-11' AND p.session_ts < '2026-11-14')
      OR (p.session_last_timestamp >= '2026-12-02' AND p.session_last_timestamp < '2026-12-05 06:00:00' AND p.session_ts >= '2026-12-02' AND p.session_ts < '2026-12-05'))),
f AS (
  SELECT s.*,
    SPLIT_PART(dp,'::',1) AS plat, SPLIT_PART(dp,'::',2) AS mob, SPLIT_PART(dp,'::',3) AS ck, SPLIT_PART(dp,'::',4) AS cd,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores, SPLIT_PART(dp,'::',6) AS idb, SPLIT_PART(dp,'::',7) AS ls, SPLIT_PART(dp,'::',8) AS wsql,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS tp, SPLIT_PART(dp,'::',11) AS te, SPLIT_PART(dp,'::',12) AS ts,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',1)) AS aw, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',2)) AS ah,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)) AS w, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2)) AS h,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chrome_major,
    os IN ('iOS','iPadOS','Android') AS mobile_os,
    os IN ('Windows','OS X','Linux','GNU/Linux','Ubuntu','Chrome OS') AS desktop_os
  FROM s),
fl AS (
  SELECT f.*, ARRAY_CONSTRUCT_COMPACT(
    IFF(plat IN ('iPhone','iPod touch','iPad') AND tp = 0, 'C1a', NULL),
    IFF(os = 'Android' AND plat LIKE 'Linux a%' AND tp = 0, 'C1b', NULL),
    IFF(mob = '1' AND tp = 0 AND NOT (plat IN ('iPhone','iPod touch','iPad') OR (os = 'Android' AND plat LIKE 'Linux a%')), 'C1c', NULL),
    IFF(tp = 0 AND (te = '1' OR ts = '1'), 'C2a', NULL),
    IFF(mobile_os AND tp > 0 AND (te = '0' OR ts = '0') AND plat <> '--', 'C2b', NULL),
    IFF(te <> ts AND te IN ('0','1') AND ts IN ('0','1'), 'C2c', NULL),
    IFF(plat = 'MacIntel' AND tp > 0 AND tp <> 5, 'C3a', NULL),
    IFF(plat = 'MacIntel' AND tp = 5 AND GREATEST(w,h) >= 1440, 'C3b', NULL),
    IFF(cd NOT IN ('24','30','32','--'), 'C4a', NULL),
    IFF(plat IN ('iPhone','iPad','iPod touch') AND cd NOT IN ('24','--'), 'C4b', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5a', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND SPLIT_PART(scr,'::',1) = SPLIT_PART(scr,'::',2) AND NOT (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5b', NULL),
    IFF(NOT brave AND plat = 'iPhone' AND cores <> 4, 'C6a', NULL),
    IFF(NOT brave AND plat = 'MacIntel' AND br ILIKE '%safari%' AND cores NOT IN (4,8), 'C6c', NULL),
    IFF(NOT brave AND os = 'Android' AND (cores > 12 OR cores <= 2), 'C6d', NULL),
    IFF(cores > 64, 'C6e', NULL),
    IFF(ck = '0', 'C7a', NULL),
    IFF(ls = '0' OR idb = '0', 'C7b', NULL),
    IFF(wsql = '1' AND chrome_major >= 119, 'C7c', NULL),
    IFF(mob = '1' AND desktop_os, 'C8a', NULL),
    IFF(plat ILIKE 'Linux sparc%' OR plat IN ('GNU','Linux amd64','Linux ia32') OR os IN ('NetBSD','Solaris','OpenBSD','FreeBSD'), 'C9', NULL),
    IFF(plat = '--', 'D1', NULL),
    IFF(plat IN ('Windows','Android'), 'D2a-WinAndroid', NULL),
    IFF(plat = 'Win64', 'D2a-Win64', NULL),
    IFF(plat <> '--' AND plat NOT IN ('Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5','Windows','Android','Win64') AND NOT plat LIKE 'Linux localhost %', 'D2b', NULL),
    IFF(cd = '32', 'D3a', NULL),
    IFF(cores = 1, 'D4b', NULL),
    IFF(cores BETWEEN 3 AND 63 AND MOD(cores,2) = 1, 'D4c', NULL),
    IFF(tp = 1, 'D5b', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) > 1000, 'S6', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) <= 1000 AND (w||','||h) NOT IN ('844,390','956,440','874,402','852,393','932,430','896,414','926,428','812,375','693,320','667,375','912,420','736,414','568,320','678,466','678,386','678,457','678,377','871,669','780,360'), 'S7', NULL),
    IFF(desktop_os AND aw = w AND ah = h, 'S9', NULL)
  ) AS rules FROM f)
SELECT r.value::STRING AS rule, win,
  COUNT_IF(NOT uber AND ver) AS other_passed, COUNT_IF(NOT uber AND ver AND lv = 1) AS other_genuine,
  COUNT_IF(uber AND chal AND ver) AS uber_chal_passed, COUNT_IF(uber AND chal AND ver AND lv = 1) AS uber_genuine,
  ROUND(100 * (COUNT_IF(NOT uber AND ver AND lv = 1) + COUNT_IF(uber AND chal AND ver AND lv = 1))
        / NULLIF(COUNT_IF(NOT uber AND ver) + COUNT_IF(uber AND chal AND ver), 0), 3) AS edge_pct
FROM fl, LATERAL FLATTEN(input => fl.rules) r
GROUP BY 1,2 ORDER BY 1,2;
