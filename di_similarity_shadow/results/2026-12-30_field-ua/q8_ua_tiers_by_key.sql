-- Round 5 (30 Dec): T1 fixed. A word is checked only if it starts the UA or follows a space / '(' (or '; ' for OS words)
--   and is followed by '/<digit>'; lower-case version / android / mobile count only when the whole UA is lower case.
--   The pre-fix result is kept as raw/<name>_result_prefix.txt.
-- q8: where each key stands on the round-2 UA tiers (user, 30 Dec: "run some of this on keys"). 3 Dec 2026 only, 1/32 sample, QA key excluded.
-- Tiers (D-26 round 2, with the q7 fixes): BAD = T1 T2 A1 A2 V2 V3 V5 V9 V9m K1 K2 K5 K6 O2w O3; STRONG = V8 (not already Bad); MEDIUM = V1 V4 V6 K3 K4 W2 W3 (not already Bad / Strong).
-- Per key: sampled sessions, % mobile, key's own % High; Bad hits split desktop / mobile, % of them already High, how many are NOT High today, how many verified;
-- Strong and Medium hits with their % High. Top 25 keys by Bad + Strong hits, plus an ALL row.
WITH s AS (
  SELECT p.session AS sid, IFF(p.session_ts < '2026-12-01','1 Nov 12','2 Dec 3') AS win, p.public_key AS pk,
    p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua,
    CASE WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Android|iPhone|iPad|iPod|Mobile).*') THEN 'mob' WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Windows NT|Macintosh|X11|CrOS).*') THEN 'desk' ELSE 'oth' END AS plat
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, plat, COUNT_IF(high)/COUNT(*) AS hr, COUNT_IF(chal)/COUNT(*) AS cr,
         COUNT_IF(chal AND ver)/NULLIF(COUNT_IF(chal),0) AS pr FROM s GROUP BY 1,2,3),
canon_p AS (SELECT column1 AS w FROM VALUES ('Mozilla'),('AppleWebKit'),('Chrome'),('Chromium'),('Safari'),('Firefox'),('Version'),('Gecko'),('Mobile'),('CriOS'),('FxiOS'),('EdgiOS'),('SamsungBrowser'),('HeadlessChrome')),
canon_o AS (SELECT column1 AS w FROM VALUES ('Android'),('Windows'),('iPhone')),
tp AS (SELECT s.sid, s.ua, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '(^|[ (])([A-Za-z][A-Za-z0-9]{3,})/[0-9]', 1, 1, 'e', 2)) f),
tos AS (SELECT s.sid, s.ua, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '(^|[ (]|; )([A-Za-z][A-Za-z0-9]{3,}) (NT |OS )?[0-9]', 1, 1, 'e', 2)) f),
typo AS (
  SELECT t.sid, MAX(IFF(t.tok IN ('Chr0me','Andr0id'), 'deliberate', 'typo')) AS kind FROM (
    SELECT tp.sid, tp.tok FROM tp JOIN canon_p c ON tp.tok <> c.w AND (LOWER(tp.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tp.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tp.tok)-LENGTH(c.w)) <= 2 AND EDITDISTANCE(tp.tok, c.w) BETWEEN 1 AND IFF(LENGTH(c.w) >= 7, 2, 1)))
      WHERE tp.tok NOT IN (SELECT w FROM canon_p) AND NOT (tp.tok IN ('version','android','mobile') AND tp.ua <> LOWER(tp.ua))
    UNION ALL
    SELECT tos.sid, tos.tok FROM tos JOIN canon_o c ON tos.tok <> c.w AND (LOWER(tos.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tos.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tos.tok)-LENGTH(c.w)) <= 1 AND EDITDISTANCE(tos.tok, c.w) = 1))
      WHERE tos.tok NOT IN (SELECT w FROM canon_o) AND NOT (tos.tok IN ('version','android','mobile') AND tos.ua <> LOWER(tos.ua))) t GROUP BY t.sid),
