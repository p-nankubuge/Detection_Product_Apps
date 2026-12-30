-- iOS sessions with a long side > 1000 split into iPad sizes / standard PC monitor sizes / other, vs truth data on all TD keys, 11-13 Nov 2026.
-- Same td / tk / session CTEs as q3; size lists:
--   iPad: 1024,768 1080,810 1112,834 1133,744 1180,820 1194,834 1210,834 1366,1024 1376,1032
--   PC monitor: 1920,1080 2560,1440 1366,768 1280,720 1280,800 1280,1024 1440,900 1536,864 1600,900 1680,1050 1920,1200 2560,1080 2560,1600
--               3440,1440 3840,2160 1280,960 1600,1200 2048,1152 1360,768 1600,1024 5120,1440 2880,1800 1920,1280 2160,1440
-- Expected labels = sum over verified sessions of the key's fraud (or genuine) label rate among verified sessions.
WITH td AS (
  SELECT public_key AS pk, arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-11 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1, 2),
tk AS (SELECT pk FROM td GROUP BY 1 HAVING COUNT(*) >= 30),
all_s AS (
  SELECT p.public_key AS pk, p.session, p.latest_risk_band AS risk, (p.sessions_verified > 0) AS ver, p.os_at_session_created AS os,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',3),'::',2) AS phys
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.session_last_timestamp >= '2026-11-11 00:00:00' AND p.session_last_timestamp < '2026-11-14 06:00:00'
    AND p.session_ts >= '2026-11-11 00:00:00' AND p.session_ts < '2026-11-14 00:00:00'
    AND p.public_key IN (SELECT pk FROM tk)),
kb AS (SELECT a.pk, COUNT_IF(a.ver) AS kv, COUNT_IF(td.lv=0 AND a.ver) AS kn, COUNT_IF(td.lv=1) AS kl FROM all_s a LEFT JOIN td ON td.session=a.session GROUP BY 1),
s AS (SELECT a.*, td.lv FROM all_s a LEFT JOIN td ON td.session=a.session
      WHERE a.os = 'iOS' AND TRY_TO_NUMBER(SPLIT_PART(phys,',',1)) > 1000),
g AS (SELECT s.*, CASE
   WHEN phys IN ('1024,768','1080,810','1112,834','1133,744','1180,820','1194,834','1210,834','1366,1024','1376,1032','1024,1366','1032,1376') THEN 'a iPad size'
   WHEN phys IN ('1920,1080','2560,1440','1366,768','1280,720','1280,800','1280,1024','1440,900','1536,864','1600,900','1680,1050','1920,1200','2560,1080','2560,1600','3440,1440','3840,2160','1280,960','1600,1200','2048,1152','1360,768','1600,1024','5120,1440','2880,1800','1920,1280','2160,1440') THEN 'b standard PC monitor size'
   ELSE 'c other large' END AS sub FROM s)
SELECT sub, COUNT(DISTINCT g.pk) AS keys, COUNT(*) AS n, ROUND(100*COUNT_IF(risk='High')/COUNT(*),1) AS high_pct, COUNT_IF(ver) AS v,
  COUNT_IF(lv=1) AS legit, COUNT_IF(lv=0 AND ver) AS nlv, ROUND(SUM(IFF(ver, kb.kn/NULLIF(kb.kv,0), 0)),1) AS exp_nlv,
  ROUND(SUM(IFF(ver, kb.kl/NULLIF(kb.kv,0), 0)),1) AS exp_legit, ARRAY_TO_STRING(ARRAY_SLICE(ARRAY_AGG(DISTINCT phys),0,12),' ') AS sizes
FROM g JOIN kb ON kb.pk=g.pk GROUP BY 1 ORDER BY 1;
