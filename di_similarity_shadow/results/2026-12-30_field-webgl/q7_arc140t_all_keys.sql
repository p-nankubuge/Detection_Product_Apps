-- q7_arc140t_all_keys: Intel Arc 140T renderer across all keys, 1/32 sample, both dates: key, OS, font hash, Linux UA or not.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY.
WITH s AS (
  SELECT IFF(p.session_ts < '2026-12-01','Nov','Dec') AS win, p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver, p.ua_at_session_created AS ua, p.os_at_session_created AS os,
    SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) AS rnd, SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))
    AND SPLIT_PART(SPLIT_PART(p.di_highest_signature_at_session_created,'||',6),'::',6) LIKE '%Arc(TM) 140T%')
SELECT LISTAGG(win||' '||LEFT(pk,8)||' '||os||' dpfont='||RIGHT(dp,5)||' linuxUA='||lx||' n'||n||' H'||hp||'% ver'||vp||'%', ' ## ') WITHIN GROUP (ORDER BY win, n DESC) AS result FROM (
  SELECT win, pk, os, dp, ua LIKE '%X11; Linux%' AS lx, COUNT(*) n, ROUND(100*COUNT_IF(high)/COUNT(*)) hp, ROUND(100*COUNT_IF(ver)/COUNT(*)) vp FROM s GROUP BY 1,2,3,4,5 QUALIFY ROW_NUMBER() OVER (PARTITION BY win ORDER BY COUNT(*) DESC) <= 8)
