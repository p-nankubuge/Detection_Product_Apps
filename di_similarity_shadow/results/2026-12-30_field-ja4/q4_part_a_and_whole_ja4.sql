-- Field 2: JA4. Step 1d: part-a values and whole JA4s, sessions created 2026-11-13, 1-in-64 sample.
-- Same key exclusions as q3 (synthetics, proxy keys, Arkose internal test keys, Pinterest proxy keys).
-- (a) part a: every value with >= 30 sampled sessions, plus all t10/t11/i/00/h1/non-standard-ALPN values.
-- (b) whole JA4: top 40 by sessions, and the 40 largest JA4s seen on <= 5 keys.
-- Output rows: kind | value | sampled sessions | keys | High % | verified % | top key | top key share %
WITH s AS (
  SELECT public_key pk, cdn__ja4_hash_at_session_created j, SPLIT_PART(cdn__ja4_hash_at_session_created,'_',1) a, latest_risk_band r, sessions_verified v
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key NOT IN ({EXCLUDED_KEYS})
    AND NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') IS NOT NULL
    AND MOD(ABS(HASH(session)), 64) = 0),
ga AS (SELECT a val, pk, COUNT(*) n, COUNT_IF(r='High') h, COUNT_IF(v>0) ve FROM s GROUP BY 1,2),
gj AS (SELECT j val, pk, COUNT(*) n, COUNT_IF(r='High') h, COUNT_IF(v>0) ve FROM s GROUP BY 1,2),
agg AS (
  SELECT 'A' kind, val, SUM(n) n, COUNT(*) keys, SUM(h) h, SUM(ve) ve, MAX_BY(pk, n) tk, MAX(n) tn FROM ga GROUP BY val
  UNION ALL
  SELECT 'J', val, SUM(n), COUNT(*), SUM(h), SUM(ve), MAX_BY(pk, n), MAX(n) FROM gj GROUP BY val)
SELECT kind||'|'||val||'|'||n||'|'||keys||'|'||ROUND(100*h/n,1)||'|'||ROUND(100*ve/n,1)||'|'||LEFT(tk,8)||'|'||ROUND(100*tn/n,0) r
FROM agg
WHERE (kind='A' AND (n >= 30 OR SUBSTR(val,2,2) IN ('10','11') OR SUBSTR(val,4,1)='i' OR SUBSTR(val,9,2) NOT IN ('h2','h3')))
   OR (kind='J' AND val IN (SELECT val FROM agg WHERE kind='J' QUALIFY ROW_NUMBER() OVER (ORDER BY n DESC) <= 40))
   OR (kind='J' AND val IN (SELECT val FROM agg WHERE kind='J' AND keys <= 5 QUALIFY ROW_NUMBER() OVER (ORDER BY n DESC) <= 40))
ORDER BY kind, n DESC;

-- As run (the combined form above failed: "Unsupported subquery type"; split into two queries):
-- (a) part a -> raw/q4a_part_a_values_2026-11-13.txt : same s CTE, then
--   ga AS (SELECT a val, pk, COUNT(*) n, COUNT_IF(r='High') h, COUNT_IF(v>0) ve FROM s GROUP BY 1,2),
--   agg AS (SELECT val, SUM(n) n, COUNT(*) keys, SUM(h) h, SUM(ve) ve, MAX_BY(pk, n) tk, MAX(n) tn FROM ga GROUP BY val)
--   SELECT val|n|keys|High%|verified%|LEFT(tk,8)|top share FROM agg
--   WHERE n >= 100 OR SUBSTR(val,2,2) IN ('10','11') OR SUBSTR(val,4,1)='i' OR (SUBSTR(val,9,2) NOT IN ('h2','h3') AND n >= 10) ORDER BY n DESC
-- (b) whole JA4 -> raw/q4b_whole_ja4_by_key_count_2026-11-13.txt : same s CTE, then
--   g AS (SELECT j, pk, COUNT(*) n, COUNT_IF(r='High') h, COUNT_IF(v>0) ve FROM s GROUP BY 1,2),
--   agg AS (SELECT j, SUM(n) n, COUNT(*) keys, SUM(h) h, SUM(ve) ve, MAX_BY(pk, n) tk, MAX(n) tn FROM g GROUP BY j),
--   b AS (SELECT CASE WHEN keys=1 THEN '1' WHEN keys<=5 THEN '2-5' WHEN keys<=19 THEN '6-19' WHEN keys<=49 THEN '20-49' ELSE '50+' END kb, * FROM agg)
--   SELECT 'B|'||kb||'|'||COUNT(*)||'|'||SUM(n)||'|'||High%||'|'||verified% FROM b GROUP BY kb
--   UNION ALL SELECT 'T|'||kb||'|'||j||'|'||n||'|'||keys||... FROM b QUALIFY ROW_NUMBER() OVER (PARTITION BY (keys>5) ORDER BY n DESC) <= 30
-- {EXCLUDED_KEYS} = synthetics 2EAD3543-..., Payoneer EE844FC3-/E3EFEFBF-/7CC24C4A-..., Bank of America dev B34FF33B-/282E022B-...,
--   Azure WAF synthetics F75933C8-..., Baseline Latency Test Keys D550001E-/BE8E67A7-/75F2F4FE-/7AF91771-/08E79816-..., Pinterest F5675B21-/F7C0768A-...
