-- q12: T1 typo rule re-run with the fix (all keys, both dates, 1/32 sample)
-- Fix: a word is only checked when it starts the UA or follows a space or '(' (so app_version/ is skipped), and is followed by '/<digit>' (so version/vc- is skipped). A = grade by platform, B = top words, C = Payoneer K2 hits (none).
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q12_t1_typo_fixed_result.txt

WITH s AS (
  SELECT p.session AS sid, IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua,
    CASE WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Android|iPhone|iPad|iPod|Mobile).*') THEN 'mob' WHEN REGEXP_LIKE(p.ua_at_session_created,'.*(Windows NT|Macintosh|X11|CrOS).*') THEN 'desk' ELSE 'oth' END AS plat
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
kb AS (SELECT win, pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM s GROUP BY 1,2,3),
canon_p AS (SELECT column1 AS w FROM VALUES ('Mozilla'),('AppleWebKit'),('Chrome'),('Chromium'),('Safari'),('Firefox'),('Version'),('Gecko'),('Mobile'),('CriOS'),('FxiOS'),('EdgiOS'),('SamsungBrowser'),('HeadlessChrome')),
canon_o AS (SELECT column1 AS w FROM VALUES ('Android'),('Windows'),('iPhone')),
tp AS (SELECT s.sid, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '(^|[ (])([A-Za-z][A-Za-z0-9]{3,})/[0-9]', 1, 1, 'e', 2)) f),
tos AS (SELECT s.sid, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '(^|[ (]|; )([A-Za-z][A-Za-z0-9]{3,}) (NT |OS )?[0-9]', 1, 1, 'e', 2)) f),
hit AS (
  SELECT tp.sid, tp.tok FROM tp JOIN canon_p c ON tp.tok <> c.w AND (LOWER(tp.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tp.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tp.tok)-LENGTH(c.w)) <= 2 AND EDITDISTANCE(tp.tok, c.w) BETWEEN 1 AND IFF(LENGTH(c.w) >= 7, 2, 1)))
    WHERE tp.tok NOT IN (SELECT w FROM canon_p) AND tp.tok NOT IN ('Chr0me')
  UNION ALL
  SELECT tos.sid, tos.tok FROM tos JOIN canon_o c ON tos.tok <> c.w AND (LOWER(tos.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tos.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tos.tok)-LENGTH(c.w)) <= 1 AND EDITDISTANCE(tos.tok, c.w) = 1))
    WHERE tos.tok NOT IN (SELECT w FROM canon_o) AND tos.tok NOT IN ('Andr0id')),
ty AS (SELECT sid, LISTAGG(DISTINCT tok, ',') AS toks FROM hit GROUP BY sid),
f AS (SELECT s.*, ty.toks FROM s JOIN ty ON ty.sid = s.sid),
rk AS (SELECT f.win, f.plat, f.pk, COUNT(*) AS n, COUNT_IF(f.high) AS hi, MAX(kb.hr) AS hr FROM f JOIN kb ON kb.win=f.win AND kb.pk=f.pk AND kb.plat=f.plat GROUP BY 1,2,3),
g AS (SELECT 'A grade' AS sec, win||' '||plat AS o, win||' '||plat||' n'||SUM(n)||' keys '||COUNT(*)||' up '||COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0)||'/'||COUNT_IF(n>=30)||' H'||ROUND(100*SUM(hi)/SUM(n))||'% x'||ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS t FROM rk GROUP BY win, plat),
w AS (SELECT 'B word' AS sec, LPAD(COUNT(*)::STRING,6,'0') AS o, toks||' n'||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% keys '||COUNT(DISTINCT pk)||' | '||REPLACE(LEFT(MODE(ua),120),'|','/') AS t FROM f GROUP BY toks QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 10),
p AS (SELECT 'C payoneer' AS sec, win AS o, win||' n'||COUNT(*) AS t FROM f WHERE pk='EE844FC3-499D-4A4D-A643-D7400F0FD4DE' GROUP BY win)
SELECT LISTAGG(sec||': '||t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM (SELECT * FROM g UNION ALL SELECT * FROM w UNION ALL SELECT * FROM p)