-- Refinement of q2: split out real apps that write odd UAs (Adobe Creative Cloud, Roblox app, legacy Edge app host, OEM browsers with extra tokens),
-- remove declared bots from U2, and add a ceiling-aware keys-up count (keys_up_c): a key also counts as "up" when its normal High rate is >= 60%
-- (so 1.5x is impossible) and the rule's sessions on it are >= 95% High. Same windows, sample and baselines as q2.
WITH s AS (
  SELECT IFF(p.session_ts < '2026-12-01','1 Nov 12','2 Dec 3') AS win, p.public_key AS pk, p.os_at_session_created AS os,
    p.latest_risk_band = 'High' AS high, COALESCE(p.was_challenged,0) = 1 AS chal, p.sessions_verified > 0 AS ver,
    p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, COUNT(*) AS n, COUNT_IF(high)/COUNT(*) AS hr, COUNT_IF(chal)/COUNT(*) AS cr,
         COUNT_IF(chal AND ver)/NULLIF(COUNT_IF(chal),0) AS pr FROM s GROUP BY 1,2),
e AS (
  SELECT s.*,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/[0-9]+[.][0-9]+[.]([0-9]+)',1,1,'e',1)) AS cbuild,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Firefox/([0-9]+)',1,1,'e',1)) AS fmaj,
    REGEXP_SUBSTR(ua,'Windows NT ([0-9.]+)',1,1,'e',1) AS nt,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS amaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'OS ([0-9]+)[0-9_]* like Mac OS X',1,1,'e',1)) AS imaj,
    REGEXP_SUBSTR(ua,'Mac OS X ([0-9_.]+)',1,1,'e',1) AS macv,
    REGEXP_SUBSTR(ua,'AppleWebKit/([0-9.+]+)',1,1,'e',1) AS wk,
    os IN ('Windows','OS X','Linux','GNU/Linux','Ubuntu','Chrome OS') AS desktop_os
  FROM s),
st AS (SELECT win, MODE(IFF(desktop_os, cmaj, NULL)) AS c_stable, MODE(fmaj) AS f_stable FROM e GROUP BY 1),
bc AS (SELECT cmaj, cbuild, COUNT(*) AS n FROM e WHERE cbuild > 0 AND cmaj BETWEEN 90 AND 200 GROUP BY 1,2),
bm AS (SELECT cmaj, cbuild AS branch FROM bc
       QUALIFY ROW_NUMBER() OVER (PARTITION BY cmaj ORDER BY n DESC) = 1 AND n >= 50 AND n >= 0.5 * SUM(n) OVER (PARTITION BY cmaj)),
f AS (
  SELECT e.*, st.c_stable, st.f_stable, b1.branch AS br_this, b0.branch AS br_prev
  FROM e JOIN st ON st.win = e.win
  LEFT JOIN bm b1 ON b1.cmaj = e.cmaj LEFT JOIN bm b0 ON b0.cmaj = e.cmaj - 1),
