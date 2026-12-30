-- q14: Payoneer V8 cluster - WebGL, screen, both dates, and the same UAs on other keys
-- Payoneer K2 all sessions (12 Nov and 3 Dec); other keys 1/32 sample, 3 Dec. Note: signature part 6 field 3 is the WebGL shading-language string, not the GPU renderer.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q14_payoneer_v8_context_result.txt

WITH b AS (
  SELECT p.session AS sid, p.public_key AS pk, IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver, COALESCE(p.was_challenged,0) = 1 AS chal,
    p.ua_at_session_created AS ua, p.di_highest_signature_at_session_created AS sig
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.di_highest_signature_at_session_created IS NOT NULL AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))
    AND (p.public_key = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE' OR MOD(ABS(HASH(p.session)),32) = 0)),
e AS (SELECT b.*, pk = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE' AS pay, MOD(ABS(HASH(sid)),32) = 0 AS samp,
    REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Safari/537[.]36$') AS plain,
    SPLIT_PART(sig,'||',6) AS gl, SPLIT_PART(sig,'||',3) AS scr FROM b),
f AS (SELECT e.*, plain AND cmaj >= 110 AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0') AND REGEXP_LIKE(pb,'^(Windows|Macintosh|X11).*') AS v8,
    ua IN ('Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36','Mozilla/5.0 (Windows NT 6.1; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36','Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/148.0.0.0 Safari/537.36') AS top3
  FROM e),
pdesk AS (SELECT * FROM f WHERE pay AND win='Dec' AND REGEXP_LIKE(pb,'^(Windows|Macintosh|X11).*')),
rs AS (
  SELECT 'A' AS sec, LPAD(COUNT(*)::STRING,7,'0') AS o, 'A gl '||IFF(v8,'v8','ok')||': '||COUNT(*)||' ('||ROUND(100*RATIO_TO_REPORT(COUNT(*)) OVER (PARTITION BY v8),1)||'%) '||REGEXP_REPLACE(SPLIT_PART(gl,'::',3),'[(]0x[0-9A-Fa-f]+[)]','') AS t
    FROM pdesk GROUP BY v8, REGEXP_REPLACE(SPLIT_PART(gl,'::',3),'[(]0x[0-9A-Fa-f]+[)]','') QUALIFY ROW_NUMBER() OVER (PARTITION BY v8 ORDER BY COUNT(*) DESC) <= 5
  UNION ALL SELECT 'B', LPAD(COUNT(*)::STRING,7,'0'), 'B scr '||IFF(v8,'v8','ok')||': '||COUNT(*)||' ('||ROUND(100*RATIO_TO_REPORT(COUNT(*)) OVER (PARTITION BY v8),1)||'%) '||scr
    FROM pdesk GROUP BY v8, scr QUALIFY ROW_NUMBER() OVER (PARTITION BY v8 ORDER BY COUNT(*) DESC) <= 4
  UNION ALL SELECT 'C', win, 'C payoneer '||win||' desk v8 n'||COUNT_IF(v8)||' of '||COUNT(*)||' | top3 UAs n'||COUNT_IF(top3)||' H'||COUNT_IF(v8 AND high)||' chal'||COUNT_IF(v8 AND chal)||' ver'||COUNT_IF(v8 AND ver)
    FROM f WHERE pay AND REGEXP_LIKE(pb,'^(Windows|Macintosh|X11).*') GROUP BY win
  UNION ALL SELECT 'D', LPAD(COUNT(*)::STRING,7,'0'), 'D top3 other keys (1/32 Dec): '||COUNT(*)||' sess, H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*))||'% keys '||COUNT(DISTINCT pk)
    FROM f WHERE samp AND NOT pay AND top3 AND win='Dec'
  UNION ALL SELECT 'E', LPAD(COUNT(*)::STRING,7,'0'), 'E top3 by key: '||LEFT(pk,8)||' n'||COUNT(*)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*))||'%'
    FROM f WHERE samp AND NOT pay AND top3 AND win='Dec' GROUP BY pk QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 8
  UNION ALL SELECT 'F', 'x', 'F payoneer Dec v8 with Windows 7/8 + Chrome>=110 (K4): '||COUNT_IF(v8 AND REGEXP_LIKE(pb,'^Windows NT 6[.][0-3].*'))||' of '||COUNT_IF(v8)||' | WOW64 '||COUNT_IF(v8 AND pb LIKE '%WOW64%')||' | BugBounty '||COUNT_IF(pb ILIKE '%bugbounty%')
    FROM pdesk
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM rs
