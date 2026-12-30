-- Combination check 1: claimed OS vs device class (platform, touch, graphics chip, screen).
-- All keys except synthetics, sessions created 2026-11-13 UTC, 1-in-256 sample. Snowflake (database_id 14). Main session, 30 Dec.
WITH s AS (
  SELECT public_key, latest_risk_band AS risk, os_at_session_created AS os,
    SPLIT_PART(di_highest_signature_at_session_created,'||',3) AS scr,
    SPLIT_PART(di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(SPLIT_PART(di_highest_signature_at_session_created,'||',6),'::',6) AS rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND MOD(ABS(HASH(session)), 256) = 0
),
f AS (
  SELECT s.*, SPLIT_PART(dp,'::',1) AS platform, TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS touch_pts,
    LEAST(TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)), TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2))) AS short_side,
    CASE WHEN rend ILIKE '%adreno%' OR rend ILIKE '%mali%' OR rend ILIKE '%powervr%' OR rend ILIKE '%xclipse%' OR rend ILIKE '%immortalis%' OR rend ILIKE '%maleoon%' THEN 'mobile_gpu'
         WHEN rend ILIKE '%apple%' THEN 'apple_gpu'
         WHEN rend ILIKE '%nvidia%' OR rend ILIKE '%geforce%' OR rend ILIKE '%radeon%' OR rend ILIKE '%amd%' OR rend ILIKE '%intel%' THEN 'desktop_gpu'
         WHEN rend ILIKE '%swiftshader%' OR rend ILIKE '%llvmpipe%' OR rend ILIKE '%basic render%' OR rend ILIKE '%vmware%' OR rend ILIKE '%virtualbox%' THEN 'software_gpu'
         WHEN rend IS NULL OR rend = '' THEN 'no_webgl' ELSE 'other_gpu' END AS gpu
  FROM s
),
g AS (
  SELECT f.*,
    CASE WHEN platform IN ('Win32','Win64','MacIntel','Linux x86_64') THEN 'desktop_platform'
         WHEN platform IN ('iPhone','iPad','iPod') OR platform ILIKE 'Linux arm%' OR platform ILIKE 'Linux aarch64%' THEN 'mobile_platform'
         WHEN platform IS NULL OR platform = '' THEN 'no_platform' ELSE 'other_platform' END AS plat_class,
    CASE WHEN touch_pts IS NULL THEN 'touch?' WHEN touch_pts > 0 THEN 'touch' ELSE 'no_touch' END AS touch,
    CASE WHEN short_side IS NULL THEN 'scr?' WHEN short_side < 600 THEN 'phone_screen' ELSE 'large_screen' END AS scr_class
  FROM f
)
SELECT COALESCE(os,'(none)') AS os, plat_class, touch, gpu, scr_class,
  CASE WHEN os IN ('Android','iOS') AND (plat_class = 'desktop_platform' OR gpu = 'desktop_gpu') THEN 'MOBILE_OS_DESKTOP_DEVICE'
       WHEN os IN ('Windows','OS X') AND (plat_class = 'mobile_platform' OR gpu = 'mobile_gpu') THEN 'DESKTOP_OS_MOBILE_DEVICE'
       WHEN os IN ('Windows','OS X') AND scr_class = 'phone_screen' THEN 'desktop_os_phone_screen'
       WHEN os = 'OS X' AND touch = 'touch' THEN 'mac_with_touch (likely iPad)' ELSE '' END AS flag,
  COUNT(*) AS sessions_sampled, COUNT(DISTINCT public_key) AS keys,
  ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct
FROM g
WHERE os IN ('Android','iOS','iPadOS','Windows','OS X')
GROUP BY 1,2,3,4,5,6
HAVING COUNT(*) >= 20
ORDER BY (flag <> '') DESC, sessions_sampled DESC
LIMIT 90;
