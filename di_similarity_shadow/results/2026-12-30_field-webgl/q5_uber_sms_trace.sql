-- q5_uber_sms_trace: Uber SMS K1: the two big Bad clusters DI misses (Android+D3D NVIDIA; Firefox UA + Chromium WebGL). 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.latest_risk_band = 'High' AS high, p.was_challenged > 0 AS ch, p.sessions_verified > 0 AS vk, p.os_at_session_created AS os, p.browser_name_at_session_created AS br,
    p.di_highest_signature_at_session_created AS sig, SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl, HOUR(p.session_ts) AS h
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key = '30000F36-CADF-490C-929A-C6A7DD8B33C4' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
c AS (SELECT s.*, CASE WHEN os='Android' AND SPLIT_PART(gl,'::',6) LIKE 'ANGLE (NVIDIA%Direct3D%' THEN 'U1_android_d3d_nvidia'
  WHEN os='Windows' AND br='Firefox' AND SPLIT_PART(gl,'::',2) LIKE '%Chromium%' THEN 'U2_firefox_ua_chromium_webgl' END AS cl FROM s)
SELECT LISTAGG(cl||' n'||n||' H'||hp||'% ch'||cp||'% ver'||vp||'% sigs'||ns||' ja4'||nj||' scr'||nsc||' dp'||ndp||' ua'||nu||' gpu'||ng||' hrs'||nh||' top:'||tg, ' ## ') AS result FROM (
 SELECT cl, COUNT(*) AS n, ROUND(100*COUNT_IF(high)/COUNT(*)) AS hp, ROUND(100*COUNT_IF(ch)/COUNT(*)) AS cp, ROUND(100*COUNT_IF(vk)/COUNT(*)) AS vp,
  COUNT(DISTINCT sig) AS ns, COUNT(DISTINCT SPLIT_PART(sig,'||',2)) AS nj, COUNT(DISTINCT SPLIT_PART(sig,'||',3)) AS nsc, COUNT(DISTINCT SPLIT_PART(sig,'||',4)) AS ndp, COUNT(DISTINCT SPLIT_PART(sig,'||',5)) AS nu,
  COUNT(DISTINCT SPLIT_PART(gl,'::',6)) AS ng, COUNT(DISTINCT h) AS nh, LEFT(MODE(SPLIT_PART(gl,'::',6)),70) AS tg FROM c WHERE cl IS NOT NULL GROUP BY 1)
