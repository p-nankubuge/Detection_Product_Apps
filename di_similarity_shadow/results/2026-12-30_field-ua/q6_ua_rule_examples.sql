-- Example UAs for the q5 rules whose grade depends on who writes them (real app vs fake). Same windows / sample as q5.
-- Top 3 UA strings (first 110 characters) per rule across both dates, with sampled counts and % High. Typo examples are in q4.
WITH s AS (
  SELECT p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
e AS (SELECT s.*, NOT (ua ILIKE '%roblox%' OR ua LIKE '%CreativeCloud%') AS na, REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj, REGEXP_SUBSTR(ua,'Chrome/([^ ]*)',1,1,'e',1) AS cver,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Firefox/([0-9]+)',1,1,'e',1)) AS fmaj, REGEXP_SUBSTR(ua,'Gecko/([0-9.]+)',1,1,'e',1) AS gv,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Edg[A]?/([0-9]+)',1,1,'e',1)) AS em, REGEXP_SUBSTR(ua,'Windows NT ([0-9.]+)',1,1,'e',1) AS nt,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS am, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'OS ([0-9]+)[0-9_]* like Mac OS X',1,1,'e',1)) AS im,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Version/([0-9]+)',1,1,'e',1)) AS vm, REGEXP_SUBSTR(ua,'AppleWebKit/([0-9.]+)',1,1,'e',1) AS wk,
    REGEXP_SUBSTR(ua,'Safari/([0-9.]+)',1,1,'e',1) AS sf, REGEXP_SUBSTR(ua,' Mobile/([A-Za-z0-9]+)',1,1,'e',1) AS mt,
    REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS pc FROM s),
fl AS (SELECT high, ua, ARRAY_CONSTRUCT_COMPACT(
    IFF(na AND (pb LIKE '%  %' OR pb LIKE '% ;%' OR pb LIKE '%;;%' OR pb LIKE '%; ;%' OR pb LIKE ' %' OR pb LIKE '% ' OR REGEXP_LIKE(pb,'.*;[^ ].*')),'W2',NULL),
    IFF(na AND ua LIKE '%KHTML%' AND NOT REGEXP_LIKE(ua,'.*[(]KHTML, like Gecko[);].*'),'W3',NULL),
    IFF(na AND REGEXP_LIKE(ua,'.*(Gecko[)][^ ]|Gecko[)]  |[0-9]  (Chrome|Safari|Mobile|Version)/|[^ ]Safari/).*'),'W4',NULL),
    IFF(REGEXP_LIKE(ua,'.*[[:cntrl:]].*','s') OR ua <> TRIM(ua),'W5',NULL),
    IFF(STARTSWITH(ua,'Mozilla/') AND NOT STARTSWITH(ua,'Mozilla/5.0 '),'V1',NULL),
    IFF(cver IS NOT NULL AND NOT REGEXP_LIKE(cver,'[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+'),'V2',NULL),
    IFF(REGEXP_LIKE(cver,'[0-9]+[.][1-9][0-9]*[.][0-9]+[.][0-9]+'),'V3',NULL),
    IFF(TRY_TO_NUMBER(SPLIT_PART(cver,'.',4)) > 400,'V4',NULL),
    IFF(na AND cmaj >= 40 AND wk = '537.36' AND sf <> '537.36' AND ua NOT LIKE '%like Mac OS X%','V6',NULL),
    IFF(na AND im >= 13 AND wk = '605.1.15' AND ((mt IS NOT NULL AND mt <> '15E148') OR (sf IS NOT NULL AND sf <> '604.1')),'V7',NULL),
    IFF(pc AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0'),'V8',NULL),
    IFF(fmaj >= 87 AND ua LIKE '%Macintosh%' AND ua NOT LIKE '%Intel Mac OS X 10.15;%','V9m',NULL),
    IFF(fmaj IS NOT NULL AND gv <> '20100101' AND TRY_TO_NUMBER(SPLIT_PART(gv,'.',1)) <> fmaj AND NOT (TRY_TO_NUMBER(SPLIT_PART(gv,'.',1)) = 109 AND fmaj BETWEEN 110 AND 119),'K2',NULL),
    IFF(em <> cmaj,'K3',NULL),
    IFF((cmaj >= 110 OR fmaj >= 116) AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2'),'K4',NULL),
    IFF(cmaj >= 120 AND am BETWEEN 1 AND 7,'K5',NULL),
    IFF(wk = '605.1.15' AND ua LIKE '%Safari/604.1%' AND ((im <= 17 AND vm <> im) OR (im = 18 AND vm NOT IN (18,26,27))),'K6',NULL),
    IFF(na AND ((CASE WHEN pb LIKE '%Windows%' THEN 1 ELSE 0 END)+(CASE WHEN pb LIKE '%Macintosh%' THEN 1 ELSE 0 END)+(CASE WHEN REGEXP_LIKE(pb,'.*(iPhone|iPad|iPod).*') THEN 1 ELSE 0 END)
      +(CASE WHEN pb LIKE '%Android%' THEN 1 ELSE 0 END)+(CASE WHEN pb LIKE '%X11%' AND pb NOT LIKE '%CrOS%' THEN 1 ELSE 0 END)) >= 2,'O1',NULL),
    IFF(na AND REGEXP_LIKE(pb,'^(Windows NT|Macintosh|X11).*') AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*'),'O2',NULL),
    IFF((pb LIKE 'iPhone%' AND ua LIKE '%CPU OS %') OR (pb LIKE 'iPad%' AND ua LIKE '%CPU iPhone OS%'),'O4',NULL),
    IFF(REGEXP_LIKE(ua,'.*(python-requests|python-urllib|aiohttp|httpx|Scrapy|curl/|Wget|Go-http-client|okhttp|axios|node-fetch|undici|Java/|Apache-HttpClient|libwww-perl|PostmanRuntime|insomnia).*','is'),'A2',NULL)
  ) AS r FROM e),
u AS (SELECT f.value::STRING AS rule, REPLACE(REPLACE(LEFT(fl.ua,110),'#',''),'|','/') AS ua, COUNT(*) AS n, ROUND(100*COUNT_IF(high)/COUNT(*)) AS h
  FROM fl, LATERAL FLATTEN(input => fl.r) f GROUP BY 1,2 QUALIFY ROW_NUMBER() OVER (PARTITION BY rule ORDER BY n DESC) <= 3)
SELECT LISTAGG(rule||' '||n||' H'||h||'% '||ua, ' ## ') WITHIN GROUP (ORDER BY rule, n DESC) AS result FROM u
