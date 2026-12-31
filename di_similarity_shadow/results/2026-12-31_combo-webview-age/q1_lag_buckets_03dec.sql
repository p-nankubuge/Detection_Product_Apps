-- q1_lag_buckets_03dec: Android WebView / Chrome: Chromium versions behind current (p90 of non-High that day), capped by the Android version cut-off (D-31). Graded per lag bucket. Declared bots and Samsung excluded. 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, ua,
  ua LIKE '%Android%' AND (ua LIKE '%; wv)%' OR ua LIKE '%Version/4.0 Chrome/%') AND NOT (ua ILIKE '%bot%' OR ua ILIKE '%compatible;%') AS wv,
  ua LIKE '%Android%' AND ua LIKE '%Chrome/%' AND NOT (ua LIKE '%; wv)%' OR ua LIKE '%Version/4.0 Chrome/%') AND ua NOT LIKE '%SamsungBrowser%' AND NOT (ua ILIKE '%bot%' OR ua ILIKE '%compatible;%') AS ach,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS andv FROM s),
cur AS (SELECT APPROX_PERCENTILE(chv, 0.9) AS c90 FROM e WHERE (wv OR ach) AND NOT high AND chv IS NOT NULL),
f AS (SELECT e.*, cur.c90, LEAST(cur.c90, CASE WHEN andv <= 4 THEN 81 WHEN andv = 5 THEN 95 WHEN andv = 6 THEN 106 WHEN andv = 7 THEN 119 WHEN andv IN (8,9) THEN 138 ELSE cur.c90 END) - chv AS lag,
  CASE WHEN wv THEN 'webview' ELSE 'chrome_app' END AS kind FROM e, cur WHERE (wv OR ach) AND chv IS NOT NULL AND andv IS NOT NULL),
b AS (SELECT pk, high, kind, c90, CASE WHEN lag <= 3 THEN 'a_lag0-3' WHEN lag <= 12 THEN 'b_lag4-12' WHEN lag <= 24 THEN 'c_lag13-24' WHEN lag <= 48 THEN 'd_lag25-48' ELSE 'e_lag49+' END AS bk FROM f),
kb AS (SELECT pk, kind, COUNT_IF(high)/COUNT(*) hr FROM b GROUP BY 1,2),
rk AS (SELECT b.kind, b.bk, b.pk, COUNT(*) n, COUNT_IF(b.high) hi, MAX(kb.hr) hr FROM b JOIN kb ON kb.pk=b.pk AND kb.kind=b.kind GROUP BY 1,2,3),
agg AS (SELECT kind, bk, SUM(n) n, COUNT(*) nk, COUNT_IF(n>=30) k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) lift, ROUND(100*SUM(hi)/SUM(n)) hp FROM rk GROUP BY 1,2)
SELECT 'current(p90 non-High)='||(SELECT c90 FROM cur)||' ## '||LISTAGG(kind||' '||bk||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY kind, bk) AS result FROM agg
