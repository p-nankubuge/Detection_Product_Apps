-- q2a_candidate_rules_12nov: All candidate WebGL checks, lift vs key x platform baseline, keys up. 1/32 sample, 12 Nov 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13'),
e AS (SELECT s.*, SPLIT_PART(gl,'::',2) AS ver, SPLIT_PART(gl,'::',4) AS md, SPLIT_PART(gl,'::',5) AS vnd, SPLIT_PART(gl,'::',6) AS rnd, SPLIT_PART(gl,'::',7) AS bits,
    CASE WHEN os IN ('iOS','iPadOS','Android') THEN 'mob' WHEN os IN ('Windows','OS X','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') THEN 'desk' ELSE 'oth' END AS plat,
    ua LIKE '%Chrome/%' AND ua NOT LIKE '%like Mac OS X%' AS chromium,
    (ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%') OR (ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%Android%') AS nonchromium
  FROM s),
f AS (SELECT e.*, rnd IN ('','--') AS none,
    REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe|VMware|VirtualBox|Basic Render).*','i') AS sw,
    rnd LIKE 'ANGLE (%' AS angle, rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') AS d3d,
    REGEXP_LIKE(rnd,'^(Apple GPU|Apple M[0-9].*|ANGLE [(]Apple,.*)') AS applegpu,
    REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon).*','i') AS mobgpu,
    REGEXP_SUBSTR(vnd,'^Google Inc[.] [(](.*)[)]$',1,1,'e',1) AS vin, REGEXP_SUBSTR(rnd,'^ANGLE [(]([^,]+),',1,1,'e',1) AS rin FROM e),
fl AS (SELECT pk, plat, high,
    CASE WHEN sw AND os IN ('iOS','iPadOS','Android','OS X') THEN 'G1_sw_apple_android' END AS r1,
    CASE WHEN sw AND os NOT IN ('iOS','iPadOS','Android','OS X') THEN 'G1w_sw_other' END AS r2,
    CASE WHEN d3d AND os <> 'Windows' THEN 'G2_d3d_not_windows' END AS r3,
    CASE WHEN applegpu AND os IN ('Windows','Android','GNU/Linux','Ubuntu','Chrome OS') THEN 'G3_apple_gpu_not_apple' END AS r4,
    CASE WHEN mobgpu AND (os IN ('iOS','iPadOS','OS X') OR (os = 'Windows' AND NOT angle)) THEN 'G4_mobile_gpu_wrong_os' END AS r5,
    CASE WHEN (vin IS NOT NULL AND rin IS NOT NULL AND vin <> rin) OR (vnd = 'Apple Inc.' AND NOT applegpu AND NOT none) THEN 'G5_vendor_renderer_mismatch' END AS r6,
    CASE WHEN NOT none AND ((chromium AND ver NOT LIKE '%Chromium%') OR (nonchromium AND ver LIKE '%Chromium%')) THEN 'G6_format_vs_browser' END AS r7,
    CASE WHEN NOT none AND NOT sw AND chromium AND os IN ('Windows','OS X') AND NOT angle THEN 'G6b_desk_chromium_no_angle' END AS r8,
    CASE WHEN md <> '--,--' AND md <> '--' AND (SPLIT_PART(md,',',1) <> SPLIT_PART(md,',',2) OR SPLIT_PART(md,',',1) NOT IN ('4096','8192','16383','16384','32767','32768','65536')) THEN 'G7_odd_max_texture' END AS r9,
    CASE WHEN bits = '16,16,1024,16' THEN 'G8_bits_1024' END AS r10,
    CASE WHEN none THEN 'G9_webgl_missing' END AS r11,
    CASE WHEN NOT none AND gl LIKE '%--%' THEN 'G11_partial' END AS r12 FROM f),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (r1,r2,r3,r4,r5,r6,r7,r8,r9,r10,r11,r12))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' '||plat||' n'||n||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
