-- q2_rules_03dec: All combination checks, UA OS taken from the UA string. Lift vs key x platform baseline, keys up. 1/32 sample, 3 Dec 2026. Payoneer proxy keys excluded.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',4),'::',1) AS plf
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT s.*,
    CASE WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPod%' THEN 'iOS' WHEN ua LIKE '%iPad%' THEN 'iPadOS' WHEN ua LIKE '%Android%' THEN 'Android'
         WHEN ua LIKE '%Windows NT%' THEN 'Windows' WHEN ua LIKE '%Macintosh%' THEN 'Mac' WHEN ua LIKE '%CrOS%' THEN 'ChromeOS'
         WHEN ua LIKE '%X11;%' OR ua LIKE '%Linux x86_64%' THEN 'Linux' END AS uos,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AS chr,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Firefox/%' AS ffx,
    ua LIKE 'Mozilla/5.0 (%' AND (ua LIKE '%Chrome/%' OR ua LIKE '%Firefox/%' OR ua LIKE '%Version/%Safari/%' OR ua LIKE '%CriOS/%' OR ua LIKE '%FxiOS/%') AS brw,
    ja4 LIKE 't%' AS tcp, SUBSTR(ja4,2,2) AS tv, SUBSTR(ja4,9,2) AS alpn, SPLIT_PART(ja4,'_',2) AS cb FROM s),
f AS (SELECT e.*, CASE WHEN uos IN ('iOS','iPadOS','Android') THEN 'mob' WHEN uos IS NOT NULL THEN 'desk' ELSE 'oth' END AS plat,
    CASE os WHEN 'OS X' THEN 'Mac' WHEN 'Chrome OS' THEN 'ChromeOS' WHEN 'GNU/Linux' THEN 'Linux' WHEN 'Ubuntu' THEN 'Linux' WHEN 'Fedora' THEN 'Linux' WHEN 'Debian' THEN 'Linux' ELSE os END AS dos,
    ja4 NOT IN ('','--') AS hasja4, plf NOT IN ('','--') AS hasplf FROM e),
fl AS (SELECT pk, plat, high,
  CASE WHEN uos IS NOT NULL AND dos IS NOT NULL AND uos <> dos AND NOT (uos='Mac' AND dos='iPadOS') THEN 'N1_ua_os_ne_di_os' END r1,
  CASE WHEN uos='Mac' AND dos='iPadOS' THEN 'N1b_mac_ua_ipados_os' END r2,
  CASE WHEN hasja4 AND chr AND uos <> 'iOS' AND uos <> 'iPadOS' AND tcp AND alpn IN ('h1','00') THEN 'K1_chromium_h1_or_noalpn' END r3,
  CASE WHEN hasja4 AND brw AND tv IN ('12','11','10','s3','s2') THEN 'K2_browser_tls12_or_lower' END r4,
  CASE WHEN hasja4 AND tcp AND cb IN ('a09f3c656075','2802a3db6c62') AND uos IN ('Windows','Linux','ChromeOS','Android') THEN 'K3_apple_tls_ua_not_apple' END r5,
  CASE WHEN hasja4 AND tcp AND cb = '8daaf6152771' AND uos IN ('iOS','iPadOS') AND ua LIKE '%CriOS/%' THEN 'K4c_chrome_tls_ios_crios' END r6,
  CASE WHEN hasja4 AND tcp AND cb = '8daaf6152771' AND uos IN ('iOS','iPadOS') AND ua NOT LIKE '%CriOS/%' THEN 'K4s_chrome_tls_ios_other' END r7,
  CASE WHEN hasja4 AND ffx AND uos NOT IN ('iOS','iPadOS') AND tcp AND cb = '8daaf6152771' THEN 'K5_firefox_ua_chrome_tls' END r8,
  CASE WHEN hasja4 AND chr AND uos = 'Mac' AND tcp AND cb IN ('a09f3c656075','2802a3db6c62') THEN 'K6_mac_chrome_ua_apple_tls' END r9,
  CASE WHEN hasplf AND uos = 'Windows' AND plf NOT LIKE 'Win%' THEN 'P1w_win_ua_platform' END r10,
  CASE WHEN hasplf AND uos = 'Mac' AND plf NOT IN ('MacIntel') THEN 'P1m_mac_ua_platform' END r11,
  CASE WHEN hasplf AND uos IN ('iOS','iPadOS') AND plf NOT IN ('iPhone','iPod','iPad','MacIntel') THEN 'P1i_ios_ua_platform' END r12,
  CASE WHEN hasplf AND uos IN ('iOS') AND plf = 'MacIntel' THEN 'P1im_iphone_ua_macintel' END r13,
  CASE WHEN hasplf AND uos = 'Android' AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1a_android_ua_platform' END r14,
  CASE WHEN hasplf AND uos IN ('Linux','ChromeOS') AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1l_linux_ua_platform' END r15
  FROM f),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (r1,r2,r3,r4,r5,r6,r7,r8,r9,r10,r11,r12,r13,r14,r15))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' '||plat||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
