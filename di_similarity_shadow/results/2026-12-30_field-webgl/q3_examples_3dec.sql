-- q3_examples_3dec: Top shapes per candidate check (os|browser|version|vendor|renderer|n|%High|keys|top key prefix). 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, p.browser_name_at_session_created AS br, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT s.*, SPLIT_PART(gl,'::',2) AS ver, SPLIT_PART(gl,'::',5) AS vnd, SPLIT_PART(gl,'::',6) AS rnd,
    ua LIKE '%Chrome/%' AND ua NOT LIKE '%like Mac OS X%' AS chromium,
    (ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%') OR (ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%Android%') AS nonchromium FROM s),
f AS (SELECT e.*, rnd IN ('','--') AS none, rnd LIKE 'ANGLE (%' AS angle, rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') AS d3d,
    REGEXP_LIKE(rnd,'^(Apple GPU|Apple M[0-9].*|ANGLE [(]Apple,.*)') AS applegpu,
    REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon).*','i') AS mobgpu,
    REGEXP_SUBSTR(vnd,'^Google Inc[.] [(](.*)[)]$',1,1,'e',1) AS vin, REGEXP_SUBSTR(rnd,'^ANGLE [(]([^,]+),',1,1,'e',1) AS rin FROM e),
fl AS (SELECT f.*, CASE
    WHEN d3d AND os <> 'Windows' THEN 'G2'
    WHEN applegpu AND os IN ('Windows','Android','GNU/Linux','Ubuntu','Chrome OS') THEN 'G3'
    WHEN mobgpu AND (os IN ('iOS','iPadOS','OS X') OR (os = 'Windows' AND NOT angle)) THEN 'G4'
    WHEN (vin IS NOT NULL AND rin IS NOT NULL AND vin <> rin) OR (vnd = 'Apple Inc.' AND NOT applegpu AND NOT none) THEN 'G5'
    WHEN NOT none AND chromium AND ver NOT LIKE '%Chromium%' THEN 'G6a'
    WHEN NOT none AND nonchromium AND ver LIKE '%Chromium%' THEN 'G6b'
    WHEN none AND os = 'Android' THEN 'G9m' END AS rule FROM f),
g AS (SELECT rule, os, br, LEFT(ver,22) AS v, LEFT(vnd,24) AS vn, LEFT(rnd,55) AS rn, COUNT(*) AS n, ROUND(100*COUNT_IF(high)/COUNT(*)) AS hp, COUNT(DISTINCT pk) AS nk, MODE(pk) AS tk FROM fl WHERE rule IS NOT NULL GROUP BY 1,2,3,4,5,6),
r AS (SELECT g.*, ROW_NUMBER() OVER (PARTITION BY rule ORDER BY n DESC) AS rn2 FROM g)
SELECT LISTAGG(rule||'|'||os||'|'||br||'|'||v||'|'||vn||'|'||rn||'|n'||n||'|H'||hp||'|k'||nk||'|'||LEFT(tk,8), ' ## ') WITHIN GROUP (ORDER BY rule, n DESC) AS result FROM r WHERE rn2 <= 6
