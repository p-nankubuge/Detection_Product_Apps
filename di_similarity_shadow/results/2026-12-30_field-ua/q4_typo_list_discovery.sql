-- Typo list discovery (user, 30 Dec): keep a list of the correct fixed UA words; any word 1-2 letters away from one of them
-- (case counts: "chrome" is not "Chrome") but not an exact match is a typo candidate. Words of 4+ characters, same first letter
-- (ignoring case); 1 edit allowed for correct words of 5-6 letters, 2 edits for 7+. Short words (Edg, CrOS, iPad, iPod, OPR, X11) are not fuzzed.
-- Lists every candidate with sampled hits, keys, High % and High lift vs the keys' normal, so each can be labelled typo or legitimate look-alike.
-- Sessions created 12 Nov and 3 Dec 2026, 1/32 sample, sessions with a DI signature, QA key excluded.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    IFF(p.session_ts < '2026-12-01','N','D') AS win
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, COUNT_IF(high)/COUNT(*) AS hr FROM s GROUP BY 1,2),
canon AS (SELECT column1 AS w FROM VALUES ('Mozilla'),('AppleWebKit'),('KHTML'),('Gecko'),('Safari'),('Chrome'),('Chromium'),('Firefox'),('Version'),('Mobile'),('Build'),
  ('CriOS'),('FxiOS'),('EdgiOS'),('SamsungBrowser'),('HeadlessChrome'),('Windows'),('Macintosh'),('Intel'),('Linux'),('Android'),('iPhone'),('Win64'),('WOW64'),('compatible'),('like')),
t AS (SELECT s.win, s.pk, s.high, s.ua, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '[A-Za-z][A-Za-z0-9]{3,}')) f),
m AS (
  SELECT t.*, c.w FROM t JOIN canon c
    ON LOWER(LEFT(t.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(t.tok) - LENGTH(c.w)) <= 2
   AND LENGTH(c.w) >= 5
   AND EDITDISTANCE(t.tok, c.w) BETWEEN 1 AND IFF(LENGTH(c.w) >= 7, 2, 1)
  WHERE t.tok NOT IN (SELECT w FROM canon)),
agg AS (
  SELECT m.tok, m.w, COUNT(*) AS n, COUNT(DISTINCT m.pk) AS keys, COUNT(DISTINCT m.win) AS wins,
    ROUND(100*COUNT_IF(m.high)/COUNT(*),0) AS high_pct, ROUND(COUNT_IF(m.high)/NULLIF(SUM(kb.hr),0),2) AS lift,
    LEFT(MODE(m.ua),130) AS ex
  FROM m JOIN kb ON kb.win = m.win AND kb.pk = m.pk GROUP BY 1,2)
SELECT LISTAGG(tok||'~'||w||' n'||n||' k'||keys||' w'||wins||' H'||high_pct||'% x'||COALESCE(lift::STRING,'-')||' | '||ex, ' ## ') WITHIN GROUP (ORDER BY n DESC) AS result
FROM agg
