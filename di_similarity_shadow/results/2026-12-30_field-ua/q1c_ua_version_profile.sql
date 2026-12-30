-- Version profile inside the UA: Chrome major and build, Windows NT, Android, iOS, "Version/" token, Mac OS X, Firefox, and AppleWebKit by OS.
-- Sessions created 3 Dec 2026, all keys except the QA key, 1/32 sample, sessions with a DI signature. Counts are sampled sessions.
WITH s AS (
 SELECT ua_at_session_created AS ua, browser_name_at_session_created br, os_at_session_created os
 FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
 WHERE session_last_timestamp >= '2026-12-03' AND session_last_timestamp < '2026-12-04 06:00:00' AND session_ts >= '2026-12-03' AND session_ts < '2026-12-04'
 AND MOD(ABS(HASH(session)),32)=0 AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND di_highest_signature_at_session_created IS NOT NULL),
e AS (SELECT
 REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1) cmaj,
 REGEXP_SUBSTR(ua,'Chrome/[0-9]+\\.[0-9]+\\.([0-9]+)',1,1,'e',1) cbuild,
 REGEXP_SUBSTR(ua,'Windows NT ([0-9.]+)',1,1,'e',1) nt,
 REGEXP_SUBSTR(ua,'Android ([0-9.]+)',1,1,'e',1) andv,
 REGEXP_SUBSTR(ua,'OS ([0-9_]+) like Mac',1,1,'e',1) iosv,
 REGEXP_SUBSTR(ua,'Version/([0-9.]+)',1,1,'e',1) ver,
 REGEXP_SUBSTR(ua,'Mac OS X ([0-9_.]+)',1,1,'e',1) macv,
 REGEXP_SUBSTR(ua,'Firefox/([0-9.]+)',1,1,'e',1) ffv,
 REGEXP_SUBSTR(ua,'AppleWebKit/([0-9.+]+)',1,1,'e',1) wk, ua, os
 FROM s)
SELECT
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY TRY_TO_NUMBER(k) DESC) FROM (SELECT cmaj k, COUNT(*) n FROM e WHERE cmaj IS NOT NULL GROUP BY 1)) chrome_major,
 (SELECT LISTAGG(k||'>'||b||':'||n,' ') WITHIN GROUP (ORDER BY TRY_TO_NUMBER(k) DESC, n DESC) FROM (SELECT cmaj k, cbuild b, COUNT(*) n FROM e WHERE cbuild IS NOT NULL AND cbuild<>'0' AND TRY_TO_NUMBER(cmaj)>=140 GROUP BY 1,2 HAVING COUNT(*)>=20)) chrome_build,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT nt k, COUNT(*) n FROM e WHERE nt IS NOT NULL GROUP BY 1)) winnt,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT andv k, COUNT(*) n FROM e WHERE andv IS NOT NULL GROUP BY 1)) android,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT iosv k, COUNT(*) n FROM e WHERE iosv IS NOT NULL GROUP BY 1 HAVING COUNT(*)>=3)) ios,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT ver k, COUNT(*) n FROM e WHERE ver IS NOT NULL GROUP BY 1 HAVING COUNT(*)>=3)) version_tok,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT macv k, COUNT(*) n FROM e WHERE macv IS NOT NULL GROUP BY 1)) mac,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT ffv k, COUNT(*) n FROM e WHERE ffv IS NOT NULL GROUP BY 1 HAVING COUNT(*)>=3)) firefox,
 (SELECT LISTAGG(k||':'||n,' ') WITHIN GROUP (ORDER BY n DESC) FROM (SELECT os||'|'||wk k, COUNT(*) n FROM e GROUP BY 1 HAVING COUNT(*)>=3)) webkit;
