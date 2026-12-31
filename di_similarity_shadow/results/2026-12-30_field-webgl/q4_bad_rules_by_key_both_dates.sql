-- q4_bad_rules_by_key_both_dates: Final Bad candidates WB1-WB5: totals, % High, % verified, lift, top 5 keys (prefix:n/High%/key baseline High%). Both dates.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT IFF(p.session_ts < '2026-12-01','N12','D03') AS d, p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver_ok, p.os_at_session_created AS os, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
f AS (SELECT d, pk, high, ver_ok, os, SPLIT_PART(gl,'::',2) AS ver, SPLIT_PART(gl,'::',6) AS rnd,
    (ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%') OR (ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%Android%') AS nonchromium FROM s),
fl AS (SELECT d, pk, high, ver_ok, CASE
    WHEN os IN ('iOS','iPadOS','Android','OS X') AND REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe).*','i') THEN 'WB1_sw_on_apple_android'
    WHEN os <> 'Windows' AND rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') THEN 'WB2_d3d_not_windows'
    WHEN os IN ('Windows','Android','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') AND REGEXP_LIKE(rnd,'^(Apple GPU|Apple M[0-9].*|ANGLE [(]Apple,.*)') THEN 'WB3_apple_gpu_not_apple'
    WHEN REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon).*','i') AND (os IN ('iOS','iPadOS','OS X') OR (os = 'Windows' AND rnd NOT LIKE 'ANGLE (%')) THEN 'WB4_mobile_gpu_wrong_os'
    WHEN nonchromium AND ver LIKE '%Chromium%' THEN 'WB5_chromium_webgl_nonchromium_ua' END AS rule FROM f),
kb AS (SELECT d, pk, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
rk AS (SELECT fl.rule, fl.d, fl.pk, COUNT(*) AS n, COUNT_IF(high) AS hi, COUNT_IF(ver_ok) AS vk, MAX(kb.hr) AS hr FROM fl JOIN kb ON kb.d=fl.d AND kb.pk=fl.pk WHERE rule IS NOT NULL GROUP BY 1,2,3),
tot AS (SELECT rule, d, SUM(n) AS n, ROUND(100*SUM(hi)/SUM(n)) AS hp, ROUND(100*SUM(vk)/SUM(n)) AS vp, COUNT(*) AS nk, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift FROM rk GROUP BY 1,2),
topk AS (SELECT rule, d, LISTAGG(LEFT(pk,8)||':'||n||'/H'||ROUND(100*hi/n)||'/b'||ROUND(100*hr), ' ') WITHIN GROUP (ORDER BY n DESC) AS ks FROM (SELECT rk.*, ROW_NUMBER() OVER (PARTITION BY rule,d ORDER BY n DESC) AS r FROM rk) WHERE r<=5 GROUP BY 1,2)
SELECT LISTAGG(t.rule||' '||t.d||' n'||t.n||' H'||t.hp||'% ver'||t.vp||'% keys'||t.nk||' x'||COALESCE(t.lift::STRING,'-')||' | '||k.ks, ' ## ') WITHIN GROUP (ORDER BY t.rule, t.d DESC) AS result FROM tot t JOIN topk k ON k.rule=t.rule AND k.d=t.d
