-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
SELECT SPLIT_PART(SPLIT_PART(di_highest_signature,'||',4),'::',8) p8, navigator_ble_support ble, IFF(navigator_battery_charging IS NULL,'no battery api','battery api') bat, window_hdr_support hdr, COUNT(*) n, ANY_VALUE(browser_name) br, ANY_VALUE(os) os
FROM ARK_PROD.events.vw_events
WHERE timestamp >= '2026-12-29 08:00:00' AND timestamp < '2026-12-29 11:00:00' AND location='session_setup'
  AND MOD(ABS(HASH(session)), 64)=0 AND di_highest_signature IS NOT NULL AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
  AND browser_name ILIKE 'Chrome%'
GROUP BY ALL HAVING COUNT(*) >= 20 ORDER BY p8, n DESC;
