-- Typo scan: split every UA into words of 4+ letters, keep common words (>= 5,000 sampled uses) and rare words (< 500),
-- and list rare words 0-2 letters away from a common word (same first letter). Sessions created 3 Dec 2026, 1/32 sample, sessions with a DI signature.
WITH s AS (
 SELECT ua_at_session_created AS ua
 FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
 WHERE session_last_timestamp >= '2026-12-03' AND session_last_timestamp < '2026-12-04 06:00:00' AND session_ts >= '2026-12-03' AND session_ts < '2026-12-04'
 AND MOD(ABS(HASH(session)),32)=0 AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND di_highest_signature_at_session_created IS NOT NULL),
t AS (SELECT f.value::string tok FROM s, LATERAL FLATTEN(input=>REGEXP_SUBSTR_ALL(s.ua,'[A-Za-z]{4,}')) f),
c AS (SELECT tok, COUNT(*) n FROM t GROUP BY tok),
common AS (SELECT tok, n FROM c WHERE n >= 5000),
rare AS (SELECT tok, n FROM c WHERE n < 500),
m AS (SELECT r.tok rtok, r.n rn, cm.tok ctok, cm.n cn, EDITDISTANCE(LOWER(r.tok),LOWER(cm.tok)) d
 FROM rare r JOIN common cm ON ABS(LENGTH(r.tok)-LENGTH(cm.tok))<=2 AND LEFT(LOWER(r.tok),1)=LEFT(LOWER(cm.tok),1)
 WHERE EDITDISTANCE(LOWER(r.tok),LOWER(cm.tok)) BETWEEN 0 AND 2 AND r.tok<>cm.tok)
SELECT (SELECT LISTAGG(tok||':'||n, ' ') WITHIN GROUP (ORDER BY n DESC) FROM common) common_toks,
 (SELECT LISTAGG(rtok||'('||rn||')~'||ctok||'/d'||d, ' ') WITHIN GROUP (ORDER BY rn DESC) FROM m) near_misses;
