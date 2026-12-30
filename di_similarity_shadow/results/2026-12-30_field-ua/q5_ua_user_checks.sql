-- UA checks requested by the user (30 Dec): T typos in browser-written slots (against a maintained list of correct words, with known deliberate variants),
-- W delimiter / whitespace glitches, V version syntax and frozen-token violations, K version skew inside one UA, O internal OS contradictions,
-- A known automation library signatures. Graded with the all-keys proxy (D-25), same windows / sample / baselines as q2-q3:
-- sessions created 12 Nov and 3 Dec 2026, 1/32 sample, sessions with a DI signature, QA key excluded.
-- Run note: the example-UA column was dropped because the response was too large for the tool; examples come from q6.
-- (The run sent short rule labels T1, W2 ... in the array; the long labels here only document what each id means.)
-- Known apps that write their own non-standard UA (Roblox app, Adobe Creative Cloud) are excluded from the W / V / O rules and reported in q3.
WITH s AS (
  SELECT p.session AS sid, IFF(p.session_ts < '2026-12-01','1 Nov 12','2 Dec 3') AS win, p.public_key AS pk,
    p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, COUNT_IF(high)/COUNT(*) AS hr, COUNT_IF(chal)/COUNT(*) AS cr,
         COUNT_IF(chal AND ver)/NULLIF(COUNT_IF(chal),0) AS pr FROM s GROUP BY 1,2),
-- maintained list of correct browser-written words; known deliberate variants (Chr0me = LG TV, Andr0id = Sony TV) are in the typo CTE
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
    -- T: typos in browser-written slots
    IFF(typo_kind = 'typo', 'T1 typo / wrong case in a browser-written word (not on the correct-word list)', NULL),
    IFF(typo_kind = 'deliberate', 'T0 known deliberate variant (Chr0me LG TV, Andr0id Sony TV)', NULL),
    IFF(ua = LOWER(ua) AND ua LIKE 'mozilla/%', 'T2 whole UA lower-cased', NULL),
    -- W: delimiter / whitespace glitches
    IFF(NOT known_app AND REGEXP_COUNT(ua,'[(]') <> REGEXP_COUNT(ua,'[)]'), 'W1 unbalanced brackets', NULL),
    IFF(NOT known_app AND (pb LIKE '%  %' OR pb LIKE '% ;%' OR pb LIKE '%;;%' OR pb LIKE '%; ;%' OR pb LIKE ' %' OR pb LIKE '% ' OR REGEXP_LIKE(pb,'.*;[^ ].*')), 'W2 glitch inside the platform brackets (double space, missing space after ";", empty item)', NULL),
    IFF(NOT known_app AND ua LIKE '%KHTML%' AND NOT REGEXP_LIKE(ua,'.*[(]KHTML, like Gecko[);].*'), 'W3 "(KHTML, like Gecko)" malformed', NULL),
    IFF(NOT known_app AND REGEXP_LIKE(ua,'.*(Gecko[)][^ ]|Gecko[)]  |[0-9]  (Chrome|Safari|Mobile|Version)/|[^ ]Safari/).*'), 'W4 missing / double space between core tokens', NULL),
    IFF(REGEXP_LIKE(ua,'.*[[:cntrl:]].*','s') OR ua <> TRIM(ua), 'W5 control character, tab or leading / trailing whitespace', NULL),
    -- V: version syntax / frozen tokens
    IFF(STARTSWITH(ua,'Mozilla/') AND NOT STARTSWITH(ua,'Mozilla/5.0 '), 'V1 Mozilla token not exactly "Mozilla/5.0"', NULL),
    IFF(cver IS NOT NULL AND NOT REGEXP_LIKE(cver,'[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+'), 'V2 Chrome version not 4 numbers', NULL),
    IFF(REGEXP_LIKE(cver,'[0-9]+[.][1-9][0-9]*[.][0-9]+[.][0-9]+'), 'V3 Chrome minor version not 0', NULL),
    IFF(TRY_TO_NUMBER(SPLIT_PART(cver,'.',4)) > 400, 'V4 Chrome patch number > 400', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Chrome|Safari|AppleWebKit|Firefox|Version|Mozilla)/0[0-9].*'), 'V5 leading zero in a version', NULL),
    IFF(NOT known_app AND cmaj >= 40 AND wk = '537.36' AND sfv IS NOT NULL AND sfv <> '537.36' AND ua NOT LIKE '%like Mac OS X%', 'V6 Chrome UA: AppleWebKit/537.36 but Safari/ not 537.36', NULL),
    IFF(NOT known_app AND imaj >= 13 AND wk = '605.1.15' AND ((mobtok IS NOT NULL AND mobtok <> '15E148') OR (sfv IS NOT NULL AND sfv <> '604.1')), 'V7 iOS frozen tokens broken (Mobile/15E148, Safari/604.1)', NULL),
    IFF(plain_chrome AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0'), 'V8 plain desktop Chrome >= 110 with unfrozen platform text', NULL),
    IFF(fmaj >= 4 AND ua NOT LIKE '%Android%' AND ua NOT LIKE '%Mobile%' AND ua NOT LIKE '%Tablet%' AND geckov IS NOT NULL AND geckov <> '20100101', 'V9 desktop Firefox with Gecko/ not 20100101', NULL),
    IFF(fmaj >= 87 AND ua LIKE '%Macintosh%' AND ua NOT LIKE '%Intel Mac OS X 10.15;%', 'V9m Mac Firefox >= 87 not frozen at 10.15', NULL),
    IFF(ua LIKE '%; wv)%' AND vmaj IS NOT NULL AND REGEXP_SUBSTR(ua,'Version/([0-9.]+)',1,1,'e',1) <> '4.0', 'V10 Android WebView with Version/ not 4.0', NULL),
    -- K: version skew inside one UA
    IFF(fmaj IS NOT NULL AND rv IS NOT NULL AND rv <> fmaj AND NOT (rv = 109 AND fmaj BETWEEN 110 AND 119), 'K1 Firefox rv: differs from Firefox/ version', NULL),
    IFF(fmaj IS NOT NULL AND geckov IS NOT NULL AND geckov <> '20100101' AND TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) <> fmaj AND NOT (TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) = 109 AND fmaj BETWEEN 110 AND 119), 'K2 Firefox Gecko/ version differs from Firefox/', NULL),
    IFF(edgmaj IS NOT NULL AND cmaj IS NOT NULL AND edgmaj <> cmaj, 'K3 Edge version differs from its Chrome version', NULL),
    IFF((cmaj >= 110 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2')) OR (fmaj >= 116 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2')), 'K4 browser too new for Windows 7 / 8 / XP', NULL),
    IFF(cmaj >= 120 AND amaj BETWEEN 1 AND 7, 'K5 Chrome >= 120 on Android <= 7', NULL),
    IFF(wk = '605.1.15' AND ua LIKE '%Safari/604.1%' AND vmaj IS NOT NULL AND imaj IS NOT NULL AND ((imaj <= 17 AND vmaj <> imaj) OR (imaj = 18 AND vmaj NOT IN (18,26,27))), 'K6 iOS Safari version differs from iOS version', NULL),
    -- O: internal OS contradictions
    IFF(NOT known_app AND ((CASE WHEN pb LIKE '%Windows%' THEN 1 ELSE 0 END) + (CASE WHEN pb LIKE '%Macintosh%' THEN 1 ELSE 0 END)
        + (CASE WHEN REGEXP_LIKE(pb,'.*(iPhone|iPad|iPod).*') THEN 1 ELSE 0 END) + (CASE WHEN pb LIKE '%Android%' THEN 1 ELSE 0 END)
        + (CASE WHEN pb LIKE '%X11%' AND pb NOT LIKE '%CrOS%' THEN 1 ELSE 0 END)) >= 2, 'O1 two OS families in the platform brackets', NULL),
    IFF(NOT known_app AND REGEXP_LIKE(pb,'^(Windows NT|Macintosh|X11).*') AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*'), 'O2 desktop platform with a mobile browser token', NULL),
    IFF(pb LIKE '%Win64%' AND (pb LIKE '%WOW64%' OR pb NOT LIKE '%x64%'), 'O3 Windows 64-bit markers contradict (Win64 + WOW64, or Win64 without x64)', NULL),
    IFF((pb LIKE 'iPhone%' AND ua LIKE '%CPU OS %') OR (pb LIKE 'iPad%' AND ua LIKE '%CPU iPhone OS%'), 'O4 iPhone / iPad wording swapped', NULL),
    -- A: automation library signatures
    IFF(REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium|WebDriver|Nightmare|Cypress|jsdom|HtmlUnit|Zombie|CasperJS|Splash|wkhtmltopdf|Chrome-Lighthouse|PTST/).*','is'), 'A1 browser-automation tool', NULL),
    IFF(REGEXP_LIKE(ua,'.*(python-requests|python-urllib|aiohttp|httpx|Scrapy|curl/|Wget|Go-http-client|okhttp|axios|node-fetch|undici|Java/|Apache-HttpClient|libwww-perl|PostmanRuntime|insomnia).*','is'), 'A2 HTTP library / script client', NULL)
  ) AS rules FROM e),
