-- Athena (database_id 2). Truth-data label export as 6-hex MD5 prefixes of the session ID (no raw IDs leave Athena).
-- Run per key x creation window; partitions from the day to end of December (labels kept arriving into December).
-- Windows run: Figma K2 6 Nov (Nov partitions; then a December-only add-on, see below), Figma K2 13 Nov, Blizzard K2 9 Nov 00-12,
-- 9 Nov 12-24, 10-11 Nov (grouped by creation date). Prefix lists were kept in the scratchpad only.
WITH t AS (
  SELECT arkose_session_id s, max_by(is_legit_value, ingest_timestamp) lv, min(month) m, date(min(session_create_timestamp)) d
  FROM starfleet_production.truth_data_history
  WHERE public_key = '{KEY}' AND year = 2026 AND ((month = 11 AND day >= {START_DAY}) OR month = 12)
    AND session_create_timestamp >= TIMESTAMP '{T0}' AND session_create_timestamp < TIMESTAMP '{T1}'
  GROUP BY 1)
SELECT CAST(d AS varchar) c, lv, count(*) n,
       array_join(array_agg(substr(lower(to_hex(md5(to_utf8(s)))),1,6) ORDER BY s), ',') ids
FROM t
-- WHERE m = 12      -- December add-on for Figma 6 Nov (sessions whose first label arrived in December)
GROUP BY 1, 2 ORDER BY 1, 2;
-- is_legit_value: 1 = Legit, 0 = Nonlegit.

-- Label completeness profile (as run):
-- SELECT public_key, date(session_create_timestamp) d, month, is_legit_value lv, count(DISTINCT arkose_session_id) s
-- FROM starfleet_production.truth_data_history WHERE public_key IN (Figma K2, Blizzard K2) AND year = 2026
--   AND ((month = 11 AND day >= 6) OR month = 12) AND date(session_create_timestamp) IN (6, 9, 10, 11, 13 Nov) GROUP BY 1,2,3,4;
