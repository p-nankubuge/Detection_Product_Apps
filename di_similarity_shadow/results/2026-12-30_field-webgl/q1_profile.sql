-- q1_profile: WebGL profile by platform group: version, GLSL, max texture, vendor, renderer family x OS, bits. 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.latest_risk_band = 'High' AS high, p.os_at_session_created AS os, SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT high, os, SPLIT_PART(gl,'::',1) AS h, SPLIT_PART(gl,'::',2) AS ver, SPLIT_PART(gl,'::',3) AS glsl, SPLIT_PART(gl,'::',4) AS md, SPLIT_PART(gl,'::',5) AS vnd, SPLIT_PART(gl,'::',6) AS rnd, SPLIT_PART(gl,'::',7) AS bits,
    CASE WHEN os IN ('iOS','iPadOS','Android') THEN 'mob' WHEN os IN ('Windows','OS X','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') THEN 'desk' ELSE 'oth' END AS plat FROM s),
f AS (SELECT e.*, CASE
    WHEN rnd IN ('','--') THEN 'none'
    WHEN REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe|VMware|VirtualBox|Basic Render).*','i') THEN 'software'
    WHEN rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') THEN 'angle-d3d'
    WHEN rnd LIKE 'ANGLE (%' AND rnd LIKE '%Metal%' THEN 'angle-metal'
    WHEN rnd LIKE 'ANGLE (%' THEN 'angle-gl/vk'
    WHEN rnd = 'Apple GPU' THEN 'apple-gpu-masked'
    WHEN REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon|IMG|Vivante|GE8320).*','i') THEN 'mobile-gpu'
    WHEN REGEXP_LIKE(rnd,'^Apple M[0-9].*') THEN 'apple-silicon'
    WHEN REGEXP_LIKE(rnd,'.*(Intel|NVIDIA|GeForce|AMD|Radeon|Quadro).*','i') THEN 'desktop-gpu-plain'
    ELSE 'other' END AS fam FROM e),
r AS (
  SELECT 'A' AS sec, plat AS o, 'A '||plat||' n'||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% distinct: hash '||COUNT(DISTINCT h)||' rest '||COUNT(DISTINCT ver||glsl||md||vnd||rnd||bits)||' rnd '||COUNT(DISTINCT rnd)||' | rnd none '||COUNT_IF(rnd IN ('','--')) AS t FROM f GROUP BY plat
  UNION ALL SELECT 'B', LPAD(COUNT(*)::STRING,8,'0'), 'B ver: '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||ver FROM f GROUP BY ver QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 6
  UNION ALL SELECT 'C', LPAD(COUNT(*)::STRING,8,'0'), 'C glsl: '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||glsl FROM f GROUP BY glsl QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 6
  UNION ALL SELECT 'D', plat||LPAD(COUNT(*)::STRING,8,'0'), 'D md '||plat||': '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||md FROM f GROUP BY plat, md QUALIFY ROW_NUMBER() OVER (PARTITION BY plat ORDER BY COUNT(*) DESC) <= 6
  UNION ALL SELECT 'E', LPAD(COUNT(*)::STRING,8,'0'), 'E vnd: '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||vnd FROM f GROUP BY vnd QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 12
  UNION ALL SELECT 'F', LPAD(COUNT(*)::STRING,8,'0'), 'F fam x os: '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||fam||' / '||os FROM f GROUP BY fam, os QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 40
  UNION ALL SELECT 'G', LPAD(COUNT(*)::STRING,8,'0'), 'G bits: '||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% '||bits FROM f GROUP BY bits QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 8
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM r
