-- q0b_first_pass_examples_3dec: Examples behind the first pass: rule|os|browser|JA4 part a + cipher hash|platform|n|%High|keys|top key|top UA.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, p.browser_name_at_session_created AS br, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',4),'::',1) AS plf
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C') AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT s.*, ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AND ua NOT LIKE '%like Mac OS X%' AS chr,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%' AS ffx,
    ua LIKE 'Mozilla/5.0 (%' AND (ua LIKE '%Chrome/%' OR ua LIKE '%Firefox/%' OR ua LIKE '%Version/%Safari/%') AS brw,
    ja4 LIKE 't%' AS tcp, SUBSTR(ja4,2,2) AS tv, SUBSTR(ja4,9,2) AS alpn, SPLIT_PART(ja4,'_',2) AS cb FROM s WHERE ja4 NOT IN ('','--')),
fl AS (SELECT e.*, CASE
  WHEN chr AND tcp AND alpn IN ('h1','00') THEN 'K1'
  WHEN brw AND tv IN ('12','11','10','s3','s2') THEN 'K2'
  WHEN tcp AND cb IN ('a09f3c656075','2802a3db6c62') AND os IN ('Windows','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') THEN 'K3'
  WHEN tcp AND cb = '8daaf6152771' AND os IN ('iOS','iPadOS') THEN 'K4'
  WHEN ffx AND tcp AND cb = '8daaf6152771' THEN 'K5'
  WHEN chr AND tcp AND cb IN ('a09f3c656075','2802a3db6c62') THEN 'K6'
  WHEN os = 'Windows' AND plf NOT LIKE 'Win%' AND plf NOT IN ('','--') THEN 'P1w'
  WHEN os = 'OS X' AND plf <> 'MacIntel' AND plf NOT IN ('','--') THEN 'P1m'
  WHEN os = 'iOS' AND plf NOT IN ('iPhone','iPod','iPad','','--') THEN 'P1i'
  WHEN os = 'iPadOS' AND plf NOT IN ('iPad','MacIntel','','--') THEN 'P1p'
  WHEN os = 'Android' AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1a' END AS rule FROM e),
g AS (SELECT rule, os, br, LEFT(ja4,10)||'_'||cb AS jab, plf, COUNT(*) n, ROUND(100*COUNT_IF(high)/COUNT(*)) hp, COUNT(DISTINCT pk) nk, LEFT(MODE(pk),8) tk, LEFT(MODE(ua),110) tu FROM fl WHERE rule IS NOT NULL GROUP BY 1,2,3,4,5),
r AS (SELECT g.*, ROW_NUMBER() OVER (PARTITION BY rule ORDER BY n DESC) AS rn FROM g)
SELECT LISTAGG(rule||'|'||os||'|'||br||'|'||jab||'|'||plf||'|n'||n||'|H'||hp||'|k'||nk||'|'||tk||'|'||tu, ' ## ') WITHIN GROUP (ORDER BY rule, n DESC) AS result FROM r WHERE rn <= 4
