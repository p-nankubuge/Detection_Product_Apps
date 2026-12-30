-- Field-by-field checks, field 1: OS + OS version, in isolation.
-- All keys except the synthetics key, sessions created 2026-11-13 (UTC), 1-in-256 sample by session hash.
-- Snowflake (Superset database_id 14). Run 2026-12-30 by the main session.
SELECT COALESCE(os_at_session_created,'(null)') AS os,
       COALESCE(os_version_at_session_created,'(null)') AS os_version,
       COUNT(*) AS sessions_sampled,
       COUNT(DISTINCT public_key) AS keys,
       ROUND(100*COUNT_IF(latest_risk_band='High')/COUNT(*),1) AS high_pct
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
  AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
  AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
  AND MOD(ABS(HASH(session)), 256) = 0
GROUP BY 1, 2
ORDER BY sessions_sampled DESC
LIMIT 120;