e AS (
  SELECT s.*, ty.kind AS typo_kind,
    s.ua ILIKE '%roblox%' OR s.ua LIKE '%CreativeCloud%' AS known_app,
    REGEXP_SUBSTR(s.ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    REGEXP_SUBSTR(s.ua,'Chrome/([^ ]*)',1,1,'e',1) AS cver,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Firefox/([0-9]+)',1,1,'e',1)) AS fmaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'rv:([0-9]+)',1,1,'e',1)) AS rv,
    REGEXP_SUBSTR(s.ua,'Gecko/([0-9.]+)',1,1,'e',1) AS geckov,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Edg[A]?/([0-9]+)',1,1,'e',1)) AS edgmaj,
    REGEXP_SUBSTR(s.ua,'Windows NT ([0-9.]+)',1,1,'e',1) AS nt,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Android ([0-9]+)',1,1,'e',1)) AS amaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'OS ([0-9]+)[0-9_]* like Mac OS X',1,1,'e',1)) AS imaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(s.ua,'Version/([0-9]+)',1,1,'e',1)) AS vmaj,
    REGEXP_SUBSTR(s.ua,'AppleWebKit/([0-9.]+)',1,1,'e',1) AS wk,
    REGEXP_SUBSTR(s.ua,'Safari/([0-9.]+)',1,1,'e',1) AS sfv,
    REGEXP_SUBSTR(s.ua,' Mobile/([A-Za-z0-9]+)',1,1,'e',1) AS mobtok,
    REGEXP_LIKE(s.ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS plain_chrome
  FROM s LEFT JOIN typo ty ON ty.sid = s.sid),
fl AS (
  SELECT e.*, ARRAY_CONSTRUCT_COMPACT(
    IFF(typo_kind = 'typo', 'T1', NULL),
    IFF(typo_kind = 'deliberate', 'T0', NULL),
    IFF(ua = LOWER(ua) AND ua LIKE 'mozilla/%', 'T2', NULL),
    IFF(NOT known_app AND REGEXP_COUNT(ua,'[(]') <> REGEXP_COUNT(ua,'[)]'), 'W1', NULL),
    IFF(NOT known_app AND (pb LIKE '%  %' OR pb LIKE '% ;%' OR pb LIKE '%;;%' OR pb LIKE '%; ;%' OR pb LIKE ' %' OR pb LIKE '% ' OR REGEXP_LIKE(pb,'.*;[^ ].*')), 'W2', NULL),
    IFF(NOT known_app AND ua LIKE '%KHTML%' AND NOT REGEXP_LIKE(ua,'.*[(]KHTML, like Gecko[);].*'), 'W3', NULL),
    IFF(NOT known_app AND REGEXP_LIKE(ua,'.*(Gecko[)][^ ]|Gecko[)]  |[0-9]  (Chrome|Safari|Mobile|Version)/|[^ ]Safari/).*'), 'W4', NULL),
    IFF(REGEXP_LIKE(ua,'.*[[:cntrl:]].*','s') OR ua <> TRIM(ua), 'W5', NULL),
    IFF(STARTSWITH(ua,'Mozilla/') AND NOT STARTSWITH(ua,'Mozilla/5.0 '), 'V1', NULL),
    IFF(cver IS NOT NULL AND NOT REGEXP_LIKE(cver,'[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+'), 'V2', NULL),
    IFF(REGEXP_LIKE(cver,'[0-9]+[.][1-9][0-9]*[.][0-9]+[.][0-9]+'), 'V3', NULL),
    IFF(TRY_TO_NUMBER(SPLIT_PART(cver,'.',4)) > 400, 'V4', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Chrome|Safari|AppleWebKit|Firefox|Version|Mozilla)/0[0-9].*'), 'V5', NULL),
    IFF(NOT known_app AND cmaj >= 40 AND wk = '537.36' AND sfv IS NOT NULL AND sfv <> '537.36' AND ua NOT LIKE '%like Mac OS X%', 'V6', NULL),
    IFF(NOT known_app AND imaj >= 13 AND wk = '605.1.15' AND ((mobtok IS NOT NULL AND mobtok <> '15E148') OR (sfv IS NOT NULL AND sfv <> '604.1')), 'V7', NULL),
    IFF(plain_chrome AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0'), 'V8', NULL),
    IFF(fmaj >= 4 AND ua NOT LIKE '%Android%' AND ua NOT LIKE '%Mobile%' AND ua NOT LIKE '%Tablet%' AND geckov IS NOT NULL AND geckov <> '20100101', 'V9', NULL),
    IFF(fmaj >= 87 AND REGEXP_LIKE(ua,'.*Mac OS X (1[1-9]|[2-9][0-9])[._].*'), 'V9m', NULL),
    IFF(ua LIKE '%; wv)%' AND vmaj IS NOT NULL AND REGEXP_SUBSTR(ua,'Version/([0-9.]+)',1,1,'e',1) <> '4.0', 'V10', NULL),
    IFF(fmaj IS NOT NULL AND rv IS NOT NULL AND rv <> fmaj AND NOT (rv = 109 AND fmaj BETWEEN 110 AND 119), 'K1', NULL),
    IFF(fmaj IS NOT NULL AND geckov IS NOT NULL AND geckov <> '20100101' AND TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) <> fmaj AND NOT (TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) = 109 AND fmaj BETWEEN 110 AND 119), 'K2', NULL),
    IFF(edgmaj IS NOT NULL AND cmaj IS NOT NULL AND edgmaj <> cmaj, 'K3', NULL),
    IFF((cmaj >= 110 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2')) OR (fmaj >= 116 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2')), 'K4', NULL),
    IFF(cmaj >= 120 AND amaj BETWEEN 1 AND 7, 'K5', NULL),
    IFF(wk = '605.1.15' AND ua LIKE '%Safari/604.1%' AND vmaj IS NOT NULL AND imaj IS NOT NULL AND ((imaj <= 17 AND vmaj <> imaj) OR (imaj = 18 AND vmaj NOT IN (18,26,27))), 'K6', NULL),
    IFF(NOT known_app AND ((CASE WHEN pb LIKE '%Windows%' THEN 1 ELSE 0 END) + (CASE WHEN pb LIKE '%Macintosh%' THEN 1 ELSE 0 END)
        + (CASE WHEN REGEXP_LIKE(pb,'.*(iPhone|iPad|iPod).*') THEN 1 ELSE 0 END) + (CASE WHEN pb LIKE '%Android%' THEN 1 ELSE 0 END)
        + (CASE WHEN REGEXP_LIKE(pb,'(.*; )?X11;.*') AND pb NOT LIKE '%CrOS%' THEN 1 ELSE 0 END)) >= 2, 'O1', NULL),
    IFF(NOT known_app AND REGEXP_LIKE(pb,'^(Windows NT|X11).*') AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*'), 'O2w', NULL),
    IFF(NOT known_app AND pb LIKE 'Macintosh%' AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*'), 'O2m', NULL),
    IFF(pb LIKE '%Win64%' AND (pb LIKE '%WOW64%' OR pb NOT LIKE '%x64%'), 'O3', NULL),
    IFF((pb LIKE 'iPhone%' AND ua LIKE '%CPU OS %') OR (pb LIKE 'iPad%' AND ua LIKE '%CPU iPhone OS%'), 'O4', NULL),
    IFF(REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium|WebDriver|Nightmare|Cypress|jsdom|HtmlUnit|Zombie|CasperJS|Splash|wkhtmltopdf|Chrome-Lighthouse|PTST/).*','is'), 'A1', NULL),
    IFF(REGEXP_LIKE(ua,'^(python-requests|python-urllib|Python|aiohttp|httpx|Scrapy|curl/|Wget|Go-http-client|okhttp|axios|node-fetch|undici|Java/|Apache-HttpClient|libwww-perl|PostmanRuntime|insomnia|unirest).*','i'), 'A2', NULL)
  ) AS rules FROM e),
t AS (SELECT win, pk, plat, high, ver,
    ARRAYS_OVERLAP(rules, ARRAY_CONSTRUCT('T1','T2','A1','A2','V2','V3','V5','V9','V9m','K1','K2','K5','K6','O2w','O3')) AS bad,
    ARRAY_CONTAINS('V8'::VARIANT, rules) AS strong,
    ARRAYS_OVERLAP(rules, ARRAY_CONSTRUCT('V1','V4','V6','K3','K4','W2','W3')) AS med
  FROM fl WHERE win LIKE '2%'),
k AS (SELECT pk, COUNT(*) AS n, ROUND(100*COUNT_IF(plat='mob')/COUNT(*)) AS mobp, ROUND(100*COUNT_IF(high)/COUNT(*)) AS hk,
    COUNT_IF(bad) AS b, COUNT_IF(bad AND plat='desk') AS bd, COUNT_IF(bad AND plat='mob') AS bm,
    ROUND(100*COUNT_IF(bad AND high)/NULLIF(COUNT_IF(bad),0)) AS bh, COUNT_IF(bad AND NOT high) AS bnh, COUNT_IF(bad AND ver) AS bv,
    COUNT_IF(strong AND NOT bad) AS st, ROUND(100*COUNT_IF(strong AND NOT bad AND high)/NULLIF(COUNT_IF(strong AND NOT bad),0)) AS sh,
    COUNT_IF(med AND NOT bad AND NOT strong) AS md, ROUND(100*COUNT_IF(med AND NOT bad AND NOT strong AND high)/NULLIF(COUNT_IF(med AND NOT bad AND NOT strong),0)) AS mh
  FROM t GROUP BY 1),
tot AS (SELECT 'ALL' AS pk, COUNT(*) AS n, ROUND(100*COUNT_IF(plat='mob')/COUNT(*)) AS mobp, ROUND(100*COUNT_IF(high)/COUNT(*)) AS hk,
    COUNT_IF(bad) AS b, COUNT_IF(bad AND plat='desk') AS bd, COUNT_IF(bad AND plat='mob') AS bm,
    ROUND(100*COUNT_IF(bad AND high)/NULLIF(COUNT_IF(bad),0)) AS bh, COUNT_IF(bad AND NOT high) AS bnh, COUNT_IF(bad AND ver) AS bv,
    COUNT_IF(strong AND NOT bad) AS st, ROUND(100*COUNT_IF(strong AND NOT bad AND high)/NULLIF(COUNT_IF(strong AND NOT bad),0)) AS sh,
    COUNT_IF(med AND NOT bad AND NOT strong) AS md, ROUND(100*COUNT_IF(med AND NOT bad AND NOT strong AND high)/NULLIF(COUNT_IF(med AND NOT bad AND NOT strong),0)) AS mh FROM t),
r AS (SELECT * FROM (SELECT * FROM k ORDER BY b + st DESC LIMIT 25) UNION ALL SELECT * FROM tot)
SELECT LISTAGG(pk||'|n '||n||'|mob '||mobp||'%|H '||hk||'%|BAD '||b||' (d'||bd||' m'||bm||') H'||COALESCE(bh::STRING,'-')||'% notH '||bnh||' ver '||bv
  ||'|STR '||st||' H'||COALESCE(sh::STRING,'-')||'%|MED '||md||' H'||COALESCE(mh::STRING,'-')||'%', ' ## ') WITHIN GROUP (ORDER BY b + st DESC) AS result FROM r
