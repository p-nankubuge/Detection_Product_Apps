-- q3_examples_lag25plus_03dec: Top 6 UA strings (Build id masked) with lag >= 25, per kind, with keys, %High, %verified. 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, COALESCE(p.sessions_verified,0) > 0 AS ver, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, ver, ua,
  ua LIKE '%Android%' AND (ua LIKE '%; wv)%' OR ua LIKE '%Version/4.0 Chrome/%') AS wv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS andv FROM s
  WHERE ua LIKE '%Android%' AND ua LIKE '%Chrome/%' AND ua NOT LIKE '%SamsungBrowser%' AND NOT (ua ILIKE '%bot%' OR ua ILIKE '%compatible;%')),
f AS (SELECT e.*, LEAST(158, CASE WHEN andv <= 4 THEN 81 WHEN andv = 5 THEN 95 WHEN andv = 6 THEN 106 WHEN andv = 7 THEN 119 WHEN andv IN (8,9) THEN 138 ELSE 158 END) - chv AS lag FROM e WHERE chv IS NOT NULL AND andv IS NOT NULL),
g AS (SELECT CASE WHEN wv THEN 'wv' ELSE 'ch' END kind, REGEXP_REPLACE(ua,'Build/[^;)]*','Build/x') AS u, COUNT(*) n, COUNT(DISTINCT pk) k, COUNT_IF(high) hi, COUNT_IF(ver) v FROM f WHERE lag >= 25 GROUP BY 1,2),
q AS (SELECT g.*, ROW_NUMBER() OVER (PARTITION BY kind ORDER BY n DESC) rn FROM g)
SELECT LISTAGG(kind||' n'||n||' k'||k||' H'||ROUND(100*hi/n)||' V'||ROUND(100*v/n)||' :: '||LEFT(u,200), ' ## ') WITHIN GROUP (ORDER BY kind, rn) AS result FROM q WHERE rn <= 6
