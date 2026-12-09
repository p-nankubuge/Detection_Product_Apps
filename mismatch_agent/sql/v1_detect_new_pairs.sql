-- STEP 2 · PERCEPTION + DETECTION in one pass (the data is too big to ship out, so the comparison runs in Snowflake).
-- Params: {key} {ts_from} {ts_to} {sample_pct} {min_share} {min_n} {min_lift}
-- For every hour in [ts_from, ts_to) and every "claimed vs real" pair value:
--   n      = sessions with that pair this hour (sampled)
--   base   = average sessions/hour with that pair over the 7 days before that day (sampled)
--   share  = n / all sessions on the key this hour
-- Alert when the pair is a big share of the hour (>= min_share), big enough (>= min_n sampled sessions),
-- and at least min_lift times its baseline (a "was ~0, now large" jump).
WITH s AS (
  SELECT DATE_TRUNC('hour', SESSION_TS) AS hh,
         CASE WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE '%firefox%' THEN 'firefox'
              WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%safari%', '%ios%') THEN 'webkit'
              WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%chrom%', '%edge%', '%opera%', '%samsung%', '%brave%', '%yandex%') THEN 'chromium'
              ELSE 'other' END AS fam,
         CASE WHEN OS_AT_SESSION_CREATED ILIKE 'windows%' THEN 'windows' WHEN OS_AT_SESSION_CREATED ILIKE ANY ('mac%', 'os x%') THEN 'mac'
              WHEN OS_AT_SESSION_CREATED ILIKE 'android%' THEN 'android' WHEN OS_AT_SESSION_CREATED ILIKE 'ios%' THEN 'ios'
              WHEN OS_AT_SESSION_CREATED ILIKE ANY ('linux%', 'ubuntu%', 'chrome os%') THEN 'linux' ELSE 'other' END AS os,
         COALESCE(WEBGL_UNMASKED_RENDERER_AT_SESSION_CREATED, WEBGL_RENDERER_AT_SESSION_CREATED, '') AS rend,
         COALESCE(SPLIT_PART(CDN__JA4_HASH_AT_SESSION_CREATED, '_', 2), 'none') AS cipher,
         IFF(COALESCE(LATEST_HTTP_ACCEPT_LANGUAGE, '') = '', 'no-al', 'al') AS al,
         LEFT(MD5(COALESCE(CDN__HEADER_ORDER_AT_SESSION_CREATED, '')), 6) AS hord,
         CASE WHEN LATEST_TIMEZONE IS NULL OR CDN__TIMEZONE_AT_SESSION_CREATED IS NULL THEN 'tz-unknown'
              WHEN LOWER(SPLIT_PART(LATEST_TIMEZONE, '/', 1)) <> LOWER(SPLIT_PART(CDN__TIMEZONE_AT_SESSION_CREATED, '/', 1)) THEN 'tz-mismatch'
              ELSE 'tz-ok' END AS tz,
         COALESCE(SESSIONS_VERIFIED, 0) > 0 AS ver
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY SAMPLE BLOCK ({sample_pct})
  WHERE SESSION_TS >= DATEADD('day', -7, '{ts_from}'::TIMESTAMP_NTZ) AND SESSION_TS < '{ts_to}' AND PUBLIC_KEY = '{key}'
),
p AS (
  SELECT hh, 'ua_tls' AS t, fam || '/' || cipher AS v, ver FROM s
  UNION ALL SELECT hh, 'os_gpu', os || '/' || CASE WHEN rend = '' THEN 'none' WHEN rend ILIKE '%direct3d%' THEN 'direct3d'
         WHEN rend ILIKE '%apple%' THEN 'apple' WHEN rend ILIKE ANY ('%adreno%', '%mali%', '%powervr%') THEN 'mobile-gpu'
         WHEN rend ILIKE ANY ('%swiftshader%', '%llvmpipe%', '%basic render%') THEN 'software' ELSE 'other' END, ver FROM s
  UNION ALL SELECT hh, 'br_hdr', fam || '/' || al || '/' || hord, ver FROM s
  UNION ALL SELECT hh, 'tz', fam || '/' || tz, ver FROM s
),
hourly AS (SELECT hh, t, v, COUNT(*) AS n, COUNT_IF(ver) AS nv FROM p GROUP BY 1, 2, 3),
daily AS (SELECT hh::DATE AS d, t, v, SUM(n) AS n FROM hourly GROUP BY 1, 2, 3),
tot AS (SELECT hh, COUNT(*) AS k FROM s GROUP BY 1),
scored AS (
  SELECT h.hh, h.t, h.v, h.n, h.nv, t.k, COALESCE(SUM(d.n), 0) / 168.0 AS base
  FROM hourly h JOIN tot t ON t.hh = h.hh
  LEFT JOIN daily d ON d.t = h.t AND d.v = h.v AND d.d >= DATEADD('day', -7, h.hh::DATE) AND d.d < h.hh::DATE
  WHERE h.hh >= '{ts_from}' AND h.n >= {min_n} AND h.n / t.k >= {min_share}
  GROUP BY 1, 2, 3, 4, 5, 6
)
SELECT COUNT(*) AS alerts,
       LISTAGG(TO_CHAR(hh, 'MM-DD HH24') || '|' || t || '|' || v || '|' || n || '|' || nv || '|' || k || '|' || ROUND(base, 1), ';')
         WITHIN GROUP (ORDER BY hh, t, n DESC) AS packed
FROM scored WHERE n >= {min_lift} * GREATEST(base, 1)
