-- JA4 field: who carries the J5 (no ALPN) and J6 (ALPN h1) hits on the truth-data keys, per whole JA4, with labels joined inside Snowflake.
-- Figma Registration K2, sessions created 6 and 13 Nov 2026; Blizzard ROW Registration K2, 9-11 Nov 2026. Top 25 JA4s by sessions.
-- Columns: key | JA4 | sessions | High | verified | challenged-not-solved | Legit | Nonlegit | most common browser | most common OS | distinct browsers
WITH td AS (
  SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE public_key IN ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA','E8A75615-1CBA-5DFF-8032-D16BCF234E10')
    AND year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-06 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1),
s AS (
  SELECT IFF(x.public_key LIKE 'A207%','Figma','Blizzard') AS k, x.cdn__ja4_hash_at_session_created AS j, x.latest_risk_band AS risk,
         x.sessions_verified > 0 AS ver, x.was_challenged > 0 AS ch, COALESCE(x.sessions_solved > 0, FALSE) AS solved, td.lv,
         COALESCE(x.browser_name_at_session_created,'~') AS b, COALESCE(x.os_at_session_created,'~') AS os
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY x LEFT JOIN td ON td.session = x.session
  WHERE x.session_last_timestamp >= '2026-11-06 00:00:00' AND x.session_last_timestamp < '2026-11-14 06:00:00'
    AND ((x.public_key = 'A207F8A1-ED09-4325-ACE6-C8E26A458FBA' AND TO_DATE(x.session_ts) IN ('2026-11-06','2026-11-13'))
      OR (x.public_key = 'E8A75615-1CBA-5DFF-8032-D16BCF234E10' AND x.session_ts >= '2026-11-09 00:00:00' AND x.session_ts < '2026-11-12 00:00:00'))
    AND SUBSTR(SPLIT_PART(x.cdn__ja4_hash_at_session_created,'_',1),9,2) IN ('00','h1'))
SELECT k||'|'||j||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(ver)||'|'||COUNT_IF(ch AND NOT solved)||'|'||COUNT_IF(lv=1)||'|'||COUNT_IF(lv=0)
       ||'|'||MODE(b)||'|'||MODE(os)||'|'||COUNT(DISTINCT b) AS r
FROM s GROUP BY k, j QUALIFY ROW_NUMBER() OVER (PARTITION BY k ORDER BY COUNT(*) DESC) <= 25 ORDER BY k, COUNT(*) DESC;
