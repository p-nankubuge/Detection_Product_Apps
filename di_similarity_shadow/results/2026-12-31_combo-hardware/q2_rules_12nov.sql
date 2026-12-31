-- q2_rules_12nov: hardware consistency checks (GPU vs UA browser, cores, mobile flag, touch, screen). Lift vs key x platform baseline, keys up. 1/32 sample, 12 Nov 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded. UA OS from the UA string (D-28).
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr, SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rnd
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13'),
e AS (SELECT s.*,
    CASE WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPod%' THEN 'iOS' WHEN ua LIKE '%iPad%' THEN 'iPadOS' WHEN ua LIKE '%Android%' THEN 'Android'
         WHEN ua LIKE '%Windows NT%' THEN 'Windows' WHEN ua LIKE '%Macintosh%' THEN 'Mac' WHEN ua LIKE '%CrOS%' THEN 'ChromeOS'
         WHEN ua LIKE '%X11;%' OR ua LIKE '%Linux x86_64%' THEN 'Linux' END AS uos,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AND ua NOT LIKE '%Android%' AS chr_desk,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%CriOS/%' AND ua NOT LIKE '%FxiOS/%' AND ua NOT LIKE '%EdgiOS/%' AND ua NOT LIKE '%Android%' AS safari,
    SPLIT_PART(dp,'::',2) AS mob, TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores, TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS touch,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)) AS sw,
    rnd IN ('','--') AS nogl,
    REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon).*','i') AS mobgpu,
    REGEXP_LIKE(rnd,'.*(Direct3D|D3D|GeForce|NVIDIA|Radeon|AMD |Intel[(]R[)]|Intel, |Iris|UHD Graphics|HD Graphics).*') AND NOT REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe|Adreno|Mali).*','i') AS deskgpu
  FROM s),
f AS (SELECT e.*, CASE WHEN uos IN ('iOS','iPadOS','Android') THEN 'mob' WHEN uos IS NOT NULL THEN 'desk' ELSE 'oth' END AS plat FROM e),
fl AS (SELECT pk, plat, high,
  CASE WHEN chr_desk AND uos IN ('Windows','Mac','Linux','ChromeOS') AND rnd = 'Apple GPU' THEN 'H1_chromium_desk_ua_webkit_masked_gpu' END r1,
  CASE WHEN safari AND rnd LIKE 'ANGLE (%' THEN 'H2_safari_ua_angle_renderer' END r2,
  CASE WHEN chr_desk AND uos = 'Mac' AND REGEXP_LIKE(rnd,'.*Apple M[0-9].*') AND cores < 8 THEN 'H3_apple_silicon_chrome_lt8_cores' END r3,
  CASE WHEN deskgpu AND mob = '1' THEN 'H4_desktop_gpu_mobile_flag' END r4,
  CASE WHEN mobgpu AND uos = 'Android' AND sw >= 1280 THEN 'H5_android_phone_gpu_wide_screen' END r5,
  CASE WHEN mobgpu AND uos IN ('Android','iOS','iPadOS') AND touch = 0 THEN 'H6_phone_gpu_no_touch' END r6,
  CASE WHEN deskgpu AND uos IN ('Android','iOS','iPadOS') AND touch > 0 THEN 'H7_desktop_gpu_mobile_ua_touch' END r7,
  CASE WHEN uos = 'Android' AND mobgpu AND cores IN (1) THEN 'H8_android_1_core' END r8
  FROM f),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (r1,r2,r3,r4,r5,r6,r7,r8))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' '||plat||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
