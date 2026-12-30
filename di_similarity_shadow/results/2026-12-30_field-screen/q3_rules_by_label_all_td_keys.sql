-- Screen field rules vs truth data on ALL keys with labels. Sessions created 11-13 Nov 2026 (UTC). Snowflake (database_id 14). Main session, 30 Dec.
-- Labels: ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY, latest label per session; joined inside Snowflake, no session IDs leave it.
-- Screen = 3rd '||' part of di_highest_signature_at_session_created: "availW,availH::W,H". Mobile values are stored long side first.
-- exp_n = sum over keys of (rule's verified sessions on the key x key's Nonlegit-label rate among verified) = fraud labels expected if the rule were random.
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-11 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1, 2),
tk AS (SELECT pk FROM td GROUP BY 1 HAVING COUNT(*) >= 30),
s AS (
  SELECT p.public_key AS pk, p.session, p.latest_risk_band AS risk, (p.sessions_verified > 0) AS ver, p.os_at_session_created AS os,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.session_last_timestamp >= '2026-11-11 00:00:00' AND p.session_last_timestamp < '2026-11-14 06:00:00'
    AND p.session_ts >= '2026-11-11 00:00:00' AND p.session_ts < '2026-11-14 00:00:00'
    AND p.public_key IN (SELECT pk FROM tk)),
f AS (
  SELECT s.*, td.lv,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',1)) AS aw, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',2)) AS ah,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)) AS w, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2)) AS h,
    CASE WHEN os IN ('Windows','OS X','Linux','Ubuntu','Chrome OS') THEN 'desktop' WHEN os IN ('iOS','iPadOS','Android') THEN 'mobile' ELSE 'other' END AS cls
  FROM s LEFT JOIN td ON td.session = s.session),
g AS (
  SELECT f.*, CASE
    WHEN scr IS NULL THEN 'S0 field missing (no fingerprint)'
    WHEN scr = '::' THEN 'S1 empty "::"'
    WHEN NOT REGEXP_LIKE(scr, '[0-9]+,[0-9]+::[0-9]+,[0-9]+') THEN 'S2 malformed (letters, decimals, minus, extra parts)'
    WHEN w = 0 OR h = 0 OR aw = 0 OR ah = 0 THEN 'S3 zero size'
    WHEN os = 'iOS' AND GREATEST(w,h) > 1000 THEN 'S6 iOS with a monitor-sized screen'
    WHEN cls = 'desktop' AND (aw > w OR ah > h) THEN 'S4 desktop: available bigger than screen'
    WHEN LEAST(w,h) < 240 OR GREATEST(w,h) > 7680 THEN 'S8 implausible size (<240 or >7680)'
    WHEN w = 800 AND h = 600 THEN 'S5 800x600 (headless default)'
    WHEN os = 'iOS' AND (w||','||h) NOT IN ('844,390','956,440','874,402','852,393','932,430','896,414','926,428','812,375','693,320','667,375','912,420','736,414','568,320','678,466','678,386','678,457','678,377','871,669','780,360') THEN 'S7 iOS size not on the known list'
    WHEN cls = 'mobile' AND aw = h AND ah = w AND w <> h THEN 'S10 mobile: available is screen turned sideways'
    WHEN cls = 'desktop' AND aw = w AND ah = h THEN 'S9 desktop: available = screen (no taskbar)'
    ELSE 'Z no rule' END AS rule
  FROM f),
kb AS (SELECT pk, COUNT_IF(ver) AS kv, COUNT_IF(lv = 0 AND ver) AS kn, COUNT_IF(lv = 1) AS kl, COUNT(*) AS ks FROM g GROUP BY 1),
r AS (SELECT rule, pk, COUNT(*) AS n, COUNT_IF(risk='High') AS hi, COUNT_IF(ver) AS v, COUNT_IF(lv=1) AS l, COUNT_IF(lv=0) AS nl, COUNT_IF(lv=0 AND ver) AS nlv FROM g GROUP BY 1,2)
SELECT r.rule, COUNT(DISTINCT IFF(r.n>0, r.pk, NULL)) AS keys, SUM(r.n) AS sessions, ROUND(100*SUM(r.hi)/SUM(r.n),1) AS high_pct, SUM(r.v) AS verified,
  SUM(r.l) AS legit, SUM(r.nl) AS nonlegit, SUM(r.nlv) AS nonlegit_verified,
  ROUND(SUM(r.v * kb.kn / NULLIF(kb.kv,0)),1) AS exp_nonlegit_verified,
  ROUND(SUM(r.nlv) / NULLIF(SUM(r.v * kb.kn / NULLIF(kb.kv,0)),0),2) AS lift
FROM r JOIN kb ON kb.pk = r.pk
GROUP BY 1 ORDER BY 1;
