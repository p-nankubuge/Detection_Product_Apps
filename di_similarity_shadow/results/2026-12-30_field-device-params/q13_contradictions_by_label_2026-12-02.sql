-- device_params internal contradictions (user's list, 30 Dec) vs truth data on ALL labelled keys (>= 30 labels), sessions created 2-4 Dec 2026 (second window, re-test of q10). Adds C9 exotic platform rule.
-- Snowflake (database_id 14). Main session, 30 Dec.
-- Positions decoded in q8/q9 (vw_events, 29 Dec): 1 platform, 2 mobile flag (UA-based), 3 cookies enabled, 4 colour depth, 5 CPU cores,
--   6 IndexedDB, 7 localStorage, 8 probably WebSQL/openDatabase (17% on Chrome < 119, 0.5% on Chrome >= 119), 9 probably sessionStorage (always 1),
--   10 max touch points, 11/12 touch-event / touch-start support (= FP_TOUCH array), 13 font hash.
-- A session can hit several rules. exp = labels expected if random within each key (key's label rate among verified).
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-12-02 00:00:00' AND session_create_timestamp < '2026-12-05 00:00:00'
  GROUP BY 1, 2),
tk AS (SELECT pk FROM td GROUP BY 1 HAVING COUNT(*) >= 30),
s AS (
  SELECT p.public_key AS pk, p.latest_risk_band AS risk, (p.sessions_verified > 0) AS ver, td.lv,
    p.os_at_session_created AS os, p.browser_name_at_session_created AS br, COALESCE(p.latest_browser_detection_brave, FALSE) AS brave,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',5) AS ua,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session = p.session
  WHERE p.session_last_timestamp >= '2026-12-02 00:00:00' AND p.session_last_timestamp < '2026-12-05 06:00:00'
    AND p.session_ts >= '2026-12-02 00:00:00' AND p.session_ts < '2026-12-05 00:00:00'
    AND p.public_key IN (SELECT pk FROM tk)),
kb AS (SELECT pk, COUNT_IF(ver) AS kv, COUNT_IF(lv=0 AND ver) AS kn, COUNT_IF(lv=1) AS kl FROM s GROUP BY 1),
f AS (
  SELECT s.*,
    SPLIT_PART(dp,'::',1) AS plat, SPLIT_PART(dp,'::',2) AS mob, SPLIT_PART(dp,'::',3) AS ck, SPLIT_PART(dp,'::',4) AS cd,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores, SPLIT_PART(dp,'::',6) AS idb, SPLIT_PART(dp,'::',7) AS ls, SPLIT_PART(dp,'::',8) AS wsql,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS tp, SPLIT_PART(dp,'::',11) AS te, SPLIT_PART(dp,'::',12) AS ts,
    SPLIT_PART(scr,'::',1) AS avail, SPLIT_PART(scr,'::',2) AS phys,
    GREATEST(TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)), TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2))) AS long_side,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chrome_major,
    os IN ('iOS','iPadOS','Android') AS mobile_os
  FROM s WHERE dp LIKE '%::%' AND SPLIT_PART(dp,'::',1) <> '--'),
