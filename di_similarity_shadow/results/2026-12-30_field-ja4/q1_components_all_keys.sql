-- Field 2: JA4 on its own. Step 1a: distribution of JA4 part-a components and format classes.
-- All keys except the synthetics key, sessions created 2026-11-13 (UTC), 1-in-256 sample by HASH(session).
-- Snowflake (Superset database_id 14), PROD_INT_SESSION_SUMMARY. Proxy keys NOT excluded here (reported separately in q2).
-- Output: dim | value | sampled sessions | keys | High % | verified %
WITH s AS (
  SELECT public_key pk, cdn__ja4_hash_at_session_created j, latest_risk_band r, sessions_verified v
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND MOD(ABS(HASH(session)), 256) = 0),
p AS (
  SELECT pk, r, v,
    CASE WHEN j IS NULL THEN 'NULL' WHEN TRIM(j) = '' THEN 'EMPTY'
         WHEN REGEXP_LIKE(j, '[tqd](13|12|11|10|s3|s2|d1|d2|d3|00)[di][0-9]{4}[0-9a-z]{2}_[0-9a-f]{12}_[0-9a-f]{12}') THEN 'OK'
         ELSE 'MALFORMED len=' || LENGTH(j) END AS fmt,
    SPLIT_PART(j,'_',1) a
  FROM s),
q AS (SELECT *, SUBSTR(a,1,1) tr, SUBSTR(a,2,2) tls, SUBSTR(a,4,1) sni, SUBSTR(a,5,2) nc, SUBSTR(a,7,2) ne, SUBSTR(a,9,2) alpn FROM p)
SELECT dim, val, COUNT(*) n, COUNT(DISTINCT pk) keys, ROUND(100*COUNT_IF(r='High')/COUNT(*),1) high_pct, ROUND(100*COUNT_IF(v>0)/COUNT(*),1) ver_pct
FROM (
  SELECT 'fmt' dim, fmt val, pk, r, v FROM q
  UNION ALL SELECT 'transport', tr, pk, r, v FROM q WHERE fmt='OK'
  UNION ALL SELECT 'tls', tr||tls, pk, r, v FROM q WHERE fmt='OK'
  UNION ALL SELECT 'sni', sni, pk, r, v FROM q WHERE fmt='OK'
  UNION ALL SELECT 'alpn', alpn, pk, r, v FROM q WHERE fmt='OK'
  UNION ALL SELECT 'nc', tr||':'||nc, pk, r, v FROM q WHERE fmt='OK'
  UNION ALL SELECT 'ne', tr||':'||ne, pk, r, v FROM q WHERE fmt='OK')
GROUP BY 1,2 ORDER BY 1, n DESC;
