-- Combination check 1 vs truth data: claimed OS vs device class, Figma Registration K2 (6 + 13 Nov 2026) and Blizzard ROW Registration K2 (9-11 Nov 2026).
-- Labels joined inside Snowflake (ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY, latest label per session). Snowflake database_id 14. Main session, 30 Dec. No sampling.
WITH td AS (
  SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE public_key IN ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA','E8A75615-1CBA-5DFF-8032-D16BCF234E10')
    AND year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-06 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1),
s AS (
  SELECT IFF(public_key LIKE 'A207%','Figma','Blizzard') AS k, session, latest_risk_band AS risk, (sessions_verified > 0) AS ver,
    os_at_session_created AS os,
    SPLIT_PART(di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-06 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND ((public_key = 'A207F8A1-ED09-4325-ACE6-C8E26A458FBA' AND TO_DATE(session_ts) IN ('2026-11-06','2026-11-13'))
      OR (public_key = 'E8A75615-1CBA-5DFF-8032-D16BCF234E10' AND session_ts >= '2026-11-09 00:00:00' AND session_ts < '2026-11-12 00:00:00'))),
f AS (
  SELECT s.*, SPLIT_PART(dp,'::',1) AS platform, TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS touch_pts,
    LEAST(TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)), TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2))) AS short_side,
    CASE WHEN rend ILIKE '%adreno%' OR rend ILIKE '%mali%' OR rend ILIKE '%powervr%' OR rend ILIKE '%xclipse%' OR rend ILIKE '%immortalis%' OR rend ILIKE '%maleoon%' THEN 'mobile_gpu'
         WHEN rend ILIKE '%apple%' THEN 'apple_gpu'
         WHEN rend ILIKE '%nvidia%' OR rend ILIKE '%geforce%' OR rend ILIKE '%radeon%' OR rend ILIKE '%amd%' OR rend ILIKE '%intel%' THEN 'desktop_gpu'
         WHEN rend ILIKE '%swiftshader%' OR rend ILIKE '%llvmpipe%' OR rend ILIKE '%basic render%' OR rend ILIKE '%vmware%' OR rend ILIKE '%virtualbox%' THEN 'software_gpu'
         WHEN rend IS NULL OR rend = '' THEN 'no_webgl' ELSE 'other_gpu' END AS gpu
  FROM s),
g AS (
  SELECT f.*,
    CASE WHEN platform IN ('Win32','Win64','MacIntel','Linux x86_64') THEN 'desktop'
         WHEN platform IN ('iPhone','iPad','iPod') OR platform ILIKE 'Linux arm%' OR platform ILIKE 'Linux aarch64%' THEN 'mobile'
         ELSE 'other' END AS pc,
    COALESCE(touch_pts,0) > 0 AS touch,
    CASE WHEN short_side IS NULL THEN '?' WHEN short_side < 600 THEN 'phone' ELSE 'large' END AS sc,
    CASE td.lv WHEN 1 THEN 'L' WHEN 0 THEN 'N' END AS lb
  FROM f LEFT JOIN td ON td.session = f.session),
c AS (
  SELECT g.*, CASE
    WHEN os = 'iOS' AND pc = 'desktop' AND gpu = 'software_gpu' THEN 'B7 iOS desktop + software GPU'
    WHEN os = 'Android' AND pc = 'desktop' AND gpu = 'software_gpu' AND touch AND sc = 'phone' THEN 'U1 Android desktop-platform + software GPU + touch + phone screen (unclear)'
    WHEN os = 'Android' AND pc = 'desktop' AND gpu = 'software_gpu' THEN 'B8 Android desktop + software GPU (other)'
    WHEN os = 'iOS' AND (pc = 'desktop' OR gpu = 'desktop_gpu') THEN 'B1 iOS on desktop hardware'
    WHEN os = 'Android' AND (pc = 'desktop' OR gpu = 'desktop_gpu') THEN 'B2 Android on desktop hardware'
    WHEN os = 'Android' AND gpu = 'apple_gpu' THEN 'B3 Android with Apple GPU'
    WHEN os IN ('Windows','OS X') AND pc = 'mobile' THEN 'B4 desktop OS on phone platform'
    WHEN os = 'Windows' AND gpu = 'apple_gpu' THEN 'B5 Windows with Apple GPU'
    WHEN os = 'iPadOS' AND pc = 'desktop' AND NOT touch THEN 'B6 iPadOS desktop no touch'
    WHEN os = 'OS X' AND touch AND gpu = 'apple_gpu' THEN 'P1 Mac with touch (iPad)'
    WHEN os = 'Windows' AND gpu = 'mobile_gpu' THEN 'P2 Windows with Adreno/Mali (Win on ARM)'
    WHEN os IN ('Windows','OS X') AND sc = 'phone' THEN 'P3 desktop OS small screen'
    ELSE 'Z normal / other' END AS grp
  FROM g)
SELECT k, grp, COUNT(*) AS sessions, COUNT_IF(risk='High') AS high, COUNT_IF(ver) AS verified,
  COUNT_IF(lb='L') AS legit, COUNT_IF(lb='N') AS nonlegit, COUNT_IF(lb='N' AND ver) AS nonlegit_verified
FROM c GROUP BY 1,2 ORDER BY 1,2;
