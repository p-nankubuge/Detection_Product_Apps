-- q0_first_pass_os_column_3dec: First pass (3 Dec), using the DI os column as the claimed OS. Superseded by q2/q3, which take the OS from the UA string itself (see q1).
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',4),'::',1) AS plf
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C') AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT s.*, CASE WHEN os IN ('iOS','iPadOS','Android') THEN 'mob' WHEN os IN ('Windows','OS X','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') THEN 'desk' ELSE 'oth' END AS plat,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AND ua NOT LIKE '%like Mac OS X%' AS chr,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%' AS ffx,
    ua LIKE 'Mozilla/5.0 (%' AND (ua LIKE '%Chrome/%' OR ua LIKE '%Firefox/%' OR ua LIKE '%Version/%Safari/%') AS brw,
    ja4 LIKE 't%' AS tcp, SUBSTR(ja4,2,2) AS tv, SUBSTR(ja4,9,2) AS alpn, SPLIT_PART(ja4,'_',2) AS cb FROM s WHERE ja4 NOT IN ('','--')),
fl AS (SELECT pk, plat, high,
  CASE WHEN chr AND tcp AND alpn IN ('h1','00') THEN 'K1_chromium_h1_or_noalpn' END r1,
  CASE WHEN brw AND tv IN ('12','11','10','s3','s2') THEN 'K2_browser_tls12_or_lower' END r2,
  CASE WHEN tcp AND cb IN ('a09f3c656075','2802a3db6c62') AND os IN ('Windows','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') THEN 'K3_apple_tls_on_win_linux' END r3,
  CASE WHEN tcp AND cb = '8daaf6152771' AND os IN ('iOS','iPadOS') THEN 'K4_chrome_tls_on_ios' END r4,
  CASE WHEN ffx AND tcp AND cb = '8daaf6152771' THEN 'K5_firefox_ua_chrome_tls' END r5,
  CASE WHEN chr AND tcp AND cb IN ('a09f3c656075','2802a3db6c62') THEN 'K6_chromium_ua_apple_tls' END r6,
  CASE WHEN os = 'Windows' AND plf NOT LIKE 'Win%' AND plf NOT IN ('','--') THEN 'P1w_windows_platform_mismatch' END r7,
  CASE WHEN os = 'OS X' AND plf <> 'MacIntel' AND plf NOT IN ('','--') THEN 'P1m_mac_platform_mismatch' END r8,
  CASE WHEN os = 'iOS' AND plf NOT IN ('iPhone','iPod','iPad','','--') THEN 'P1i_ios_platform_mismatch' END r9,
  CASE WHEN os = 'iPadOS' AND plf NOT IN ('iPad','MacIntel','','--') THEN 'P1p_ipados_platform_mismatch' END r10,
  CASE WHEN os = 'Android' AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1a_android_desktop_or_apple_platform' END r11,
  CASE WHEN os IN ('GNU/Linux','Ubuntu','Fedora','Debian','Chrome OS') AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad') THEN 'P1l_linux_win_or_apple_platform' END r12
  FROM e),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (r1,r2,r3,r4,r5,r6,r7,r8,r9,r10,r11,r12))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' '||plat||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