x AS (SELECT fl.win, fl.pk, fl.high, fl.chal, fl.ver, fl.ua, r.value::STRING AS rule FROM fl, LATERAL FLATTEN(input => fl.rules) r),
rk AS (
  SELECT x.win, x.rule, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, COUNT_IF(x.chal) AS ch, COUNT_IF(x.chal AND x.ver) AS cp,
    MAX(kb.hr) AS hr, MAX(kb.cr) AS cr, MAX(kb.pr) AS pr
  FROM x JOIN kb ON kb.win = x.win AND kb.pk = x.pk
  GROUP BY 1,2,3),
agg AS (
  SELECT rule, win, SUM(n) AS hits, COUNT(*) AS keys_any, COUNT_IF(n >= 30) AS keys_30,
    COUNT_IF(n >= 30 AND hi >= 1.5 * n * hr AND hi > 0) AS keys_up,
    ROUND(100*SUM(hi)/SUM(n),1) AS high_pct, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS high_lift,
    ROUND(SUM(ch)/NULLIF(SUM(n*cr),0),2) AS chal_lift,
    ROUND(SUM(cp)/NULLIF(SUM(ch*COALESCE(pr,0)),0),2) AS pass_ratio,
    ROUND(100*MAX(n)/SUM(n),0) AS top_key_pct
  FROM rk GROUP BY 1,2)
SELECT LISTAGG(SPLIT_PART(rule,' ',1)||' | '||SUBSTR(win,1,6)||' | n '||hits||' | k '||keys_any||' | up '||keys_up||'/'||keys_30||' | H '||high_pct||'% x'||COALESCE(high_lift::STRING,'-')
  ||' | chal x'||COALESCE(chal_lift::STRING,'-')||' | pass x'||COALESCE(pass_ratio::STRING,'-')||' | top '||top_key_pct||'%', ' ## ')
  WITHIN GROUP (ORDER BY rule, win) AS result
FROM agg