fl AS (
  SELECT f.*, ARRAY_CONSTRUCT_COMPACT(
    IFF(REGEXP_LIKE(ua,'.*(Chrome/|Safari/|Firefox/).*','s') AND NOT STARTSWITH(ua,'Mozilla/5.0 (') AND NOT REGEXP_LIKE(ua,'.*(Googlebot|bingbot|AdsBot|Applebot|YandexBot|DuckDuckBot|Baiduspider|facebookexternalhit|Facebot|Twitterbot|LinkedInBot|Slurp|PetalBot|SemrushBot|AhrefsBot|GPTBot|ClaudeBot|Amazonbot|crawler|spider|compatible;).*','is') AND ua NOT ILIKE '%roblox%', 'U2b not "Mozilla/5.0 (", no bot token, not Roblox app', NULL),
    IFF(REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium).*','is'), 'U4 headless / automation token', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Googlebot|bingbot|AdsBot|Applebot|YandexBot|DuckDuckBot|Baiduspider|facebookexternalhit|Facebot|Twitterbot|LinkedInBot|Slurp|PetalBot|SemrushBot|AhrefsBot|GPTBot|ClaudeBot|Amazonbot|crawler|spider|compatible;).*','is'), 'U5 declared crawler / bot', NULL),
    IFF(cmaj > c_stable + 3 OR cmaj = 0, 'U6 Chrome version never shipped', NULL),
    IFF(cbuild > 0 AND br_this IS NOT NULL AND br_prev IS NOT NULL AND (cbuild > br_this OR cbuild <= br_prev) AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AND ua NOT LIKE '%; U;%', 'U7a build mismatch, plain Chrome / WebView UA', NULL),
    IFF(cbuild > 0 AND br_this IS NOT NULL AND br_prev IS NOT NULL AND (cbuild > br_this OR cbuild <= br_prev) AND NOT (REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AND ua NOT LIKE '%; U;%'), 'U7b build mismatch, UA with extra tokens (OEM / app)', NULL),
    IFF(nt = '10.0.0' AND ua LIKE '%CreativeCloud%', 'U9a NT 10.0.0 Adobe Creative Cloud app', NULL),
    IFF(nt IS NOT NULL AND nt NOT IN ('5.0','5.1','5.2','6.0','6.1','6.2','6.3','10.0') AND ua NOT LIKE '%CreativeCloud%', 'U9b Windows NT does not exist, not Creative Cloud', NULL),
    IFF(amaj > 17 AND ua NOT LIKE '%UCBrowser%', 'U10b Android > 17, not UC Browser', NULL),
    IFF(ua LIKE '%like Mac OS X%' AND (ua LIKE '%iPhone%' OR ua LIKE '%iPad%') AND wk = '537.36', 'U13 iPhone/iPad UA with Chrome engine 537.36', NULL),
    IFF((ua LIKE '%Windows NT%' OR ua LIKE '%Android%') AND wk LIKE '605%' AND ua NOT ILIKE '%roblox%', 'U14b Windows/Android + Safari engine 605, not Roblox app', NULL),
    IFF(cmaj >= 40 AND ua NOT LIKE '%CriOS%' AND wk IS NOT NULL AND wk <> '537.36' AND NOT (wk LIKE '605%' AND ua LIKE '%Windows NT%'), 'U15b Chrome UA, engine not 537.36 (excl. U14)', NULL),
    IFF(desktop_os AND cmaj >= 113 AND cbuild > 0 AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(](Windows NT [0-9.]+; Win64; x64|Macintosh; Intel Mac OS X 10_15_7|X11; Linux x86_64)[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Safari/537[.]36$'), 'U16 plain desktop Chrome with full version (should be X.0.0.0)', NULL),
    IFF(cmaj >= 110 AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(]Linux; Android [^;)]+; [^;)]+[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Mobile Safari/537[.]36$') AND ua NOT LIKE '%Android 10; K)%', 'U17 plain Android Chrome with real model (should be "Android 10; K")', NULL),
    IFF(desktop_os AND cmaj BETWEEN 40 AND c_stable - 24 AND NOT REGEXP_LIKE(ua,'.*(Electron|Edg/|Edge/|MSAppHost|OPR/|YaBrowser|Valve|CEF).*','s'), 'U19b desktop Chrome >= 2 years old (excl. app hosts)', NULL)
  ) AS rules FROM f),
x AS (SELECT fl.win, fl.pk, fl.high, fl.chal, fl.ver, fl.ua, r.value::STRING AS rule FROM fl, LATERAL FLATTEN(input => fl.rules) r),
rk AS (
  SELECT x.win, x.rule, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, COUNT_IF(x.chal) AS ch, COUNT_IF(x.chal AND x.ver) AS cp,
    MAX(kb.hr) AS hr, MAX(kb.cr) AS cr, MAX(kb.pr) AS pr, LEFT(MODE(x.ua),150) AS ex
  FROM x JOIN kb ON kb.win = x.win AND kb.pk = x.pk
  GROUP BY 1,2,3),
agg AS (
  SELECT rule, win, SUM(n) AS hits, COUNT(*) AS keys_any, COUNT_IF(n >= 30) AS keys_30,
    COUNT_IF(n >= 30 AND hi >= 1.5 * n * hr AND hi > 0) AS keys_up,
    COUNT_IF(n >= 30 AND ((hi >= 1.5 * n * hr AND hi > 0) OR (hr >= 0.6 AND hi >= 0.95 * n))) AS keys_up_c,
    ROUND(100*SUM(hi)/SUM(n),1) AS high_pct, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS high_lift,
    ROUND(100*SUM(ch)/SUM(n),1) AS chal_pct, ROUND(SUM(ch)/NULLIF(SUM(n*cr),0),2) AS chal_lift,
    ROUND(SUM(cp)/NULLIF(SUM(ch*COALESCE(pr,0)),0),2) AS pass_ratio,
    ROUND(100*MAX(n)/SUM(n),0) AS top_key_pct, MAX_BY(ex, n) AS example
  FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' | '||win||' | hits '||hits||' | keys '||keys_any||' | up '||keys_up||'/'||keys_30||' (ceiling-aware '||keys_up_c||')'||' | High '||high_pct||'% x'||COALESCE(high_lift::STRING,'-')
  ||' | chal '||chal_pct||'% x'||COALESCE(chal_lift::STRING,'-')||' | pass x'||COALESCE(pass_ratio::STRING,'-')||' | topkey '||top_key_pct||'% | ex: '||example, ' ## ')
  WITHIN GROUP (ORDER BY rule, win) AS result
FROM agg
