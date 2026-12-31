-- q5a_v2_ref12nov_test03dec: FINAL. As q2a, but TCP JA4s carrying the QUIC cipher hash 55b375c5d22e (Pinterest / Adobe ARP K8 proxy relays) are excluded from reference and test.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key and Payoneer proxy keys excluded, DI-signature sessions only.
WITH rs0 AS (SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13'),
r1 AS (SELECT pk, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp, CASE WHEN ua NOT LIKE 'Mozilla/5.0 (%' THEN 'nonbrowser'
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
   ELSE 'other' END AS fam FROM rs0 WHERE NOT high AND ja4 NOT IN ('','--') AND NOT (ja4 LIKE 't%' AND SPLIT_PART(ja4,'_',2)='55b375c5d22e')),
rf AS (SELECT fam, shp, COUNT(*) n, COUNT(DISTINCT pk) k FROM r1 GROUP BY 1,2),
rft AS (SELECT fam, SUM(n) tn FROM rf GROUP BY 1),
refm AS (SELECT rf.fam AS rfam, rf.shp AS rshp FROM rf JOIN rft ON rft.fam=rf.fam WHERE rf.n >= 0.001*rft.tn AND rf.k >= 5),
anyref AS (SELECT DISTINCT rshp AS ashp FROM refm),
ts0 AS (SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
t AS (SELECT pk, high, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp, CASE WHEN ua NOT LIKE 'Mozilla/5.0 (%' THEN 'nonbrowser'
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
   ELSE 'other' END AS fam FROM ts0 WHERE ja4 NOT IN ('','--') AND NOT (ja4 LIKE 't%' AND SPLIT_PART(ja4,'_',2)='55b375c5d22e')),
t2 AS (SELECT t.pk, t.high, t.shp, t.fam, CASE WHEN t.fam LIKE 'and_%' OR t.fam LIKE 'ios_%' THEN 'mob' WHEN t.fam LIKE 'desk_%' OR t.fam='mac_safari' THEN 'desk' ELSE 'oth' END AS plat,
   m.rshp IS NOT NULL AS inref, a.ashp IS NOT NULL AS inany FROM t LEFT JOIN refm m ON m.rfam=t.fam AND m.rshp=t.shp LEFT JOIN anyref a ON a.ashp=t.shp),
fl AS (SELECT pk, plat, high,
   CASE WHEN plat<>'oth' AND NOT inref THEN 'J1_not_in_family_ref' END c1,
   CASE WHEN plat<>'oth' AND NOT inref AND inany THEN 'J1x_other_family_shape' END c2,
   CASE WHEN plat<>'oth' AND NOT inref AND NOT inany THEN 'J1u_unknown_shape' END c3,
   CASE WHEN plat<>'oth' AND NOT inref AND SUBSTR(shp,2,2)='13' THEN 'J1t13_not_in_ref_tls13' END c4,
   CASE WHEN plat<>'oth' AND NOT inref THEN 'J1f_'||fam END c5
  FROM t2),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (c1,c2,c3,c4,c5))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2),
tot AS (SELECT plat, COUNT(*) n FROM t2 GROUP BY 1)
SELECT (SELECT LISTAGG(plat||' total n'||n, ' ; ') FROM tot) || ' ## ' || (SELECT COUNT(*) FROM refm)||' ref pairs ## ' ||
 LISTAGG(rule||' '||plat||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
