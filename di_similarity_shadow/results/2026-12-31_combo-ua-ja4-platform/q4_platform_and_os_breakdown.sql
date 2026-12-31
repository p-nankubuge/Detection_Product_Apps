-- q4_platform_and_os_breakdown: Bad candidates and N1: which platform value / OS pair and which GPU family, n, %High, %verified, keys, top key. Both dates.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT IFF(p.session_ts < '2026-12-01','N','D') AS d, p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver, p.os_at_session_created AS os, p.ua_at_session_created AS ua,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',4),'::',1) AS plf, SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rnd
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C') AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
e AS (SELECT s.*, CASE WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPod%' THEN 'iOS' WHEN ua LIKE '%iPad%' THEN 'iPadOS' WHEN ua LIKE '%Android%' THEN 'Android'
         WHEN ua LIKE '%Windows NT%' THEN 'Windows' WHEN ua LIKE '%Macintosh%' THEN 'Mac' WHEN ua LIKE '%CrOS%' THEN 'ChromeOS'
         WHEN ua LIKE '%X11;%' OR ua LIKE '%Linux x86_64%' THEN 'Linux' END AS uos,
    CASE os WHEN 'OS X' THEN 'Mac' WHEN 'Chrome OS' THEN 'ChromeOS' WHEN 'GNU/Linux' THEN 'Linux' WHEN 'Ubuntu' THEN 'Linux' WHEN 'Fedora' THEN 'Linux' WHEN 'Debian' THEN 'Linux' ELSE os END AS dos,
    CASE WHEN rnd IN ('','--') THEN 'none' WHEN REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe).*','i') THEN 'sw' WHEN REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') THEN 'd3d' WHEN REGEXP_LIKE(rnd,'.*(Apple).*') THEN 'apple'
      WHEN REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis).*','i') THEN 'mobgpu' ELSE 'other' END AS gpu FROM s WHERE plf NOT IN ('','--')),
fl AS (SELECT e.*, CASE
  WHEN uos = 'Windows' AND plf NOT LIKE 'Win%' THEN 'P1w'
  WHEN uos = 'Mac' AND plf <> 'MacIntel' THEN 'P1m'
  WHEN uos IN ('iOS','iPadOS') AND plf NOT IN ('iPhone','iPod','iPad','MacIntel') THEN 'P1i'
  WHEN uos = 'Android' AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1a'
  WHEN uos IN ('Linux','ChromeOS') AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1l'
  WHEN uos IS NOT NULL AND dos IS NOT NULL AND uos <> dos AND NOT (uos='Mac' AND dos='iPadOS') THEN 'N1' END AS rule FROM e),
g AS (SELECT rule, d, IFF(rule='N1', uos||'>'||dos, plf) AS v, gpu, COUNT(*) n, ROUND(100*COUNT_IF(high)/COUNT(*)) hp, ROUND(100*COUNT_IF(ver)/COUNT(*)) vp, COUNT(DISTINCT pk) nk, LEFT(MODE(pk),8) tk FROM fl WHERE rule IS NOT NULL GROUP BY 1,2,3,4),
r AS (SELECT g.*, ROW_NUMBER() OVER (PARTITION BY rule, d ORDER BY n DESC) rn FROM g)
SELECT LISTAGG(rule||' '||d||' '||v||' gpu='||gpu||' n'||n||' H'||hp||' V'||vp||' k'||nk||' '||tk, ' ## ') WITHIN GROUP (ORDER BY rule, d, n DESC) AS result FROM r WHERE rn <= 6
