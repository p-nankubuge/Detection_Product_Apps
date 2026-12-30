-- UA field rules graded with the all-keys proxy (D-25): are sessions with the trait rated High / challenged more than their own key's normal?
-- Windows: sessions created 12 Nov and 3 Dec 2026 (one day each), 1/32 sample on session hash, sessions with a DI signature only. Excludes the Arkose QA key.
-- The UA is taken from ua_at_session_created, which equals the signature's UA part (part 5) for 2,751,946 of 2,751,947 sampled sessions (q1).
-- "stable" Chrome / Firefox = the most common major version in that window. Chrome build check uses each major's own build number,
-- learned from the same sample (most common non-zero build per major, kept only if it holds >= 50% of that major's full-version UAs and >= 50 hits).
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
    -- Format and typo (Bad by logic: browsers write these words from fixed code)
    IFF(REGEXP_LIKE(ua,'.*(Mozila/|Mozzila|Mozlla|Mozillla|AppleWebkit/|Applewebkit|applewebkit|AppelWebKit|KHTLM|KTHML|like Geko|like Gecco|Chorme/|Crhome/|Chrom/|chrome/[0-9]|Safri/|Bulid/|Buid/|Built/|Biuld/|ADROID|Andriod|Andorid|Windws|Widows|Window NT|windows NT|Macintoch|Macintosch|Machintosh|iphone OS|Iphone OS|IPhone OS|Moblie|Versoin/|Verison/).*','s'), 'U1 typo in a fixed UA word', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Chrome/|Safari/|Firefox/).*','s') AND NOT STARTSWITH(ua,'Mozilla/5.0 ('), 'U2 browser UA not starting "Mozilla/5.0 ("', NULL),
    IFF(ua LIKE '%  %' OR ua <> TRIM(ua) OR ua LIKE '%;;%' OR ua LIKE '%( %' OR ua LIKE '% )%', 'U3 broken spacing / punctuation', NULL),
    -- Self-declared automation / bots
    IFF(REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium).*','is'), 'U4 headless / automation token', NULL),
    IFF(REGEXP_LIKE(ua,'.*(Googlebot|bingbot|AdsBot|Applebot|YandexBot|DuckDuckBot|Baiduspider|facebookexternalhit|Facebot|Twitterbot|LinkedInBot|Slurp|PetalBot|SemrushBot|AhrefsBot|GPTBot|ClaudeBot|crawler|spider).*','is'), 'U5 declared crawler / bot', NULL),
    -- Versions that never shipped (Bad by logic)
    IFF(cmaj > c_stable + 3 OR cmaj = 0, 'U6 Chrome version never shipped', NULL),
    IFF(cbuild > 0 AND br_this IS NOT NULL AND br_prev IS NOT NULL AND (cbuild > br_this OR cbuild <= br_prev), 'U7 Chrome build does not match its version', NULL),
    IFF(fmaj > f_stable + 2, 'U8 Firefox version never shipped', NULL),
    IFF(nt IS NOT NULL AND nt NOT IN ('5.0','5.1','5.2','6.0','6.1','6.2','6.3','10.0'), 'U9 Windows NT version does not exist', NULL),
    IFF(amaj > 17, 'U10 Android version > 17 (API level?)', NULL),
    IFF(imaj BETWEEN 19 AND 25 OR imaj > 27, 'U11 iOS version never shipped (19-25 or > 27)', NULL),
    IFF(REGEXP_LIKE(macv,'10[_.]15[_.]([89]|[1-9][0-9])') OR TRY_TO_NUMBER(REGEXP_SUBSTR(macv,'^[0-9]+')) BETWEEN 16 AND 25 OR TRY_TO_NUMBER(REGEXP_SUBSTR(macv,'^[0-9]+')) > 27, 'U12 macOS version never shipped', NULL),
    -- Engine version wrong for the OS / browser (Bad by logic)
    IFF(ua LIKE '%like Mac OS X%' AND (ua LIKE '%iPhone%' OR ua LIKE '%iPad%') AND wk = '537.36', 'U13 iPhone/iPad UA with Chrome engine 537.36', NULL),
    IFF((ua LIKE '%Windows NT%' OR ua LIKE '%Android%') AND wk LIKE '605%', 'U14 Windows/Android UA with Safari engine 605', NULL),
    IFF(cmaj >= 40 AND ua NOT LIKE '%CriOS%' AND wk IS NOT NULL AND wk <> '537.36', 'U15 Chrome UA with engine not 537.36', NULL),
    -- Suspicious: real browser would hide detail (UA reduction) or is very old
    IFF(desktop_os AND cmaj >= 113 AND cbuild > 0 AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(](Windows NT [0-9.]+; Win64; x64|Macintosh; Intel Mac OS X 10_15_7|X11; Linux x86_64)[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Safari/537[.]36$'), 'U16 plain desktop Chrome with full version (should be X.0.0.0)', NULL),
    IFF(cmaj >= 110 AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(]Linux; Android [^;)]+; [^;)]+[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Mobile Safari/537[.]36$') AND ua NOT LIKE '%Android 10; K)%', 'U17 plain Android Chrome with real model (should be "Android 10; K")', NULL),
    IFF(cmaj >= 110 AND cbuild > 0 AND REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(]Linux; Android 10; K[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Mobile Safari/537[.]36$'), 'U18 reduced "Android 10; K" but full Chrome version', NULL),
    IFF(desktop_os AND cmaj BETWEEN 40 AND c_stable - 24 AND NOT REGEXP_LIKE(ua,'.*(Electron|Edg/|OPR/|YaBrowser|Valve|CEF).*','s'), 'U19 desktop Chrome >= 2 years old', NULL)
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
    ROUND(100*SUM(hi)/SUM(n),1) AS high_pct, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS high_lift,
    ROUND(100*SUM(ch)/SUM(n),1) AS chal_pct, ROUND(SUM(ch)/NULLIF(SUM(n*cr),0),2) AS chal_lift,
    ROUND(SUM(cp)/NULLIF(SUM(ch*COALESCE(pr,0)),0),2) AS pass_ratio,
    ROUND(100*MAX(n)/SUM(n),0) AS top_key_pct, MAX_BY(ex, n) AS example
  FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' | '||win||' | hits '||hits||' | keys '||keys_any||' | up '||keys_up||'/'||keys_30||' | High '||high_pct||'% x'||COALESCE(high_lift::STRING,'-')
  ||' | chal '||chal_pct||'% x'||COALESCE(chal_lift::STRING,'-')||' | pass x'||COALESCE(pass_ratio::STRING,'-')||' | topkey '||top_key_pct||'% | ex: '||example, ' ## ')
  WITHIN GROUP (ORDER BY rule, win) AS result
FROM agg
