-- STEP 4 · Profile one episode (the checks we ran by hand for Uber, Dec 10):
--   who (country / ASN / hosting / proxy / JA4), leak (transparent vs challenged, challenge pass rate),
--   coverage (top telltales on these sessions and how many of their sessions still verified),
--   history + FP (same predicate on the same key, per day over the prior 7 days and outside the episode window).
-- Params: {key} {ts_from} {ts_to} {pred} (SQL boolean over the base columns, aliased below)
WITH b AS (
  SELECT SESSION_TS ts, COUNTRY_AT_SESSION_CREATED c, CDN__ASN_AT_SESSION_CREATED asn,
         COALESCE(LATEST_IS_HOSTING_PROVIDER, FALSE) host, COALESCE(LATEST_IS_PROXY, FALSE) prox,
         CDN__JA4_HASH_AT_SESSION_CREATED ja4, TELLTALE_LIST_AT_SESSION_CREATED tl_a, TELLTALE_LIST_AT_GAME_VERIFY tl_b,
         COALESCE(SESSIONS_VERIFIED, 0) > 0 ver, COALESCE(SESSIONS_CHALLENGED, 0) > 0 ch,
         BROWSER_NAME_AT_SESSION_CREATED browser, OS_AT_SESSION_CREATED os,
         SPLIT_PART(CDN__JA4_HASH_AT_SESSION_CREATED, '_', 2) cipher,
         COALESCE(LATEST_HTTP_ACCEPT_LANGUAGE, '') = '' no_al,
         POSITION('content-type' IN LOWER(COALESCE(CDN__HEADER_ORDER_AT_SESSION_CREATED, ''))) BETWEEN 1 AND
           POSITION('content-length' IN LOWER(COALESCE(CDN__HEADER_ORDER_AT_SESSION_CREATED, ''))) - 1 ct_first,
         COALESCE(WEBGL_UNMASKED_RENDERER_AT_SESSION_CREATED, WEBGL_RENDERER_AT_SESSION_CREATED, '') rend
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY SAMPLE BLOCK (1) SEED (7)
  WHERE PUBLIC_KEY = '{key}' AND SESSION_TS >= DATEADD('day', -7, '{ts_from}'::TIMESTAMP_NTZ) AND SESSION_TS < '{ts_to}'
),
m AS (SELECT SEQ8() id, * FROM b WHERE ({pred})),
e AS (SELECT * FROM m WHERE ts >= '{ts_from}'),
tt AS (SELECT id, f.value::STRING t, ver FROM e, LATERAL FLATTEN(input => e.tl_a) f
       UNION SELECT id, f.value::STRING, ver FROM e, LATERAL FLATTEN(input => e.tl_b) f),
top_c AS (SELECT LISTAGG(c || ':' || n, ',') WITHIN GROUP (ORDER BY n DESC) v FROM (SELECT c, COUNT(*) n FROM e GROUP BY 1 ORDER BY 2 DESC LIMIT 4)),
top_a AS (SELECT LISTAGG(asn || ':' || n, ',') WITHIN GROUP (ORDER BY n DESC) v FROM (SELECT asn, COUNT(*) n FROM e GROUP BY 1 ORDER BY 2 DESC LIMIT 4)),
top_j AS (SELECT LISTAGG(ja4 || ':' || n, ',') WITHIN GROUP (ORDER BY n DESC) v FROM (SELECT ja4, COUNT(*) n FROM e GROUP BY 1 ORDER BY 2 DESC LIMIT 3)),
top_t AS (SELECT LISTAGG(t || ':' || n || '/' || nv, ',') WITHIN GROUP (ORDER BY n DESC) v
          FROM (SELECT t, COUNT(DISTINCT id) n, COUNT_IF(ver) nv FROM tt WHERE t <> 'g-sdc-enable' GROUP BY 1 ORDER BY 2 DESC LIMIT 6)),
hist AS (SELECT LISTAGG(d || ':' || n || '/' || nv, ',') WITHIN GROUP (ORDER BY d) v
         FROM (SELECT TO_CHAR(ts, 'MM-DD') d, COUNT(*) n, COUNT_IF(ver) nv FROM m GROUP BY 1)),
keyday AS (SELECT COUNT(*) / 7.0 k FROM b WHERE ts < '{ts_from}')
SELECT (SELECT COUNT(*) FROM e) n, (SELECT COUNT_IF(ver) FROM e) nv, (SELECT COUNT_IF(ch) FROM e) nch,
       (SELECT COUNT_IF(ch AND ver) FROM e) ch_pass, (SELECT COUNT_IF(ver AND NOT ch) FROM e) ver_unchallenged,
       (SELECT COUNT_IF(host) FROM e) n_host, (SELECT COUNT_IF(prox) FROM e) n_proxy, (SELECT COUNT(DISTINCT asn) FROM e) n_asn,
       (SELECT COUNT(*) FROM e WHERE COALESCE(ARRAY_SIZE(tl_a), 0) + COALESCE(ARRAY_SIZE(tl_b), 0) <= 1) n_no_tt,
       (SELECT v FROM top_c) countries, (SELECT v FROM top_a) asns, (SELECT v FROM top_j) ja4s, (SELECT v FROM top_t) telltales,
       (SELECT COUNT(*) / 7.0 FROM m WHERE ts < '{ts_from}') prior_per_day, (SELECT COUNT_IF(ver) / 7.0 FROM m WHERE ts < '{ts_from}') prior_ver_per_day,
       (SELECT k FROM keyday) key_per_day, (SELECT v FROM hist) history
