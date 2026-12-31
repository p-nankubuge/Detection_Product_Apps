-- q3a_rules_03dec: FINAL. Browser version vs OS version rules V1-V5, declared-bot UAs split out as B0. 1/32 sample, 3 Dec 2026.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (
  SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, ua,
  CASE WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPod%' OR ua LIKE '%iPad%' OR ua LIKE '%Android%' THEN 'mob' WHEN ua LIKE '%Windows NT%' OR ua LIKE '%Macintosh%' OR ua LIKE '%CrOS%' OR ua LIKE '%X11;%' OR ua LIKE '%Linux x86_64%' THEN 'desk' ELSE 'oth' END AS plat,
  (ua ILIKE '%bot%' OR ua ILIKE '%compatible;%' OR ua ILIKE '%Synthetics%' OR ua ILIKE '%GoogleOther%' OR ua ILIKE '%crawler%' OR ua ILIKE '%spider%') AS declbot,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS chv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Firefox/([0-9]+)',1,1,'e',1)) AS ffv,
  REGEXP_SUBSTR(ua,'Windows NT ([0-9]+[.][0-9]+)',1,1,'e',1) AS nt,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10[_.]([0-9]+)',1,1,'e',1)) AS macmin,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10_15_([0-9]+)',1,1,'e',1)) AS mac15p,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS andv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,' OS ([0-9]+)_[0-9]',1,1,'e',1)) AS iosv,
  TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Version/([0-9]+)',1,1,'e',1)) AS safv,
  (ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%') AND ua LIKE '%Safari/%' AND ua NOT LIKE '%CriOS%' AND ua NOT LIKE '%FxiOS%' AND ua NOT LIKE '%EdgiOS%' AND ua LIKE '%Version/%Mobile/%' AS iossaf
  FROM s),
fl AS (SELECT pk, plat, high,
  CASE WHEN NOT declbot AND chv IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND chv > 49) OR (nt IN ('6.1','6.2','6.3') AND chv > 109)) THEN 'V1_chromium_too_new_for_windows' END r1,
  CASE WHEN NOT declbot AND chv IS NOT NULL AND ua LIKE '%Macintosh%' AND ((macmin <= 10 AND chv > 87) OR (macmin IN (11,12) AND chv > 103) OR (macmin IN (13,14) AND chv > 116) OR (macmin = 15 AND mac15p IS NOT NULL AND mac15p <> 7 AND chv > 128)) THEN 'V2_chromium_too_new_for_macos' END r2,
  CASE WHEN NOT declbot AND ffv IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND ffv > 52) OR (nt IN ('6.1','6.2','6.3') AND ffv > 115) OR (ua LIKE '%Macintosh%' AND macmin IN (12,13,14) AND ffv > 115) OR (ua LIKE '%Macintosh%' AND macmin <= 11 AND ffv > 78)) THEN 'V3_firefox_too_new_for_os' END r3,
  CASE WHEN NOT declbot AND iossaf AND safv IS NOT NULL AND iosv IS NOT NULL AND safv > iosv AND NOT (safv >= 26 AND iosv IN (18,19)) THEN 'V4a_ios_safari_newer_than_ios' END r4,
  CASE WHEN NOT declbot AND iossaf AND safv IS NOT NULL AND iosv IS NOT NULL AND safv < iosv THEN 'V4b_ios_safari_older_than_ios' END r5,
  CASE WHEN NOT declbot AND chv IS NOT NULL AND andv IS NOT NULL AND ((andv <= 4 AND chv > 81) OR (andv = 5 AND chv > 95) OR (andv = 6 AND chv > 106) OR (andv = 7 AND chv > 119) OR (andv IN (8,9) AND chv > 138)) THEN 'V5_chromium_too_new_for_android' END r6,
  CASE WHEN declbot AND plat <> 'oth' THEN 'B0_declared_bot_browser_ua' END r7
  FROM e),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM fl GROUP BY 1,2),
x AS (SELECT pk, plat, high, rule FROM fl UNPIVOT (rule FOR c IN (r1,r2,r3,r4,r5,r6,r7))),
rk AS (SELECT x.rule, x.plat, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.pk=x.pk AND kb.plat=x.plat GROUP BY 1,2,3),
agg AS (SELECT rule, plat, SUM(n) AS n, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rule||' '||plat||' n'||n||' keys'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rule, plat) AS result FROM agg
