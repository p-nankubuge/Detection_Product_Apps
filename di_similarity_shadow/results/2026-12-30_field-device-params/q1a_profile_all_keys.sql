-- Snowflake (database_id 14). Main session, 30 Dec. Window as in the SQL.
WITH s AS (
  SELECT public_key, latest_risk_band AS risk, SPLIT_PART(di_highest_signature_at_session_created,'||',4) AS dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND MOD(ABS(HASH(session)), 256) = 0),
x AS (SELECT s.public_key, s.risk, f.index+1 AS pos, f.value::STRING AS v, ARRAY_SIZE(SPLIT(dp,'::')) AS nparts
      FROM s, LATERAL FLATTEN(input => SPLIT(dp,'::')) f WHERE dp IS NOT NULL AND dp <> ''),
y AS (SELECT pos, IFF(pos IN (1,13), REGEXP_REPLACE(REGEXP_REPLACE(v,'[0-9]','9'),'[A-F]','X'), v) AS val, COUNT(*) AS n, COUNT(DISTINCT public_key) AS keys,
        ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, ANY_VALUE(v) AS ex
      FROM x GROUP BY 1,2),
z AS (SELECT y.*, ROW_NUMBER() OVER (PARTITION BY pos ORDER BY n DESC) AS rk FROM y)
SELECT pos, val, n, keys, high_pct, ex FROM z WHERE rk <= 9 ORDER BY pos, n DESC;
