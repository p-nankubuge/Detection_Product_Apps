-- STEP 2 (all keys) · same checks as 03_detect_mismatch.sql, run across many keys at once, one row per alert.
-- Params: {keys} = comma-separated quoted public keys; {ts_from} {ts_to} {sample_pct} {min_share} {min_n} {min_lift}
-- (original 03 header follows)
-- STEP 2 (v2) · Only IMPOSSIBLE pairs, then "was ~0, now big".
-- v1 alerted on anything new (browser updates, new header orders) -> 83 alerts in a quiet 3 days.
-- v2 first decides, per session, whether what the browser CLAIMS contradicts what the connection SHOWS:
--   ua_tls  : claimed browser family != the family that TLS cipher belongs to across ALL production keys (>= 75% one family);
--             iOS is skipped (all iOS browsers run on WebKit). v2 used 90% and missed 8daaf (82% Chromium, 8% Firefox).
--   os_gpu  : WebGL GPU impossible for the claimed OS (Direct3D off Windows, Apple GPU on Windows/Android, phone GPU on desktop),
--             or a software renderer
--   headers : a real browser that sends no Accept-Language (CT-before-CL removed 2026-12-10: normal for 99% of Firefox, 97% of Safari)
--   tz      : browser timezone region != IP timezone region
-- (03 params: key replaced by keys)
WITH cipher_raw AS (   -- what each TLS cipher normally claims to be, across all production keys (2h, before the baseline)
  SELECT cipher, MAX_BY(fam, n) AS tls_fam, MAX(n) / SUM(n) AS fam_share FROM (
    SELECT SPLIT_PART(CDN__JA4_HASH_AT_SESSION_CREATED, '_', 2) AS cipher,
           CASE WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE '%firefox%' THEN 'firefox'
                WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%safari%', '%ios%') THEN 'webkit'
                WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%chrom%', '%edge%', '%opera%', '%samsung%', '%brave%', '%yandex%') THEN 'chromium'
                ELSE 'other' END AS fam, COUNT(*) AS n, COUNT(DISTINCT PUBLIC_KEY) AS nk
    FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY SAMPLE BLOCK (1) SEED (7)
    WHERE SESSION_TS >= DATEADD('day', -8, '{ts_from}'::TIMESTAMP_NTZ) AND SESSION_TS < DATEADD('hour', -190, '{ts_from}'::TIMESTAMP_NTZ)
      AND PUBLIC_KEY_CATEGORY = 'Production' AND CDN__JA4_HASH_AT_SESSION_CREATED IS NOT NULL
    GROUP BY 1, 2) GROUP BY cipher HAVING SUM(n) >= 50 AND MAX(nk) >= 5   -- one attacked key cannot teach it a cipher
),
-- Known browser TLS stacks are pinned: on 2026-12-10 the 2h slice learned Firefox's 5b57614c22b0 as 'chromium'
-- because 671 of 674 such sessions were the Uber attack itself.
pinned AS (SELECT column1 AS cipher, column2 AS tls_fam FROM VALUES ('8daaf6152771', 'chromium'), ('55b375c5d22e', 'chromium'),
  ('a09f3c656075', 'webkit'), ('5b57614c22b0', 'firefox')),
cipher_norm AS (SELECT cipher, tls_fam, 1.0 AS fam_share FROM pinned
  UNION ALL SELECT cipher, tls_fam, fam_share FROM cipher_raw WHERE cipher NOT IN (SELECT cipher FROM pinned)),
