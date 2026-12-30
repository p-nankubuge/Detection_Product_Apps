-- Field 2: JA4. Step 1b: per-key profile on 2026-11-13 (sessions created that day), 1-in-16 sample, all keys except synthetics.
-- Snowflake (database_id 14). Returns keys that are (a) proxy candidates: top JA4 >= 90% of the key's sampled sessions (>= 100 sampled),
-- or (b) have any missing (NULL / empty) JA4, or (c) carry the unusual part-a values seen in q1 (ALPN not h1/h2/h3/00; TCP cipher count 03;
-- QUIC cipher count 04). Columns: key | sampled sessions | top JA4 | top share % | missing % | JS fp present % among missing
-- (LATEST_FP_TIMEZONE_OFFSET not null) | is_mobile % among missing | High % among missing | High % key | unusual-value sessions | example unusual part a
WITH s AS (
  SELECT public_key pk, NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') j, latest_risk_band r,
         latest_fp_timezone_offset IS NOT NULL fp, COALESCE(is_mobile_at_session_created::BOOLEAN, FALSE) mob,
         cdn__http_version_at_session_created hv
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND MOD(ABS(HASH(session)), 16) = 0),
u AS (SELECT *, SPLIT_PART(j,'_',1) a,
        (SUBSTR(a,9,2) NOT IN ('h1','h2','h3','00') OR SUBSTR(a,1,3)||SUBSTR(a,5,2) = 't1303' OR (SUBSTR(a,1,1)='q' AND SUBSTR(a,5,2) <> '03')) unus FROM s),
top AS (SELECT pk, j, COUNT(*) c FROM u WHERE j IS NOT NULL GROUP BY 1,2 QUALIFY ROW_NUMBER() OVER (PARTITION BY pk ORDER BY c DESC) = 1),
k AS (
  SELECT pk, COUNT(*) n, COUNT_IF(j IS NULL) miss, COUNT_IF(j IS NULL AND fp) miss_fp, COUNT_IF(j IS NULL AND mob) miss_mob,
         COUNT_IF(j IS NULL AND r='High') miss_hi, COUNT_IF(r='High') hi, COUNT_IF(unus) unus, MAX(IFF(unus, a, NULL)) ex_unus,
         MAX(IFF(j IS NULL, hv, NULL)) miss_hv
  FROM u GROUP BY 1)
SELECT k.pk, n, top.j top_ja4, ROUND(100*top.c/n,1) top_pct, ROUND(100*miss/n,1) miss_pct, miss,
       ROUND(100*miss_fp/NULLIF(miss,0),1) miss_fp_pct, ROUND(100*miss_mob/NULLIF(miss,0),1) miss_mob_pct, miss_hv,
       ROUND(100*miss_hi/NULLIF(miss,0),1) miss_high_pct, ROUND(100*hi/n,1) high_pct, unus, ex_unus
FROM k LEFT JOIN top USING (pk)
WHERE (n >= 100 AND top.c >= 0.9*n) OR miss > 0 OR unus >= 5
ORDER BY n DESC;
