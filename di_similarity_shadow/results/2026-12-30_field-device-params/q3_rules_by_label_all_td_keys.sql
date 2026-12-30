-- device_params field rules vs truth data on ALL labelled keys (>= 30 labels), sessions created 11-13 Nov 2026. Snowflake (database_id 14). Main session, 30 Dec.
-- device_params = 4th '||' part of di_highest_signature_at_session_created, 13 '::' values: 1 platform, 4 colour depth, 5 CPU cores, 10 max touch points, 11/12 touch flags, 13 font hash.
-- A session can hit several rules (flags are flattened). exp = labels expected if random within each key (sum of key's label rate among verified).
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-11 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1, 2),
tk AS (SELECT pk FROM td GROUP BY 1 HAVING COUNT(*) >= 30),
s AS (
  SELECT p.public_key AS pk, p.session, p.latest_risk_band AS risk, (p.sessions_verified > 0) AS ver,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp, td.lv
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p LEFT JOIN td ON td.session = p.session
  WHERE p.session_last_timestamp >= '2026-11-11 00:00:00' AND p.session_last_timestamp < '2026-11-14 06:00:00'
    AND p.session_ts >= '2026-11-11 00:00:00' AND p.session_ts < '2026-11-14 00:00:00'
    AND p.public_key IN (SELECT pk FROM tk)),
kb AS (SELECT pk, COUNT_IF(ver) AS kv, COUNT_IF(lv=0 AND ver) AS kn, COUNT_IF(lv=1) AS kl FROM s GROUP BY 1),
f AS (
  SELECT s.*, SPLIT_PART(dp,'::',1) AS plat, SPLIT_PART(dp,'::',4) AS cd, TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores,
    SPLIT_PART(dp,'::',10) AS tp, SPLIT_PART(dp,'::',11) AS tf, SPLIT_PART(dp,'::',13) AS fh
  FROM s WHERE dp IS NOT NULL AND dp <> ''),
fl AS (
  SELECT f.*, ARRAY_CONSTRUCT_COMPACT(
    IFF(plat = '--', 'D1 values missing ("--")', NULL),
    IFF(ARRAY_SIZE(SPLIT(dp,'::')) <> 13 OR NOT REGEXP_LIKE(fh,'[0-9A-F]{5}'), 'D0 malformed (parts / font hash)', NULL),
    IFF(plat IN ('Windows','Android','Win64'), 'D2a platform name no browser sends (Windows / Android / Win64)', NULL),
    IFF(plat <> '--' AND plat NOT IN ('Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5','Windows','Android','Win64')
        AND NOT plat LIKE 'Linux localhost %', 'D2b platform unknown / typo / random', NULL),
    IFF(cd = '32', 'D3a colour depth 32', NULL),
    IFF(cd NOT IN ('24','30','32','--'), 'D3b colour depth 16 / 8 / other', NULL),
    IFF(cores > 64, 'D4a CPU cores > 64', NULL),
    IFF(cores = 1, 'D4b CPU cores = 1', NULL),
    IFF(cores BETWEEN 3 AND 63 AND MOD(cores,2) = 1, 'D4c odd CPU cores 3-63', NULL),
    IFF(tp = '0' AND tf = '1', 'D5a 0 touch points but touch flag on', NULL),
    IFF(tp = '1', 'D5b exactly 1 touch point', NULL),
    IFF(tp = '3', 'D5c exactly 3 touch points', NULL),
    IFF(TRY_TO_NUMBER(tp) > 0 AND tf = '0' AND TRY_TO_NUMBER(tp) IN (1,2,5), 'D5d 1/2/5 touch points but touch flag off', NULL)
  ) AS rules FROM f),
x AS (SELECT fl.pk, fl.risk, fl.ver, fl.lv, r.value::STRING AS rule FROM fl, LATERAL FLATTEN(input => fl.rules) r)
SELECT x.rule, COUNT(DISTINCT x.pk) AS keys, COUNT(*) AS sessions, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, COUNT_IF(ver) AS verified,
  COUNT_IF(lv=1) AS legit, ROUND(SUM(IFF(ver, kb.kl/NULLIF(kb.kv,0), 0)),1) AS exp_legit,
  COUNT_IF(lv=0 AND ver) AS nonlegit_verified, ROUND(SUM(IFF(ver, kb.kn/NULLIF(kb.kv,0), 0)),1) AS exp_nonlegit,
  ROUND(COUNT_IF(lv=0 AND ver)/NULLIF(SUM(IFF(ver, kb.kn/NULLIF(kb.kv,0), 0)),0),2) AS lift
FROM x JOIN kb ON kb.pk = x.pk GROUP BY 1 ORDER BY 1;
