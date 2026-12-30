-- NOTE: label-in route template (labels passed as MD5 prefixes). The label-in run hit the response cap; the reverse route (gen_main.py mode X,
-- base64-packed prefixes joined locally in the scratchpad, raw/q5_*_label_join.txt) was used first, then superseded by q6 (labels joined inside
-- Snowflake from ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY). q6 numbers are the ones reported; q5 and q6 agree (e.g. Figma 6 Nov J5: 118 L / 4 N in both).
-- JA4 field rules J1-J9 vs truth data. Snowflake (database_id 14). Key A207F8A1-ED09-4325-ACE6-C8E26A458FBA, sessions created 2026-11-06 00:00:00 to 2026-11-07 00:00:00 (UTC).
-- Reference for J8 / J9 (all keys except synthetics, proxy keys, Arkose internal test keys and Pinterest proxy keys; 1-in-64 sample
-- by HASH(session)): k7 = distinct keys with the whole JA4 in the 7 days before each target day; kd / nd = distinct keys / sampled
-- sessions with it on the target day itself.
-- Labels: Athena truth_data_history labels, passed as the first 6 hex chars of MD5(session id) + L/N; a prefix shared by 2+ sessions
-- of the window is ambiguous and dropped (row M). M row: prefixes passed | checksum | matched | L | N | ambiguous | sessions | verified | High | top-JA4 share %.
-- G rows: day | flags J1..J9,Jx | label | sessions | High | verified | challenged | challenged-not-solved | verify attempted.
-- U rows: JA4 | flags | k7 | kd | nd | sessions | High | L | N for the largest flagged JA4s.
WITH lab AS (SELECT value AS h, 'N' AS l FROM TABLE(SPLIT_TO_TABLE('{NONLEGIT_PREFIXES}', ','))
  UNION ALL SELECT value, 'L' FROM TABLE(SPLIT_TO_TABLE('{LEGIT_PREFIXES}', ','))),
tg AS (SELECT column1::DATE AS t FROM VALUES ('2026-11-06')),
ref AS (
  SELECT TO_DATE(session_ts) AS d, cdn__ja4_hash_at_session_created AS j, public_key AS pk, COUNT(*) AS n
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE session_last_timestamp >= '2026-10-30 00:00:00' AND session_last_timestamp < '2026-11-07 06:00:00'
    AND session_ts >= '2026-10-30 00:00:00' AND session_ts < '2026-11-07 00:00:00'
    AND public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C','B34FF33B-F8BD-4FE7-9F09-14F37F4FB804','282E022B-7C4D-4F83-8ABF-E8870003717B','F75933C8-8431-44C7-B6BB-4631062FB963','D550001E-0EC5-4EE5-8D53-3161298D1DFA','BE8E67A7-D570-4317-8017-E6F3EB022300','75F2F4FE-87CB-4626-B36B-7754FBE3F9E6','7AF91771-1D6C-44B0-8606-0187DF352B42','08E79816-973D-4A37-9982-14F296D3C65E','F5675B21-025B-4843-983C-38D86DEB394B','F7C0768A-A5B0-422A-BC5F-5912456296EE')
    AND NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') IS NOT NULL
    AND MOD(ABS(HASH(session)), 64) = 0
  GROUP BY 1,2,3),
k7 AS (SELECT tg.t, j, COUNT(DISTINCT pk) AS k7 FROM tg JOIN ref ON ref.d >= DATEADD(day,-7,tg.t) AND ref.d < tg.t GROUP BY 1,2),
kd AS (SELECT d AS t, j, COUNT(DISTINCT pk) AS kd, SUM(n) AS nd FROM ref WHERE d IN (SELECT t FROM tg) GROUP BY 1,2),
s0 AS (
  SELECT session, TO_DATE(session_ts) AS t, LEFT(MD5(session),6) AS h, NULLIF(TRIM(cdn__ja4_hash_at_session_created),'') AS j,
         latest_risk_band AS risk, (sessions_verified > 0) AS ver, (was_challenged > 0) AS ch, COALESCE(sessions_solved > 0, FALSE) AS solved,
         (sessions_verify_attempted > 0) AS va
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE public_key = 'A207F8A1-ED09-4325-ACE6-C8E26A458FBA'
    AND session_last_timestamp >= '2026-11-06 00:00:00' AND session_last_timestamp < '2026-11-07 06:00:00'
    AND session_ts >= '2026-11-06 00:00:00' AND session_ts < '2026-11-07 00:00:00'),
hc AS (SELECT h, COUNT(*) AS c FROM s0 GROUP BY 1),
s AS (
  SELECT s0.*, IFF(hc.c > 1 AND lab.l IS NOT NULL, 'A', COALESCE(lab.l, '-')) AS lb, SPLIT_PART(s0.j,'_',1) AS a,
    COALESCE(k7.k7,0) AS k7, COALESCE(kd.kd,0) AS kd, COALESCE(kd.nd,0) AS nd
  FROM s0 JOIN hc ON hc.h = s0.h LEFT JOIN lab ON lab.h = s0.h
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
SELECT 'M' AS tt, (SELECT COUNT(*)||'|'||SUM(TRY_TO_NUMBER(h,'XXXXXX')) FROM lab)||'|'||COUNT_IF(lb IN ('L','N'))||'|'||COUNT_IF(lb='L')||'|'||COUNT_IF(lb='N')
   ||'|'||COUNT_IF(lb='A')||'|'||COUNT(*)||'|'||COUNT_IF(ver)||'|'||COUNT_IF(risk='High')
   ||'|'||(SELECT ROUND(100*MAX(cn)/SUM(cn),1) FROM (SELECT COUNT(*) cn FROM s0 GROUP BY j)) AS r FROM f
UNION ALL
SELECT 'G', t||'|'||code||'|'||lb||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(ver)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT solved)||'|'||COUNT_IF(va)
  FROM f GROUP BY t, code, lb
UNION ALL
SELECT 'U', COALESCE(j,'(missing)')||'|'||code||'|'||MAX(k7)||'|'||MAX(kd)||'|'||MAX(nd)||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(lb='L')||'|'||COUNT_IF(lb='N')
  FROM f WHERE code <> '0000000000' GROUP BY j, code QUALIFY ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) <= 30

