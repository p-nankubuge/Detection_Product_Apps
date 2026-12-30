-- Is the DI signature's UA part (part 5) the same as the full UA the browser sent? Sessions created 3 Dec 2026, all keys except the QA key, 1/32 sample.
WITH s AS (
 SELECT SPLIT_PART(di_highest_signature_at_session_created,'||',5) AS sua, ua_at_session_created AS fua, di_highest_signature_at_session_created AS sig
 FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
 WHERE session_last_timestamp >= '2026-12-03' AND session_last_timestamp < '2026-12-04 06:00:00' AND session_ts >= '2026-12-03' AND session_ts < '2026-12-04'
 AND MOD(ABS(HASH(session)),32)=0 AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16')
SELECT COUNT(*) n,
 SUM(IFF(sig IS NULL,1,0)) no_sig,
 SUM(IFF(sig IS NOT NULL AND (sua IS NULL OR sua=''),1,0)) sig_no_ua,
 SUM(IFF(sua=fua,1,0)) same,
 SUM(IFF(sua<>fua AND STARTSWITH(fua,sua),1,0)) truncated,
 SUM(IFF(sua<>fua AND NOT STARTSWITH(fua,sua),1,0)) differ,
 MAX(LENGTH(sua)) max_len,
 APPROX_PERCENTILE(LENGTH(sua),0.5) p50_len
FROM s;
