-- q10: Payoneer Login Prod K2 (EE844FC3) - trace of the mobile UA-Bad cluster
-- All sessions created 3 Dec 2026 (unsampled). Sections: A key totals, B rules firing, C UA shapes, D exact UAs, E/F JA4, G OS/browser.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q10_payoneer_mobile_bad_trace_result.txt

WITH s AS (
  SELECT p.session AS sid, '2 Dec 3' AS win, p.public_key AS pk,
    p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua, SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, p.os_at_session_created AS os, p.browser_name_at_session_created AS br,
    CASE WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Android|iPhone|iPad|iPod|Mobile).*') THEN 'mob' WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Windows NT|Macintosh|X11|CrOS).*') THEN 'desk' ELSE 'oth' END AS plat
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.di_highest_signature_at_session_created IS NOT NULL AND p.public_key = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE'
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
canon_p AS (SELECT column1 AS w FROM VALUES ('Mozilla'),('AppleWebKit'),('Chrome'),('Chromium'),('Safari'),('Firefox'),('Version'),('Gecko'),('Mobile'),('CriOS'),('FxiOS'),('EdgiOS'),('SamsungBrowser'),('HeadlessChrome')),
canon_o AS (SELECT column1 AS w FROM VALUES ('Android'),('Windows'),('iPhone')),
tp AS (SELECT s.sid, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '([A-Za-z][A-Za-z0-9]{3,})/', 1, 1, 'e', 1)) f),
tos AS (SELECT s.sid, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '([A-Za-z][A-Za-z0-9]{3,}) (NT |OS )?[0-9]', 1, 1, 'e', 1)) f),
typo AS (
  SELECT t.sid, MAX(IFF(t.tok IN ('Chr0me','Andr0id'), 'deliberate', 'typo')) AS kind FROM (
    SELECT tp.sid, tp.tok FROM tp JOIN canon_p c ON tp.tok <> c.w AND (LOWER(tp.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tp.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tp.tok)-LENGTH(c.w)) <= 2 AND EDITDISTANCE(tp.tok, c.w) BETWEEN 1 AND IFF(LENGTH(c.w) >= 7, 2, 1)))
      WHERE tp.tok NOT IN (SELECT w FROM canon_p)
    UNION ALL
    SELECT tos.sid, tos.tok FROM tos JOIN canon_o c ON tos.tok <> c.w AND (LOWER(tos.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tos.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tos.tok)-LENGTH(c.w)) <= 1 AND EDITDISTANCE(tos.tok, c.w) = 1))
      WHERE tos.tok NOT IN (SELECT w FROM canon_o)) t GROUP BY t.sid),
e AS (
  SELECT s.*, ty.kind AS typo_kind,
    s.ua ILIKE '%roblox%' OR s.ua LIKE '%CreativeCloud%' AS known_app,
    REGEXP_SUBSTR(s.ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    REGEXP_SUBSTR(s.ua,'Chrome/([^ ]*)',1,1,'e',1) AS cver,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Firefox/([0-9]+)',1,1,'e',1)) AS fmaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'rv:([0-9]+)',1,1,'e',1)) AS rv,
    REGEXP_SUBSTR(s.ua,'Gecko/([0-9.]+)',1,1,'e',1) AS geckov,
    REGEXP_SUBSTR(s.ua,'Windows NT ([0-9.]+)',1,1,'e',1) AS nt,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Android ([0-9]+)',1,1,'e',1)) AS amaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'OS ([0-9]+)[0-9_]* like Mac OS X',1,1,'e',1)) AS imaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Version/([0-9]+)',1,1,'e',1)) AS vmaj,
    REGEXP_SUBSTR(s.ua,'AppleWebKit/([0-9.]+)',1,1,'e',1) AS wk,
    REGEXP_SUBSTR(s.ua,'Safari/([0-9.]+)',1,1,'e',1) AS sfv,
    REGEXP_LIKE(s.ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS plain_chrome
  FROM s LEFT JOIN typo ty ON ty.sid = s.sid),
