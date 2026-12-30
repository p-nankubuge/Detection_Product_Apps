-- q18: V8 x full-size available screen (FS) x low fingerprint variety (LOWVAR), all keys, desktop only
-- 1/32 sample, 12 Nov and 3 Dec. FS = screen 'avail' part equals 'full' part. LOWVAR = within (day, key, exact UA) group of >= 30 sampled sessions, distinct device_params+screen / sessions <= 0.25.
-- Lift = High rate vs the key's desktop High rate; up = keys with >= 30 hits whose High rate >= 1.5x the key's.
-- Read-only. Run in Superset SQL Lab (database 14, Snowflake). Result in raw/q18_v8_fullscreen_combo_all_keys_result.txt

WITH s AS (
  SELECT p.session AS sid, IFF(p.session_ts < '2026-12-01','1Nov','2Dec') AS win, p.public_key AS pk,
    p.latest_risk_band = 'High' AS high, p.sessions_verified > 0 AS ver, p.ua_at_session_created AS ua,
    SPLIT_PART(p.di_highest_signature_at_session_created,'||',3) AS scr, SPLIT_PART(p.di_highest_signature_at_session_created,'||',4) AS dp
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)), 32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND ((p.session_last_timestamp >= '2026-11-12' AND p.session_last_timestamp < '2026-11-13 06:00:00' AND p.session_ts >= '2026-11-12' AND p.session_ts < '2026-11-13')
      OR (p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'))
    AND REGEXP_LIKE(p.ua_at_session_created,'.*(Windows NT|Macintosh|X11|CrOS).*') AND NOT REGEXP_LIKE(p.ua_at_session_created,'.*(Android|iPhone|iPad|iPod|Mobile).*')),
kb AS (SELECT win, pk, COUNT_IF(high)/COUNT(*) AS hr FROM s GROUP BY 1,2),
e AS (SELECT s.*, REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj,
    REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS plain,
    scr LIKE '%::%' AND SPLIT_PART(scr,'::',1) = SPLIT_PART(scr,'::',2) AS fs,
    COUNT(DISTINCT dp||scr) OVER (PARTITION BY win, pk, ua) / COUNT(*) OVER (PARTITION BY win, pk, ua) AS varr,
    COUNT(*) OVER (PARTITION BY win, pk, ua) AS gn FROM s),
f AS (SELECT e.*, plain AND cmaj >= 110 AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0') AS v8,
    gn >= 30 AND varr <= 0.25 AS lowvar FROM e),
x AS (SELECT win, pk, high, ver, c.value::STRING AS combo FROM f, LATERAL FLATTEN(input => ARRAY_CONSTRUCT_COMPACT(
    'ALLDESK', IFF(fs,'FS',NULL), IFF(fs AND NOT v8,'FS_notV8',NULL), IFF(v8 AND NOT fs,'V8_notFS',NULL), IFF(v8 AND fs,'V8+FS',NULL), IFF(v8 AND fs AND lowvar,'V8+FS+LOWVAR',NULL), IFF(v8 AND fs AND NOT lowvar,'V8+FS_notLOWVAR',NULL), IFF(v8 AND lowvar AND NOT fs,'V8+LOWVAR_notFS',NULL))) c),
rk AS (SELECT x.win, x.combo, x.pk, COUNT(*) AS n, COUNT_IF(x.high) AS hi, COUNT_IF(x.ver) AS vr, MAX(kb.hr) AS hr FROM x JOIN kb ON kb.win=x.win AND kb.pk=x.pk GROUP BY 1,2,3),
agg AS (SELECT combo, win, SUM(n) AS n, COUNT(*) AS keys, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup,
    ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp, ROUND(100*SUM(vr)/SUM(n)) AS vp FROM rk GROUP BY 1,2),
topk AS (SELECT 'K' AS sec, LPAD(n::STRING,7,'0') AS o, 'K V8+FS Dec key '||LEFT(pk,8)||' n'||n||' H'||ROUND(100*hi/n)||'% keyH'||ROUND(100*hr)||'% ver'||ROUND(100*vr/n)||'%' AS t
  FROM rk WHERE combo='V8+FS' AND win='2Dec' QUALIFY ROW_NUMBER() OVER (ORDER BY n DESC) <= 10),
topfs AS (SELECT 'L' AS sec, LPAD(n::STRING,7,'0') AS o, 'L FS_notV8 Dec key '||LEFT(pk,8)||' n'||n||' H'||ROUND(100*hi/n)||'% keyH'||ROUND(100*hr)||'% ver'||ROUND(100*vr/n)||'%' AS t
  FROM rk WHERE combo='FS_notV8' AND win='2Dec' QUALIFY ROW_NUMBER() OVER (ORDER BY n DESC) <= 8),
rs AS (SELECT 'A' AS sec, combo||win AS o, combo||' '||win||' n'||n||' keys'||keys||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp||'% ver'||vp||'%' AS t FROM agg
  UNION ALL SELECT * FROM topk UNION ALL SELECT * FROM topfs)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o) AS result FROM rs
