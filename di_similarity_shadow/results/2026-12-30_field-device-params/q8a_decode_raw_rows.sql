-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
SELECT SPLIT_PART(di_highest_signature,'||',4) dp, fp_session_storage ss, fp_local_storage ls, fp_indexed_db idb, navigator_cookie_enabled ck, navigator_webdriver wd, fp_do_not_track dnt, fp_cpu_class cpu, fp_touch, ARRAY_SIZE(fp_plugins) nplug, fp_color_depth cd, fp_hardware_concurrency hc, fp_navigator_platform plat, headless_browser_generic hg, headless_browser_selenium hs, os, browser_name
FROM ARK_PROD.events.vw_events
WHERE timestamp >= '2026-12-29 10:00:00' AND timestamp < '2026-12-29 11:00:00' AND location='session_setup'
 AND MOD(ABS(HASH(session)), 4096)=0 AND di_highest_signature IS NOT NULL
LIMIT 15;
