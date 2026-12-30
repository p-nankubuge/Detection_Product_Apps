-- q11: Payoneer K2 - which word makes the T1 typo rule fire
-- All sessions created 3 Dec 2026 (unsampled). p = product-token word, o = OS word.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q11_payoneer_typo_trigger_tokens_result.txt

WITH s AS (SELECT p.session AS sid, p.ua_at_session_created AS ua FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.di_highest_signature_at_session_created IS NOT NULL AND p.public_key = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE'
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
canon_p AS (SELECT column1 AS w FROM VALUES ('Mozilla'),('AppleWebKit'),('Chrome'),('Chromium'),('Safari'),('Firefox'),('Version'),('Gecko'),('Mobile'),('CriOS'),('FxiOS'),('EdgiOS'),('SamsungBrowser'),('HeadlessChrome')),
canon_o AS (SELECT column1 AS w FROM VALUES ('Android'),('Windows'),('iPhone')),
tp AS (SELECT s.sid, s.ua, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '([A-Za-z][A-Za-z0-9]{3,})/', 1, 1, 'e', 1)) f),
tos AS (SELECT s.sid, s.ua, f.value::STRING AS tok FROM s, LATERAL FLATTEN(input => REGEXP_SUBSTR_ALL(s.ua, '([A-Za-z][A-Za-z0-9]{3,}) (NT |OS )?[0-9]', 1, 1, 'e', 1)) f),
hit AS (
  SELECT 'p' AS slot, tp.tok, c.w, tp.sid, tp.ua FROM tp JOIN canon_p c ON tp.tok <> c.w AND (LOWER(tp.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tp.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tp.tok)-LENGTH(c.w)) <= 2 AND EDITDISTANCE(tp.tok, c.w) BETWEEN 1 AND IFF(LENGTH(c.w) >= 7, 2, 1)))
    WHERE tp.tok NOT IN (SELECT w FROM canon_p)
  UNION ALL
  SELECT 'o', tos.tok, c.w, tos.sid, tos.ua FROM tos JOIN canon_o c ON tos.tok <> c.w AND (LOWER(tos.tok) = LOWER(c.w)
      OR (LOWER(LEFT(tos.tok,1)) = LOWER(LEFT(c.w,1)) AND ABS(LENGTH(tos.tok)-LENGTH(c.w)) <= 1 AND EDITDISTANCE(tos.tok, c.w) = 1))
    WHERE tos.tok NOT IN (SELECT w FROM canon_o)),
g AS (SELECT slot, tok, w, COUNT(DISTINCT sid) AS n, REPLACE(SUBSTR(MODE(ua), GREATEST(POSITION(tok IN MODE(ua))-60,1), 140),'|','/') AS ctx FROM hit GROUP BY 1,2,3)
SELECT LISTAGG(slot||' '||tok||'~'||w||' n'||n||' | ...'||ctx, ' ## ') WITHIN GROUP (ORDER BY n DESC) AS result FROM g