fl AS (
  SELECT e.*, ARRAY_CONSTRUCT_COMPACT(
    IFF(typo_kind = 'typo', 'T1', NULL),
    IFF(ua = LOWER(ua) AND ua LIKE 'mozilla/%', 'T2', NULL),
    IFF(cver IS NOT NULL AND NOT REGEXP_LIKE(cver,'[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+'), 'V2', NULL),
    IFF(REGEXP_LIKE(cver,'[0-9]+[.][1-9][0-9]*[.][0-9]+[.][0-9]+'), 'V3', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Chrome|Safari|AppleWebKit|Firefox|Version|Mozilla)/0[0-9].*'), 'V5', NULL),
    IFF(plain_chrome AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0'), 'V8', NULL),
    IFF(fmaj >= 4 AND ua NOT LIKE '%Android%' AND ua NOT LIKE '%Mobile%' AND ua NOT LIKE '%Tablet%' AND geckov IS NOT NULL AND geckov <> '20100101', 'V9', NULL),
    IFF(fmaj >= 87 AND REGEXP_LIKE(ua,'.*Mac OS X (1[1-9]|[2-9][0-9])[._].*'), 'V9m', NULL),
    IFF(fmaj IS NOT NULL AND rv IS NOT NULL AND rv <> fmaj AND NOT (rv = 109 AND fmaj BETWEEN 110 AND 119), 'K1', NULL),
    IFF(fmaj IS NOT NULL AND geckov IS NOT NULL AND geckov <> '20100101' AND TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) <> fmaj AND NOT (TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) = 109 AND fmaj BETWEEN 110 AND 119), 'K2', NULL),
    IFF(cmaj >= 120 AND amaj BETWEEN 1 AND 7, 'K5', NULL),
    IFF(wk = '605.1.15' AND ua LIKE '%Safari/604.1%' AND vmaj IS NOT NULL AND imaj IS NOT NULL AND ((imaj <= 17 AND vmaj <> imaj) OR (imaj = 18 AND vmaj NOT IN (18,26,27))), 'K6', NULL),
    IFF(NOT known_app AND REGEXP_LIKE(pb,'^(Windows NT|X11).*') AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*'), 'O2w', NULL),
    IFF(pb LIKE '%Win64%' AND (pb LIKE '%WOW64%' OR pb NOT LIKE '%x64%'), 'O3', NULL),
    IFF(REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium|WebDriver|Nightmare|Cypress|jsdom|HtmlUnit|Zombie|CasperJS|Splash|wkhtmltopdf|Chrome-Lighthouse|PTST/).*','is'), 'A1', NULL),
    IFF(REGEXP_LIKE(ua,'^(python-requests|python-urllib|Python|aiohttp|httpx|Scrapy|curl/|Wget|Go-http-client|okhttp|axios|node-fetch|undici|Java/|Apache-HttpClient|libwww-perl|PostmanRuntime|insomnia|unirest).*','i'), 'A2', NULL)
  ) AS rules FROM e),
b AS (SELECT fl.*, ARRAYS_OVERLAP(rules, ARRAY_CONSTRUCT('T1','T2','A1','A2','V2','V3','V5','V9','V9m','K1','K2','K5','K6','O2w','O3')) AS bad,
    REGEXP_REPLACE(REGEXP_REPLACE(ua,'[0-9]+','#'),'Build/[^;)]*','Build/*') AS shape FROM fl),
bm AS (SELECT * FROM b WHERE bad AND plat = 'mob'),
l1 AS (SELECT 'A key' AS sec, 1 AS o, 'all '||COUNT(*)||' | mob '||COUNT_IF(plat='mob')||' | High '||COUNT_IF(high)||' | chal '||COUNT_IF(chal)||' | ver '||COUNT_IF(ver)
    ||' | bad-mob '||COUNT_IF(bad AND plat='mob')||' | bad-mob chal '||COUNT_IF(bad AND plat='mob' AND chal)||' ver '||COUNT_IF(bad AND plat='mob' AND ver) AS t FROM b),
l2 AS (SELECT 'B rule' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, r.value::STRING||' '||COUNT(*) AS t FROM bm, LATERAL FLATTEN(input => bm.rules) r GROUP BY r.value::STRING),
l3 AS (SELECT 'C shape' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, COUNT(*)||' / ua '||COUNT(DISTINCT ua)||' / '||REPLACE(LEFT(shape,170),'|','/') AS t FROM bm GROUP BY shape QUALIFY o <= 6),
l4 AS (SELECT 'D ua' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, COUNT(*)||' / '||REPLACE(LEFT(ua,170),'|','/') AS t FROM bm GROUP BY ua QUALIFY o <= 6),
l5 AS (SELECT 'E ja4 bad-mob' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, COUNT(*)||' '||COALESCE(ja4,'-') AS t FROM bm GROUP BY ja4 QUALIFY o <= 4),
l6 AS (SELECT 'F ja4 key-all' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, COUNT(*)||' '||COALESCE(ja4,'-') AS t FROM b GROUP BY ja4 QUALIFY o <= 4),
l7 AS (SELECT 'G os/browser bad-mob' AS sec, ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS o, COUNT(*)||' '||COALESCE(os,'-')||' / '||COALESCE(br,'-') AS t FROM bm GROUP BY os, br QUALIFY o <= 5)
SELECT LISTAGG(sec||': '||t, ' ## ') WITHIN GROUP (ORDER BY sec, o) AS result FROM (SELECT * FROM l1 UNION ALL SELECT * FROM l2 UNION ALL SELECT * FROM l3 UNION ALL SELECT * FROM l4 UNION ALL SELECT * FROM l5 UNION ALL SELECT * FROM l6 UNION ALL SELECT * FROM l7)