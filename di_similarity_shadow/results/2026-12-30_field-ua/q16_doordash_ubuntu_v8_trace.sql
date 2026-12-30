-- q16: DoorDash ATM PoV Prod K4 (9FB8A1A8) - trace of the X11; Ubuntu Chrome (V8) cluster
-- All sessions, 12 Nov and 3 Dec (unsampled), desktop UAs. A totals, B exact UAs, C JA4, D OS/browser, E screen, F device_params, G sessions per UTC hour, H platform variants.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q16_doordash_ubuntu_v8_trace_result.txt

WITH b AS (
  SELECT p.session AS sid, IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, HOUR(p.session_ts) AS hr, p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua, p.os_at_session_created AS os, p.browser_name_at_session_created AS br, p.di_highest_signature_at_session_created AS sig
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.public_key = '9FB8A1A8-6ABD-4790-B6EA-E2058C1A594D' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
e AS (SELECT b.*, REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb, REGEXP_SUBSTR(ua,'Chrome/([0-9.]+)',1,1,'e',1) AS cver,
    SPLIT_PART(sig,'||',2) AS ja4, SPLIT_PART(sig,'||',3) AS scr, SPLIT_PART(sig,'||',4) AS dp FROM b
  WHERE REGEXP_LIKE(ua,'.*(Windows NT|Macintosh|X11|CrOS).*') AND NOT REGEXP_LIKE(ua,'.*(Android|iPhone|iPad|iPod|Mobile).*')),
f AS (SELECT e.*, pb LIKE 'X11; Ubuntu%' AND cver IS NOT NULL AS ub FROM e),
d AS (SELECT * FROM f WHERE win = 'Dec'),
rs AS (
  SELECT 'A' AS sec, win||IFF(ub,'1','0') AS o, 'A '||win||' '||IFF(ub,'ubuntu-chrome','other-desk')||' n'||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*),1)||'% chal'||ROUND(100*COUNT_IF(chal)/COUNT(*),1)||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*),1)||'% ja4s '||COUNT(DISTINCT ja4)||' dp+scr '||COUNT(DISTINCT dp||scr) AS t FROM f GROUP BY win, ub
  UNION ALL SELECT 'B', LPAD(COUNT(*)::STRING,7,'0'), 'B ua: '||COUNT(*)||' H'||COUNT_IF(high)||' ver'||COUNT_IF(ver)||' / '||ua FROM d WHERE ub GROUP BY ua QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 5
  UNION ALL SELECT 'C', LPAD(COUNT(*)::STRING,7,'0'), 'C ja4 '||IFF(ub,'ub','ok')||': '||COUNT(*)||' ('||ROUND(100*RATIO_TO_REPORT(COUNT(*)) OVER (PARTITION BY ub),1)||'%) '||ja4 FROM d GROUP BY ub, ja4 QUALIFY ROW_NUMBER() OVER (PARTITION BY ub ORDER BY COUNT(*) DESC) <= 4
  UNION ALL SELECT 'D', LPAD(COUNT(*)::STRING,7,'0'), 'D os/br ub: '||COUNT(*)||' '||os||' / '||br FROM d WHERE ub GROUP BY os, br QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 4
  UNION ALL SELECT 'E', LPAD(COUNT(*)::STRING,7,'0'), 'E scr ub: '||COUNT(*)||' '||scr FROM d WHERE ub GROUP BY scr QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 4
  UNION ALL SELECT 'F', LPAD(COUNT(*)::STRING,7,'0'), 'F dp ub: '||COUNT(*)||' '||LEFT(dp,70) FROM d WHERE ub GROUP BY dp QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 4
  UNION ALL SELECT 'G', 'x', 'G hours ub (Dec, UTC 0-23): '||LISTAGG(n::STRING, ',') WITHIN GROUP (ORDER BY hr) FROM (SELECT hr, COUNT(*) AS n FROM d WHERE ub GROUP BY hr)
  UNION ALL SELECT 'H', LPAD(COUNT(*)::STRING,7,'0'), 'H ub pb variants: '||COUNT(*)||' / '||pb||' / C'||MIN(cver)||'..'||MAX(cver) FROM d WHERE ub GROUP BY pb QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 3
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM rs
