-- q2_examples_03dec: Top 5 UA strings per rule (first-pass rules), with keys, %High, %verified. 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, COALESCE(p.sessions_verified,0) > 0 AS ver, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, ver, ua,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Firefox/([0-9]+)',1,1,'e',1)) AS ffv,
  REGEXP_SUBSTR(ua,'Windows NT ([0-9]+[.][0-9]+)',1,1,'e',1) AS nt,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10[_.]([0-9]+)',1,1,'e',1)) AS macmin,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10_15_([0-9]+)',1,1,'e',1)) AS mac15p,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS andv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,' OS ([0-9]+)_[0-9]',1,1,'e',1)) AS iosv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Version/([0-9]+)',1,1,'e',1)) AS safv FROM s),
r AS (SELECT pk, high, ver, ua, CASE
  WHEN chv IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND chv > 49) OR (nt IN ('6.1','6.2','6.3') AND chv > 109)) THEN 'V1'
  WHEN chv IS NOT NULL AND ua LIKE '%Macintosh%' AND ((macmin <= 10 AND chv > 87) OR (macmin IN (11,12) AND chv > 103) OR (macmin IN (13,14) AND chv > 116) OR (macmin = 15 AND mac15p IS NOT NULL AND mac15p <> 7 AND chv > 128)) THEN 'V2'
  WHEN ffv IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND ffv > 52) OR (nt IN ('6.1','6.2','6.3') AND ffv > 115) OR (ua LIKE '%Macintosh%' AND macmin IN (12,13,14) AND ffv > 115) OR (ua LIKE '%Macintosh%' AND macmin <= 11 AND ffv > 78)) THEN 'V3'
  WHEN (ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%') AND ua LIKE '%Safari/%' AND ua NOT LIKE '%CriOS%' AND ua NOT LIKE '%FxiOS%' AND ua NOT LIKE '%EdgiOS%' AND safv IS NOT NULL AND iosv IS NOT NULL AND safv > iosv AND NOT (safv >= 26 AND iosv = 18) THEN 'V4a'
  WHEN (ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%') AND ua LIKE '%Safari/%' AND ua NOT LIKE '%CriOS%' AND ua NOT LIKE '%FxiOS%' AND ua NOT LIKE '%EdgiOS%' AND safv IS NOT NULL AND iosv IS NOT NULL AND safv < iosv THEN 'V4b'
  WHEN chv IS NOT NULL AND andv IS NOT NULL AND ((andv <= 4 AND chv > 81) OR (andv = 5 AND chv > 95) OR (andv = 6 AND chv > 106) OR (andv = 7 AND chv > 119) OR (andv IN (8,9) AND chv > 138)) THEN 'V5' END AS rule FROM e),
g AS (SELECT rule, ua, COUNT(*) n, COUNT(DISTINCT pk) k, COUNT_IF(high) hi, COUNT_IF(ver) v FROM r WHERE rule IS NOT NULL GROUP BY 1,2),
q AS (SELECT g.*, ROW_NUMBER() OVER (PARTITION BY rule ORDER BY n DESC) rn FROM g)
SELECT LISTAGG(rule||' n'||n||' k'||k||' H'||ROUND(100*hi/n)||' V'||ROUND(100*v/n)||' :: '||LEFT(ua,190), ' ## ') WITHIN GROUP (ORDER BY rule, rn) AS result FROM q WHERE rn <= 5
