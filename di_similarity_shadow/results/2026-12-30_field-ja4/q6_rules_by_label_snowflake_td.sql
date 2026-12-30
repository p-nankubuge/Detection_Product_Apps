-- JA4 field rules J1-J9 (+ Jx other ALPN) vs truth data, joined INSIDE Snowflake (ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY; no session IDs leave Snowflake).
-- Snowflake (database_id 14). Figma Registration K2 (A207F8A1-...) sessions created 6 and 13 Nov 2026; Blizzard ROW Registration K2 (E8A75615-...) 9-11 Nov 2026 (UTC days).
-- Labels: latest label per session (MAX_BY ingest_timestamp), partitions year 2026, month 11-12; session_create_timestamp on the same UTC day as the session.
-- Rule definitions identical to q5 / _scripts/gen_main.py. J8 / J9 reference: all keys except synthetics, proxy keys, Arkose internal test keys and
-- Pinterest proxy keys, 1-in-64 sample by HASH(session): k7 = distinct keys with the whole JA4 in the 7 days before the target day; kd / nd = keys / sampled sessions that day.
-- Output G rows: key|day|code (J1..J9,Jx)|label (L / N / -)|sessions|High|verified|challenged|challenged-not-solved|verify attempted
WITH tg AS (SELECT column1::DATE AS t FROM VALUES ('2026-11-06'),('2026-11-09'),('2026-11-10'),('2026-11-11'),('2026-11-13')),
ref AS (
  SELECT TO_DATE(session_ts) AS d, cdn__ja4_hash_at_session_created AS j, public_key AS pk, COUNT(*) AS n
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-10-30 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND session_ts >= '2026-10-30 00:00:00' AND session_ts < '2026-11-14 00:00:00'
    AND public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C','B34FF33B-F8BD-4FE7-9F09-14F37F4FB804','282E022B-7C4D-4F83-8ABF-E8870003717B','F75933C8-8431-44C7-B6BB-4631062FB963','D550001E-0EC5-4EE5-8D53-3161298D1DFA','BE8E67A7-D570-4317-8017-E6F3EB022300','75F2F4FE-87CB-4626-B36B-7754FBE3F9E6','7AF91771-1D6C-44B0-8606-0187DF352B42','08E79816-973D-4A37-9982-14F296D3C65E','F5675B21-025B-4843-983C-38D86DEB394B','F7C0768A-A5B0-422A-BC5F-5912456296EE')
    AND NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') IS NOT NULL
    AND MOD(ABS(HASH(session)), 64) = 0
  GROUP BY 1,2,3),
k7 AS (SELECT tg.t, j, COUNT(DISTINCT pk) AS k7 FROM tg JOIN ref ON ref.d >= DATEADD(day,-7,tg.t) AND ref.d < tg.t GROUP BY 1,2),
kd AS (SELECT d AS t, j, COUNT(DISTINCT pk) AS kd, SUM(n) AS nd FROM ref WHERE d IN (SELECT t FROM tg) GROUP BY 1,2),
td AS (
  SELECT arkose_session_id AS session, MAX_BY(is_legit_value, ingest_timestamp) AS lv
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE public_key IN ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA','E8A75615-1CBA-5DFF-8032-D16BCF234E10')
    AND year = 2026 AND month IN (11, 12)
    AND session_create_timestamp >= '2026-11-06 00:00:00' AND session_create_timestamp < '2026-11-14 00:00:00'
  GROUP BY 1),
s0 AS (
  SELECT IFF(public_key LIKE 'A207%','Figma','Blizzard') AS k, session, TO_DATE(session_ts) AS t, NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') AS j,
         latest_risk_band AS risk, (sessions_verified > 0) AS ver, (was_challenged > 0) AS ch, COALESCE(sessions_solved > 0, FALSE) AS solved,
         (sessions_verify_attempted > 0) AS va
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-11-06 00:00:00' AND session_last_timestamp < '2026-11-14 06:00:00'
    AND ((public_key = 'A207F8A1-ED09-4325-ACE6-C8E26A458FBA' AND TO_DATE(session_ts) IN ('2026-11-06','2026-11-13'))
      OR (public_key = 'E8A75615-1CBA-5DFF-8032-D16BCF234E10' AND session_ts >= '2026-11-09 00:00:00' AND session_ts < '2026-11-12 00:00:00'))),
s AS (
  SELECT s0.*, CASE td.lv WHEN 1 THEN 'L' WHEN 0 THEN 'N' ELSE '-' END AS lb, SPLIT_PART(s0.j,'_',1) AS a,
    COALESCE(k7.k7,0) AS k7, COALESCE(kd.kd,0) AS kd, COALESCE(kd.nd,0) AS nd
  FROM s0 LEFT JOIN td ON td.session = s0.session
  LEFT JOIN k7 ON k7.t = s0.t AND k7.j = s0.j LEFT JOIN kd ON kd.t = s0.t AND kd.j = s0.j),
c AS (
  SELECT *, SUBSTR(a,1,1) AS tr, SUBSTR(a,2,2) AS tls, SUBSTR(a,4,1) AS sni, TRY_TO_NUMBER(SUBSTR(a,5,2)) AS nc,
         TRY_TO_NUMBER(SUBSTR(a,7,2)) AS ne, SUBSTR(a,9,2) AS alpn,
         (j IS NOT NULL AND NOT REGEXP_LIKE(j, '[tqd](13|12|11|10|s3|s2|d1|d2|d3)[di][0-9]{4}[0-9a-z]{2}_[0-9a-f]{12}_[0-9a-f]{12}')) AS j1
  FROM s),
f AS (
  SELECT *,
    IFF(j1,1,0)
    ||IFF(j IS NULL,1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND tls IN ('10','11','s3','s2'),1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND sni = 'i',1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND alpn = '00',1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND alpn = 'h1',1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND ((tr = 't' AND (nc NOT BETWEEN 10 AND 87 OR ne NOT BETWEEN 6 AND 19))
                                        OR (tr = 'q' AND (nc <> 3 OR ne NOT BETWEEN 10 AND 15))),1,0)
    ||IFF(j IS NOT NULL AND k7 < 20,1,0)
    ||IFF(j IS NOT NULL AND kd <= 5 AND nd >= 50,1,0)
    ||IFF(NOT j1 AND j IS NOT NULL AND alpn NOT IN ('h1','h2','h3','00'),1,0) AS code
  FROM c)
SELECT k||'|'||t||'|'||code||'|'||lb||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(ver)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT solved)||'|'||COUNT_IF(va) AS r
FROM f GROUP BY k, t, code, lb ORDER BY 1
