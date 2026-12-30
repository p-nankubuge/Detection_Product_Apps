-- Grade Suspicious rules without truth data (user, 30 Dec): across ALL keys, are sessions with the trait challenged / rated High
-- more than their own key's normal rate? Pass rate when challenged vs the key's normal pass rate is the "cherry on top".
-- Windows: sessions created 12 Nov and 3 Dec 2026 (one day each), 1/32 sample on session hash. Excludes the Arkose QA key.
-- exp_* = what the key's normal rate would give for the same sessions (sum over keys). Lift = actual / expected.
-- keys_30 = keys with >= 30 sampled hits; keys_up = of those, keys where the rule's High rate is >= 1.5x the key's normal.
WITH s AS (
  SELECT IFF(p.session_ts < '2026-12-01','1 Nov 12','2 Dec 3') AS win, p.public_key AS pk,
    p.os_at_session_created AS os, p.browser_name_at_session_created AS br, COALESCE(p.latest_browser_detection_brave, FALSE) AS brave,
    p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',5) AS ua,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, COUNT(*) AS n, COUNT_IF(high)/COUNT(*) AS hr, COUNT_IF(chal)/COUNT(*) AS cr,
         COUNT_IF(chal AND ver)/NULLIF(COUNT_IF(chal),0) AS pr FROM s GROUP BY 1,2),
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
    IFF(plat IN ('iPhone','iPod touch','iPad') AND tp = 0, 'C1a iPhone/iPad, 0 touch points', NULL),
    IFF(os = 'Android' AND plat LIKE 'Linux a%' AND tp = 0, 'C1b Android ARM, 0 touch points', NULL),
    IFF(mob = '1' AND tp = 0 AND NOT (plat IN ('iPhone','iPod touch','iPad') OR (os = 'Android' AND plat LIKE 'Linux a%')), 'C1c mobile flag, 0 touch (BAD)', NULL),
    IFF(tp = 0 AND (te = '1' OR ts = '1'), 'C2a 0 touch points, touch events on', NULL),
    IFF(mobile_os AND tp > 0 AND (te = '0' OR ts = '0') AND plat <> '--', 'C2b phone touch, events off (BAD)', NULL),
    IFF(te <> ts AND te IN ('0','1') AND ts IN ('0','1'), 'C2c touch flags disagree', NULL),
    IFF(plat = 'MacIntel' AND tp > 0 AND tp <> 5, 'C3a Mac, touch points not 0/5', NULL),
    IFF(cd NOT IN ('24','30','32','--'), 'C4a colour depth not 24/30/32', NULL),
    IFF(plat IN ('iPhone','iPad','iPod touch') AND cd NOT IN ('24','--'), 'C4b iPhone/iPad colour depth not 24', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5a Linux + software GPU', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND SPLIT_PART(scr,'::',1) = SPLIT_PART(scr,'::',2) AND NOT (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5b Linux, no panel, hardware GPU', NULL),
    IFF(NOT brave AND plat = 'iPhone' AND cores <> 4, 'C6a iPhone cores not 4', NULL),
    IFF(NOT brave AND plat = 'MacIntel' AND br ILIKE '%safari%' AND cores NOT IN (4,8), 'C6c Mac Safari cores not 4/8', NULL),
    IFF(NOT brave AND os = 'Android' AND (cores > 12 OR cores <= 2), 'C6d Android cores >12 or <=2', NULL),
    IFF(cores > 64, 'C6e cores > 64', NULL),
    IFF(ck = '0', 'C7a cookies disabled', NULL),
    IFF(ls = '0' OR idb = '0', 'C7b storage off', NULL),
    IFF(wsql = '1' AND chrome_major >= 119, 'C7c WebSQL on Chrome >= 119', NULL),
    IFF(mob = '1' AND desktop_os, 'C8a mobile flag, desktop OS', NULL),
    IFF(plat ILIKE 'Linux sparc%' OR plat IN ('GNU','Linux amd64','Linux ia32') OR os IN ('NetBSD','Solaris','OpenBSD','FreeBSD'), 'C9 exotic platform', NULL),
    IFF(plat = '--', 'D1 values missing "--"', NULL),
    IFF(plat IN ('Windows','Android'), 'D2a platform Windows/Android', NULL),
    IFF(plat = 'Win64', 'D2a platform Win64', NULL),
    IFF(plat <> '--' AND plat NOT IN ('Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5','Windows','Android','Win64') AND NOT plat LIKE 'Linux localhost %' AND NOT plat LIKE 'Linux 20%', 'D2b platform unknown/random', NULL),
    IFF(cd = '32', 'D3a colour depth 32', NULL),
    IFF(cores = 1, 'D4b cores = 1', NULL),
    IFF(cores BETWEEN 3 AND 63 AND MOD(cores,2) = 1, 'D4c odd cores', NULL),
    IFF(tp = 1, 'D5b 1 touch point', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) > 1000, 'S6 iOS monitor screen (BAD)', NULL),
    IFF(os = 'iOS' AND GREATEST(w,h) <= 1000 AND (w||','||h) NOT IN ('844,390','956,440','874,402','852,393','932,430','896,414','926,428','812,375','693,320','667,375','912,420','736,414','568,320','678,466','678,386','678,457','678,377','871,669','780,360'), 'S7 iOS size not on list', NULL),
    IFF(desktop_os AND aw = w AND ah = h, 'S9 desktop avail = screen', NULL)
  ) AS rules FROM f),
x AS (SELECT fl.win, fl.pk, fl.high, fl.chal, fl.ver, r.value::STRING AS rule FROM fl, LATERAL FLATTEN(input => fl.rules) r),
rk AS (
  SELECT x.win, x.rule, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, COUNT_IF(x.chal) AS ch, COUNT_IF(x.chal AND x.ver) AS cp,
    MAX(kb.hr) AS hr, MAX(kb.cr) AS cr, MAX(kb.pr) AS pr
  FROM x JOIN kb ON kb.win = x.win AND kb.pk = x.pk
  GROUP BY 1,2,3)
SELECT rule, win, SUM(n) AS sampled_hits, COUNT(*) AS keys_any, COUNT_IF(n >= 30) AS keys_30,
  COUNT_IF(n >= 30 AND hi >= 1.5 * n * hr AND hi > 0) AS keys_up,
  ROUND(100*SUM(hi)/SUM(n),1) AS high_pct, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS high_lift,
  ROUND(100*SUM(ch)/SUM(n),1) AS chal_pct, ROUND(SUM(ch)/NULLIF(SUM(n*cr),0),2) AS chal_lift,
  ROUND(100*SUM(cp)/NULLIF(SUM(ch),0),1) AS pass_pct, ROUND(SUM(cp)/NULLIF(SUM(ch*COALESCE(pr,0)),0),2) AS pass_ratio,
  ROUND(100*MAX(n)/SUM(n),0) AS top_key_share_pct
FROM rk GROUP BY 1,2 ORDER BY 1,2;
