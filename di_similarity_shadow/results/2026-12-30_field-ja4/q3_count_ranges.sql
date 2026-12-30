-- Field 2: JA4. Step 1c: cipher-count and extension-count distribution, to derive J7's "real traffic" range.
-- All keys except synthetics, proxy keys (Payoneer x3, Bank of America dev B34FF33B / 282E022B), Arkose internal test keys
-- (Azure WAF synthetics F75933C8, Baseline Latency Test Keys x5) and Pinterest F5675B21 / F7C0768A (proxy re-terminates TLS, JA4s like t13d03..h3).
-- Sessions created 2026-11-13, 1-in-64 sample. "Normal-risk key" = key's own High % < 10% that day with >= 50 sampled sessions.
-- Output: dim (nc / ne) | transport:value | sampled sessions all keys | keys | High % | sessions on normal-risk keys | normal-risk keys
WITH s AS (
  SELECT public_key pk, SPLIT_PART(cdn__ja4_hash_at_session_created,'_',1) a, latest_risk_band r
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-13 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-11-13 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF',
      '7CC24C4A-611B-41C7-9808-B95722C7861C','B34FF33B-F8BD-4FE7-9F09-14F37F4FB804','282E022B-7C4D-4F83-8ABF-E8870003717B',
      'F75933C8-8431-44C7-B6BB-4631062FB963','D550001E-0EC5-4EE5-8D53-3161298D1DFA','BE8E67A7-D570-4317-8017-E6F3EB022300',
      '75F2F4FE-87CB-4626-B36B-7754FBE3F9E6','7AF91771-1D6C-44B0-8606-0187DF352B42','08E79816-973D-4A37-9982-14F296D3C65E',
      'F5675B21-025B-4843-983C-38D86DEB394B','F7C0768A-A5B0-422A-BC5F-5912456296EE')
    AND NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') IS NOT NULL
    AND MOD(ABS(HASH(session)), 64) = 0),
kr AS (SELECT pk, (COUNT(*) >= 50 AND COUNT_IF(r='High') < 0.1*COUNT(*)) nk FROM s GROUP BY 1),
x AS (SELECT s.*, kr.nk FROM s JOIN kr USING (pk))
SELECT dim, val, COUNT(*) n, COUNT(DISTINCT pk) keys, ROUND(100*COUNT_IF(r='High')/COUNT(*),1) high_pct,
       COUNT_IF(nk) n_normal, COUNT(DISTINCT IFF(nk, pk, NULL)) keys_normal
FROM (SELECT 'nc' dim, SUBSTR(a,1,1)||':'||SUBSTR(a,5,2) val, pk, r, nk FROM x
      UNION ALL SELECT 'ne', SUBSTR(a,1,1)||':'||SUBSTR(a,7,2), pk, r, nk FROM x)
GROUP BY 1,2 ORDER BY 1,2;