s AS (
  SELECT PUBLIC_KEY AS pk, DATE_TRUNC('hour', SESSION_TS) AS hh,
         CASE WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE '%firefox%' THEN 'firefox'
              WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%safari%', '%ios%') THEN 'webkit'
              WHEN BROWSER_NAME_AT_SESSION_CREATED ILIKE ANY ('%chrom%', '%edge%', '%opera%', '%samsung%', '%brave%', '%yandex%') THEN 'chromium'
              ELSE 'other' END AS fam,
         CASE WHEN OS_AT_SESSION_CREATED ILIKE 'windows%' THEN 'windows' WHEN OS_AT_SESSION_CREATED ILIKE ANY ('mac%', 'os x%') THEN 'mac'
              WHEN OS_AT_SESSION_CREATED ILIKE 'android%' THEN 'android' WHEN OS_AT_SESSION_CREATED ILIKE 'ios%' THEN 'ios'
              WHEN OS_AT_SESSION_CREATED ILIKE ANY ('linux%', 'ubuntu%', 'chrome os%') THEN 'linux' ELSE 'other' END AS os,
         COALESCE(WEBGL_UNMASKED_RENDERER_AT_SESSION_CREATED, WEBGL_RENDERER_AT_SESSION_CREATED, '') AS rend,
         SPLIT_PART(CDN__JA4_HASH_AT_SESSION_CREATED, '_', 2) AS cipher,
         COALESCE(LATEST_HTTP_ACCEPT_LANGUAGE, '') = '' AS no_al,
         LATEST_TIMEZONE IS NOT NULL AND CDN__TIMEZONE_AT_SESSION_CREATED IS NOT NULL
           AND LOWER(SPLIT_PART(LATEST_TIMEZONE, '/', 1)) <> LOWER(SPLIT_PART(CDN__TIMEZONE_AT_SESSION_CREATED, '/', 1)) AS tz_mis,
         COALESCE(SESSIONS_VERIFIED, 0) > 0 AS ver
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY SAMPLE BLOCK ({sample_pct}) SEED (7)
  WHERE SESSION_TS >= DATEADD('day', -7, '{ts_from}'::TIMESTAMP_NTZ) AND SESSION_TS < '{ts_to}' AND PUBLIC_KEY IN ({keys})
),
p AS (
  SELECT s.pk, s.hh, 'ua_tls' AS t, s.fam || ' UA on ' || g.tls_fam || ' TLS (' || s.cipher || ')' AS v, s.ver
  FROM s JOIN cipher_norm g ON g.cipher = s.cipher
  WHERE s.fam IN ('chromium', 'firefox', 'webkit') AND g.tls_fam IN ('chromium', 'firefox', 'webkit') AND s.fam <> g.tls_fam AND g.fam_share >= 0.75
    AND s.os <> 'ios'   -- every iOS browser must use Safari's engine, so Chrome/Firefox on iOS with WebKit TLS is normal
  UNION ALL
  SELECT pk, hh, 'os_gpu', os || ' UA with ' || CASE WHEN rend ILIKE ANY ('%swiftshader%', '%llvmpipe%', '%basic render%') THEN 'software renderer'
         WHEN rend ILIKE '%direct3d%' THEN 'Direct3D' WHEN rend ILIKE '%apple%' THEN 'Apple GPU'
         WHEN rend ILIKE ANY ('%adreno%', '%mali%', '%powervr%') THEN 'phone GPU' ELSE 'software renderer' END, ver FROM s
  WHERE (rend ILIKE '%direct3d%' AND os IN ('linux', 'mac', 'android', 'ios'))
     OR (rend ILIKE '%apple%' AND os IN ('windows', 'android'))
     OR (rend ILIKE ANY ('%adreno%', '%mali%', '%powervr%') AND os IN ('windows', 'mac'))
     OR rend ILIKE ANY ('%swiftshader%', '%llvmpipe%', '%basic render%')
  UNION ALL SELECT pk, hh, 'headers', fam || ' with no Accept-Language', ver FROM s WHERE no_al AND fam <> 'other'
  UNION ALL SELECT pk, hh, 'tz', fam || ' timezone != IP timezone', ver FROM s WHERE tz_mis
),
hourly AS (SELECT pk, hh, t, v, COUNT(*) AS n, COUNT_IF(ver) AS nv FROM p GROUP BY 1, 2, 3, 4),
daily AS (SELECT pk, hh::DATE AS d, t, v, SUM(n) AS n FROM hourly GROUP BY 1, 2, 3, 4),
tot AS (SELECT pk, hh, COUNT(*) AS k FROM s GROUP BY 1, 2),
scored AS (
  SELECT h.pk, h.hh, h.t, h.v, h.n, h.nv, t.k, COALESCE(SUM(d.n), 0) / 168.0 AS base
  FROM hourly h JOIN tot t ON t.pk = h.pk AND t.hh = h.hh
  LEFT JOIN daily d ON d.pk = h.pk AND d.t = h.t AND d.v = h.v AND d.d >= DATEADD('day', -7, h.hh::DATE) AND d.d < h.hh::DATE
  WHERE h.hh >= '{ts_from}' AND h.n >= {min_n} AND h.n / t.k >= {min_share}
  GROUP BY 1, 2, 3, 4, 5, 6, 7
)
SELECT pk, COUNT(*) AS alerts,
       LISTAGG(TO_CHAR(hh, 'MM-DD HH24') || '|' || t || '|' || v || '|' || n || '|' || nv || '|' || k || '|' || ROUND(base, 1), ';')
         WITHIN GROUP (ORDER BY hh, t, n DESC) AS packed
FROM scored WHERE n >= {min_lift} * GREATEST(base, 1)
GROUP BY pk ORDER BY alerts DESC
