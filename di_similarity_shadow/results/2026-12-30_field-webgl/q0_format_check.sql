-- q0_format_check: Format check: does every WebGL block have 7 parts? 1/1024 sample, 3 Dec 2026. Per-OS examples.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key excluded, DI-signature sessions only.
WITH s AS (SELECT p.os_at_session_created AS os, SPLIT_PART(p.di_highest_signature_at_session_created,'||',6) AS gl
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),1024) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
r AS (SELECT 'P' AS sec, ARRAY_SIZE(SPLIT(gl,'::'))::STRING AS o, 'parts='||ARRAY_SIZE(SPLIT(gl,'::'))||' n'||COUNT(*) AS t FROM s GROUP BY ARRAY_SIZE(SPLIT(gl,'::'))
  UNION ALL SELECT 'X', os, os||' | '||ANY_VALUE(gl) FROM s GROUP BY os QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 6)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY sec, o) AS result FROM r
