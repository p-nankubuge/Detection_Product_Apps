-- q17: the X11; Ubuntu Chrome UA on all keys, and how much has the DoorDash fleet shape
-- 1/32 sample, 12 Nov and 3 Dec. Fleet shape = one of the 3 screens (available = full size) and Linux x86_64 device_params ending 1757D.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q17_ubuntu_chrome_other_keys_result.txt

WITH b AS (
  SELECT p.public_key AS pk, IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr, SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.di_highest_signature_at_session_created IS NOT NULL AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))
    AND REGEXP_LIKE(p.ua_at_session_created, '^Mozilla/5[.]0 [(]X11; Ubuntu; Linux x86_64[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] Chrome/[0-9]+[.]0[.]0[.]0 Safari/537[.]36$')),
f AS (SELECT b.*, scr IN ('1280,720::1280,720','1440,730::1440,730','1920,1080::1920,1080') AND dp LIKE 'Linux x86_64::0::1::24::%::1757D%' AS fleet FROM b),
rs AS (
  SELECT 'A' AS sec, win AS o, 'A '||win||' all keys (1/32): n'||COUNT(*)||' keys '||COUNT(DISTINCT pk)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*))||'% | fleet-shape n'||COUNT_IF(fleet)||' H'||ROUND(100*COUNT_IF(fleet AND high)/NULLIF(COUNT_IF(fleet),0))||'% keys '||COUNT(DISTINCT IFF(fleet,pk,NULL)) AS t FROM f GROUP BY win
  UNION ALL SELECT 'B', win||LPAD(COUNT(*)::STRING,7,'0'), 'B '||win||' by key: '||LEFT(pk,8)||' n'||COUNT(*)||' fleet '||COUNT_IF(fleet)||' H'||ROUND(100*COUNT_IF(high)/COUNT(*))||'% ver'||ROUND(100*COUNT_IF(ver)/COUNT(*))||'%' FROM f GROUP BY win, pk QUALIFY ROW_NUMBER() OVER (PARTITION BY win ORDER BY COUNT(*) DESC) <= 6
)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o DESC) AS result FROM rs
