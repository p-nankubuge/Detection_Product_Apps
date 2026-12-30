-- Screen field: shapes, plausibility rules and iOS sizes. All keys except synthetics, 13 Nov 2026. Snowflake (database_id 14). Main session, 30 Dec.
-- (a) shapes, 1-in-256
WITH s AS (
  SELECT public_key, latest_risk_band AS risk, SPLIT_PART(di_highest_signature_at_session_created,'||',3) AS scr
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 256) = 0)
SELECT REGEXP_REPLACE(REGEXP_REPLACE(COALESCE(scr,'<null>'),'[0-9]+','9'),'9(\\.9)?','N') AS shape,
  COUNT(*) AS n, COUNT(DISTINCT public_key) AS keys, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, ANY_VALUE(scr) AS example
FROM s GROUP BY 1 ORDER BY n DESC LIMIT 40;
-- (b) plausibility rules, 1-in-256: same window; aw,ah = available size, w,h = screen size (SPLIT_PART on '::' and ','); class by os_at_session_created;
--     rules in priority order: zero size; available > screen; min side < 240; max side > 7680; aspect > 3.5; 800x600; desktop available = screen;
--     desktop portrait; mobile landscape; mobile available < screen. Grouped by class x rule with count, keys, High %, verified %.
-- (c) iOS physical sizes, 1-in-64: WHERE os_at_session_created = 'iOS', GROUP BY physical size (part after '::').
