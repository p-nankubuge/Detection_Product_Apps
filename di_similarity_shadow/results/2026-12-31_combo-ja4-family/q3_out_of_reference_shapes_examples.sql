-- q3_out_of_reference_shapes_examples: Top 4 out-of-reference shapes per family, both dates pooled (reference built on the same pooled data), with %High and %verified. 1/32 sample.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key and Payoneer proxy keys excluded, DI-signature sessions only.
WITH rs0 AS (SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, COALESCE(p.sessions_verified,0) > 0 AS ver
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))
    AND SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) NOT IN ('','--')),
e AS (SELECT pk, high, ver, (SELECT 1) AS one, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp, CASE WHEN ua NOT LIKE 'Mozilla/5.0 (%' THEN 'nonbrowser'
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
   ELSE 'other' END AS fam, ua LIKE '%2026-12-03%' AS dummy FROM rs0),
rf AS (SELECT fam, shp, COUNT(*) n, COUNT(DISTINCT pk) k, COUNT_IF(high) hi, COUNT_IF(ver) v FROM e GROUP BY 1,2),
rft AS (SELECT fam, SUM(n) tn FROM rf GROUP BY 1),
r AS (SELECT rf.*, rft.tn, ROW_NUMBER() OVER (PARTITION BY rf.fam ORDER BY rf.n DESC) rn FROM rf JOIN rft ON rft.fam=rf.fam
  WHERE NOT (rf.n >= 0.001*rft.tn AND rf.k >= 5) AND rf.fam NOT IN ('nonbrowser','other'))
SELECT LISTAGG(fam||' '||shp||' n'||n||' k'||k||' H'||ROUND(100*hi/n)||' V'||ROUND(100*v/n), ' ## ') WITHIN GROUP (ORDER BY fam, rn) AS result FROM r WHERE rn<=4
