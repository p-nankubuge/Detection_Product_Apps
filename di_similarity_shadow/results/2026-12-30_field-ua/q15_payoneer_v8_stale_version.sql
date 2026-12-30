-- q15: Payoneer V8 cluster - is the Chrome version stale, and how many devices share the top UA
-- Payoneer K2 all sessions, 12 Nov and 3 Dec. A normal frozen Windows Chrome versions, B device variety behind the top UA, C Chrome majors in WOW64 UAs.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q15_payoneer_v8_stale_version_result.txt

WITH b AS (
  SELECT IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, p.ua_at_session_created AS ua, SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp, SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr,
    TRY_TO_NUMBER(REGEXP_SUBSTR(p.ua_at_session_created,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj, REGEXP_SUBSTR(p.ua_at_session_created,'[(]([^)]*)[)]',1,1,'e',1) AS pb
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE p.public_key = 'EE844FC3-499D-4A4D-A643-D7400F0FD4DE' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))),
c AS (SELECT * FROM b WHERE REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(]Windows[^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9.]+ Safari/537[.]36$')),
rs AS (
  SELECT 'A' AS sec, win AS o, 'A '||win||' frozen Win Chrome (Win64; x64): n'||COUNT(*)||' median major '||MEDIAN(cmaj)||' | share <=132: '||ROUND(100*COUNT_IF(cmaj<=132)/COUNT(*),1)||'%' AS t FROM c WHERE pb = 'Windows NT 10.0; Win64; x64' GROUP BY win
  UNION ALL SELECT 'B', win, 'B '||win||' WOW64 Chrome 132.0.0.0 exact: n'||COUNT(*)||' distinct dp '||COUNT(DISTINCT dp)||' distinct screen '||COUNT(DISTINCT scr)||' distinct dp+screen '||COUNT(DISTINCT dp||scr) FROM b WHERE ua = 'Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36' GROUP BY win
  UNION ALL SELECT 'C', win||LPAD(cmaj::STRING,4,'0'), 'C '||win||' WOW64 Chrome major '||cmaj||': '||COUNT(*) FROM c WHERE pb = 'Windows NT 10.0; WOW64' GROUP BY win, cmaj QUALIFY ROW_NUMBER() OVER (PARTITION BY win ORDER BY COUNT(*) DESC) <= 4
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o) AS result FROM rs
