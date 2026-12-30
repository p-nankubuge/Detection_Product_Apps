-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
WITH e AS (
 SELECT SPLIT_PART(di_highest_signature,'||',4) dp, fp_do_not_track dnt, navigator_webdriver wd, ARRAY_SIZE(fp_plugins) nplug, headless_browser_generic hg, ua, os, browser_name br, navigator_ble_support ble, window_apple_pay_support_version ap
 FROM ARK_PROD.events.vw_events
 WHERE timestamp >= '2026-12-29 08:00:00' AND timestamp < '2026-12-29 11:00:00' AND location='session_setup'
  AND MOD(ABS(HASH(session)), 64)=0 AND di_highest_signature IS NOT NULL AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16')
SELECT 'p8' pos, SPLIT_PART(dp,'::',8) v, dnt AS cand1, wd AS cand2, IFF(nplug>0,'plugins','no plugins') cand3, IFF(ua ILIKE '%Mobi%','Mobi','no Mobi') cand4, COUNT(*) n, ANY_VALUE(br) br_ex, ANY_VALUE(os) os_ex FROM e WHERE SPLIT_PART(dp,'::',8) IN ('0','1') GROUP BY ALL
UNION ALL
SELECT 'p2', SPLIT_PART(dp,'::',2), NULL, NULL, SPLIT_PART(dp,'::',10), IFF(ua ILIKE '%Mobi%','Mobi','no Mobi'), COUNT(*), ANY_VALUE(br), ANY_VALUE(os) FROM e WHERE SPLIT_PART(dp,'::',2) IN ('0','1') GROUP BY ALL
ORDER BY pos, n DESC;
