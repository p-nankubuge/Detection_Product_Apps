-- q6_doordash_k4_d3d_vs_ubuntu: DoorDash ATM PoV K4 (9FB8A1A8), unsampled, 12 Nov + 3 Dec: Linux+Direct3D group (WB2) vs the round-7 X11 Ubuntu Chrome fleet. A totals, B UAs, C renderers, D screens, E device_params, F JA4, G per hour, H shared dp+screen (no row = 0), I shared JA4.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY.
WITH b AS (
  SELECT IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, HOUR(p.session_ts) AS hr, p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua, p.os_at_session_created AS os, p.browser_name_at_session_created AS br, p.di_highest_signature_at_session_created AS sig
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.public_key = '9FB8A1A8-6ABD-4790-B6EA-E2058C1A594D' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
e AS (SELECT b.*, SPLIT_PART(sig,'||',2) AS ja4, SPLIT_PART(sig,'||',3) AS scr, SPLIT_PART(sig,'||',4) AS dp, SPLIT_PART(SPLIT_PART(sig,'||',6),'::',6) AS rnd,
    REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) LIKE 'X11; Ubuntu%' AND ua LIKE '%Chrome/%' AS ub,
    os <> 'Windows' AND rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') AS d3d FROM b),
g AS (SELECT e.*, CASE WHEN ub AND d3d THEN 'BOTH' WHEN ub THEN 'UB_only' WHEN d3d THEN 'D3D_only' END AS grp FROM e),
x AS (SELECT * FROM g WHERE grp IS NOT NULL),
rs AS (
 SELECT 'A' s, win||grp o, 'A '||win||' '||grp||' n'||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*),1)||'% chal'||ROUND(100*COUNT_IF(chal)/COUNT(*),1)||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*),1)||'% ua'||COUNT(DISTINCT ua)||' ja4 '||COUNT(DISTINCT ja4)||' scr '||COUNT(DISTINCT scr)||' dp '||COUNT(DISTINCT dp)||' rnd '||COUNT(DISTINCT rnd)||' hrs '||COUNT(DISTINCT hr) t FROM x GROUP BY win, grp
 UNION ALL SELECT 'B', LPAD(COUNT(*)::STRING,8,'0'), 'B '||win||' '||grp||' ua '||COUNT(*)||' / '||ua FROM x GROUP BY win,grp,ua QUALIFY ROW_NUMBER() OVER (PARTITION BY win,grp ORDER BY COUNT(*) DESC) <= 3
 UNION ALL SELECT 'C', LPAD(COUNT(*)::STRING,8,'0'), 'C '||win||' '||grp||' rnd '||COUNT(*)||' / '||LEFT(rnd,90) FROM x GROUP BY win,grp,rnd QUALIFY ROW_NUMBER() OVER (PARTITION BY win,grp ORDER BY COUNT(*) DESC) <= 4
 UNION ALL SELECT 'D', LPAD(COUNT(*)::STRING,8,'0'), 'D '||win||' '||grp||' scr '||COUNT(*)||' / '||scr FROM x GROUP BY win,grp,scr QUALIFY ROW_NUMBER() OVER (PARTITION BY win,grp ORDER BY COUNT(*) DESC) <= 4
 UNION ALL SELECT 'E', LPAD(COUNT(*)::STRING,8,'0'), 'E '||win||' '||grp||' dp '||COUNT(*)||' / '||dp FROM x GROUP BY win,grp,dp QUALIFY ROW_NUMBER() OVER (PARTITION BY win,grp ORDER BY COUNT(*) DESC) <= 4
 UNION ALL SELECT 'F', LPAD(COUNT(*)::STRING,8,'0'), 'F '||win||' '||grp||' ja4 '||COUNT(*)||' / '||ja4 FROM x GROUP BY win,grp,ja4 QUALIFY ROW_NUMBER() OVER (PARTITION BY win,grp ORDER BY COUNT(*) DESC) <= 3
 UNION ALL SELECT 'G', win||grp, 'G '||win||' '||grp||' per hour: '||LISTAGG(hr||':'||c, ' ') WITHIN GROUP (ORDER BY hr) FROM (SELECT win,grp,hr,COUNT(*) c FROM x GROUP BY 1,2,3) GROUP BY win,grp
 UNION ALL SELECT 'H', win, 'H '||win||' shared dp+scr between UB and D3D groups: '||COUNT(*) FROM (SELECT win, dp||scr k FROM x GROUP BY 1,2 HAVING COUNT_IF(grp='UB_only')>0 AND COUNT_IF(grp='D3D_only')>0) GROUP BY win
 UNION ALL SELECT 'I', win, 'I '||win||' shared ja4 between UB and D3D groups: '||COUNT(*) FROM (SELECT win, ja4 k FROM x GROUP BY 1,2 HAVING COUNT_IF(grp='UB_only')>0 AND COUNT_IF(grp='D3D_only')>0) GROUP BY win)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY s, o DESC) AS result FROM rs
