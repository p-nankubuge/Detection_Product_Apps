-- q1_profile_shapes_by_family_03dec: Top 6 JA4 shapes per browser family (shape = JA4 chars 1-4 + ALPN + cipher hash). 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key and Payoneer proxy keys excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp,
  CASE WHEN ua NOT LIKE 'Mozilla/5.0 (%' THEN 'nonbrowser'
   WHEN ua LIKE '%Android%' AND (ua LIKE '%; wv)%' OR ua LIKE '%Version/4.0 Chrome/%') THEN 'and_webview'
   WHEN ua LIKE '%EdgiOS/%' THEN 'ios_edge' WHEN ua LIKE '%CriOS/%' THEN 'ios_chrome' WHEN ua LIKE '%FxiOS/%' THEN 'ios_firefox'
   WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%' THEN 'ios_webkit'
   WHEN ua LIKE '%SamsungBrowser/%' THEN 'and_samsung'
   WHEN ua LIKE '%Android%' AND ua LIKE '%Firefox/%' THEN 'and_firefox'
   WHEN ua LIKE '%Android%' AND (ua LIKE '%EdgA/%' OR ua LIKE '%OPR/%') THEN 'and_edge_opera'
   WHEN ua LIKE '%Android%' AND ua LIKE '%Chrome/%' THEN 'and_chrome'
   WHEN ua LIKE '%Firefox/%' THEN 'desk_firefox'
   WHEN ua LIKE '%Edg/%' THEN 'desk_edge' WHEN ua LIKE '%OPR/%' THEN 'desk_opera'
   WHEN ua LIKE '%Chrome/%' THEN 'desk_chrome'
   WHEN ua LIKE '%Macintosh%' AND ua LIKE '%Version/%Safari/%' THEN 'mac_safari'
   ELSE 'other' END AS fam
  FROM s WHERE ja4 NOT IN ('','--')),
fs AS (SELECT fam, shp, COUNT(*) n, COUNT_IF(high) hi, COUNT(DISTINCT pk) k FROM e GROUP BY 1,2),
ft AS (SELECT fam, SUM(n) tn, SUM(hi) thi, COUNT(*) nshp FROM fs GROUP BY 1),
r AS (SELECT fs.*, ft.tn, ft.thi, ft.nshp, ROW_NUMBER() OVER (PARTITION BY fs.fam ORDER BY fs.n DESC) rn FROM fs JOIN ft USING (fam))
SELECT LISTAGG(CASE WHEN rn=1 THEN '## '||fam||' n'||tn||' H'||ROUND(100*thi/tn)||'% shapes'||nshp||' :: ' ELSE '' END || shp||' '||ROUND(100*n/tn,1)||'% H'||ROUND(100*hi/n)||' k'||k, ' | ') WITHIN GROUP (ORDER BY fam, rn) AS result FROM r WHERE rn<=6
