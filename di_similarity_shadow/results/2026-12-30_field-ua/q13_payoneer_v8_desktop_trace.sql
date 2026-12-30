-- q13: Payoneer Login Prod K2 (EE844FC3) - trace of the desktop V8 (Strong) cluster
-- All sessions created 3 Dec 2026 (unsampled), desktop UAs only. A totals V8 vs rest, B platform text, C exact UAs, D JA4, E OS/browser, F screen/WebGL, G device_params, H normal platform texts.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q13_payoneer_v8_desktop_trace_result.txt

WITH s AS (
  SELECT p.session AS sid, p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua, p.os_at_session_created AS os, p.browser_name_at_session_created AS br,
    p.di_highest_signature_at_session_created AS sig
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.public_key = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00'
    AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT s.*, REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    REGEXP_LIKE(ua,'.*(Windows NT|Macintosh|X11|CrOS).*') AND NOT REGEXP_LIKE(ua,'.*(Android|iPhone|iPad|iPod|Mobile).*') AS desk,
    SPLIT_PART(sig,'||',1) AS sos, SPLIT_PART(sig,'||',2) AS ja4, SPLIT_PART(sig,'||',3) AS scr, SPLIT_PART(sig,'||',4) AS dp, SPLIT_PART(sig,'||',6) AS gl,
    REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS plain
  FROM s),
f AS (SELECT e.*, plain AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0') AS v8 FROM e WHERE desk),
st AS (SELECT CASE WHEN v8 THEN 'v8' ELSE 'ok' END AS g, COUNT(*) AS n, ROUND(100*COUNT_IF(high)/COUNT(*),1) AS h, ROUND(100*COUNT_IF(chal)/COUNT(*),1) AS c, ROUND(100*COUNT_IF(ver)/COUNT(*),1) AS v FROM f GROUP BY 1),
rs AS (
  SELECT 'A' AS sec, g AS o, 'A desk '||g||' n'||n||' H'||h||'% chal'||c||'% ver'||v||'%' AS t FROM st
  UNION ALL SELECT 'B', LPAD(COUNT(*)::STRING,7,'0'), 'B pb v8: '||COUNT(*)||' / '||pb||' / C'||MIN(cmaj)||'-'||MAX(cmaj)||' H'||COUNT_IF(high)||' ver'||COUNT_IF(ver) FROM f WHERE v8 GROUP BY pb
  UNION ALL SELECT 'C', LPAD(COUNT(*)::STRING,7,'0'), 'C ua v8: '||COUNT(*)||' / '||ua FROM f WHERE v8 GROUP BY ua QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 6
  UNION ALL SELECT 'D', LPAD(COUNT(*)::STRING,7,'0'), 'D ja4 '||IFF(v8,'v8','ok')||': '||COUNT(*)||' '||ja4 FROM f GROUP BY v8, ja4 QUALIFY ROW_NUMBER() OVER (PARTITION BY v8 ORDER BY COUNT(*) DESC) <= 3
  UNION ALL SELECT 'E', LPAD(COUNT(*)::STRING,7,'0'), 'E os/br v8: '||COUNT(*)||' '||os||' / '||br||' / sigos '||sos FROM f WHERE v8 GROUP BY os, br, sos QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 6
  UNION ALL SELECT 'F', LPAD(COUNT(*)::STRING,7,'0'), 'F scr/gl v8: '||COUNT(*)||' '||scr||' / '||LEFT(gl,70) FROM f WHERE v8 GROUP BY scr, gl QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 8
  UNION ALL SELECT 'G', LPAD(COUNT(*)::STRING,7,'0'), 'G dp v8: '||COUNT(*)||' '||LEFT(dp,90) FROM f WHERE v8 GROUP BY dp QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 5
  UNION ALL SELECT 'H', LPAD(COUNT(*)::STRING,7,'0'), 'H pb ok: '||COUNT(*)||' / '||pb FROM f WHERE NOT v8 GROUP BY pb QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 5
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM rs