fl AS (
  SELECT f.*, ARRAY_CONSTRUCT_COMPACT(
    -- 1. mobile platform + zero touch
    IFF(plat IN ('iPhone','iPod touch','iPad') AND tp = 0, 'C1a iPhone/iPad platform, 0 touch points', NULL),
    IFF(os = 'Android' AND plat LIKE 'Linux a%' AND tp = 0, 'C1b Android (ARM platform), 0 touch points', NULL),
    IFF(mob = '1' AND tp = 0 AND NOT (plat IN ('iPhone','iPod touch','iPad') OR (os = 'Android' AND plat LIKE 'Linux a%')), 'C1c mobile flag on, 0 touch points (other)', NULL),
    -- 2. touch points vs touch-event / touch-start flags
    IFF(tp = 0 AND (te = '1' OR ts = '1'), 'C2a 0 touch points but touch events supported', NULL),
    IFF(mobile_os AND tp > 0 AND (te = '0' OR ts = '0'), 'C2b mobile OS, touch points but touch events off', NULL),
    IFF(te <> ts AND te IN ('0','1') AND ts IN ('0','1'), 'C2c touch-event and touch-start flags disagree', NULL),
    IFF(NOT mobile_os AND tp > 0 AND te = '0' AND ts = '0', 'C2d (reference) desktop, touch points, touch events off', NULL),
    -- 3. Apple touch anomaly
    IFF(plat = 'MacIntel' AND tp > 0 AND tp <> 5, 'C3a Mac platform, touch points not 5 (e.g. 10)', NULL),
    IFF(plat = 'MacIntel' AND tp = 5 AND long_side >= 1440, 'C3b Mac platform, 5 touch points, Mac-sized screen', NULL),
    IFF(plat = 'MacIntel' AND tp = 5 AND long_side < 1440, 'C3c (reference) Mac platform, 5 touch points, iPad/iPhone-sized screen', NULL),
    -- 4. impossible colour depth
    IFF(cd NOT IN ('24','30','32','--'), 'C4a colour depth not 24/30/32', NULL),
    IFF(plat IN ('iPhone','iPad','iPod touch') AND cd NOT IN ('24','--'), 'C4b iPhone/iPad colour depth not 24', NULL),
    -- 5. server Linux shape
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5a Linux x86_64 desktop + software GPU', NULL),
    IFF(plat = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND avail = phys AND NOT (rend ILIKE '%llvmpipe%' OR rend ILIKE '%SwiftShader%' OR rend ILIKE '%softpipe%'), 'C5b Linux x86_64 desktop, no taskbar/panel (avail = screen), hardware GPU', NULL),
    -- 6. spoofed / clamped cores (Brave excluded: it randomises cores on purpose)
    IFF(NOT brave AND plat = 'iPhone' AND cores <> 4, 'C6a iPhone cores not 4 (iOS reports 4)', NULL),
    IFF(NOT brave AND plat = 'iPad' AND cores NOT IN (4,8), 'C6b iPad cores not 4/8', NULL),
    IFF(NOT brave AND plat = 'MacIntel' AND br ILIKE '%safari%' AND cores NOT IN (4,8), 'C6c Mac Safari cores not 4/8', NULL),
    IFF(NOT brave AND os = 'Android' AND (cores > 12 OR cores <= 2), 'C6d Android cores > 12 or <= 2', NULL),
    IFF(cores > 64, 'C6e any platform cores > 64', NULL),
    -- 7. storage / cookies / version tells
    IFF(ck = '0', 'C7a cookies disabled', NULL),
    IFF(ls = '0' OR idb = '0', 'C7b localStorage or IndexedDB unavailable', NULL),
    IFF(wsql = '1' AND chrome_major >= 119, 'C7c WebSQL present on Chrome >= 119 (version lie)', NULL),
    -- new: mobile flag vs OS
    IFF(mob = '1' AND os IN ('Windows','OS X','GNU/Linux','Ubuntu','Chrome OS'), 'C8a mobile flag on, desktop OS', NULL),
    IFF(mob = '0' AND os IN ('iOS','Android'), 'C8b mobile flag off, iOS/Android OS', NULL),
    -- re-test of the field check: exotic desktop platforms
    IFF(plat ILIKE 'Linux sparc%' OR plat IN ('GNU','Linux amd64','Linux ia32') OR os IN ('NetBSD','Solaris','OpenBSD','FreeBSD'), 'C9 exotic platform (SPARC / BSD / Solaris / GNU / amd64 / ia32)', NULL)
  ) AS rules FROM f),
x AS (SELECT fl.pk, fl.risk, fl.ver, fl.lv, r.value::STRING AS rule FROM fl, LATERAL FLATTEN(input => fl.rules) r)
SELECT x.rule, COUNT(DISTINCT x.pk) AS keys, COUNT(*) AS sessions, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, COUNT_IF(ver) AS verified,
  COUNT_IF(lv=1) AS legit, ROUND(SUM(IFF(ver, kb.kl/NULLIF(kb.kv,0), 0)),1) AS exp_legit,
  COUNT_IF(lv=0 AND ver) AS nonlegit_verified, ROUND(SUM(IFF(ver, kb.kn/NULLIF(kb.kv,0), 0)),1) AS exp_nonlegit,
  ROUND(COUNT_IF(lv=0 AND ver)/NULLIF(SUM(IFF(ver, kb.kn/NULLIF(kb.kv,0), 0)),0),2) AS lift
FROM x JOIN kb ON kb.pk = x.pk GROUP BY 1 ORDER BY 1;
