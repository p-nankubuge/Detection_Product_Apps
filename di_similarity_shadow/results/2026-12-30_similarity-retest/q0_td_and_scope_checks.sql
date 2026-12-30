-- Q0a (Snowflake, database_id 14): Blizzard account dictionary scope. Keys seen on account 21280 or matched against dictionary '21280',
-- session_setup events 5 Nov 2026 00:00-06:00 UTC. Result: CF5C61EE-F062-45DF-A32F-E9398E2B4E0D (135,701 events), 9C3260E3-AD4C-6719-E0A9-56D21BFB0BCD
-- (95,879), E8A75615-1CBA-5DFF-8032-D16BCF234E10 (ROW Registration K2, 35,913) on '21280'; 72C54F0A-C973-4C35-BDD4-FBA760A33326 (18) on
-- 'gaming_and_media' (not used: matched against a vertical, not the account dictionary; 56 Dict 63 sessions in the week). Account name
-- 'Blizzard Entertainment Inc.'. Key names other than ROW Registration K2 were not looked up.
SELECT public_key, di_dictionary_used, MAX(dict_keys_account_name) an, COUNT(*) n FROM ARK_PROD.events.vw_events
WHERE timestamp >= '2026-11-05 00:00:00' AND timestamp < '2026-11-05 06:00:00' AND location='session_setup'
  AND (account_id::TEXT = '21280' OR di_dictionary_used = '21280') GROUP BY 1,2 ORDER BY n DESC;

-- Q0b: Blizzard whitelist size, sessions created 2 Nov 00:00 -> 9 Nov 00:00 UTC (n = all sessions, n63 = Dict 63, sig63 = distinct Dict 63 signatures):
-- E8A75615 677,627 / 231,816 / 15,513; CF5C61EE 2,074,185 / 607,569 / 13,752; 9C3260E3 1,883,157 / 623,255 / 18,815; 72C54F0A 273 / 56 / 32.
SELECT public_key, COUNT(*) n, COUNT_IF(di_dictionary_num_matched_at_session_created=63) n63,
  COUNT(DISTINCT IFF(di_dictionary_num_matched_at_session_created=63, di_highest_signature_at_session_created, NULL)) sig63
FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
WHERE public_key IN ('CF5C61EE-F062-45DF-A32F-E9398E2B4E0D','9C3260E3-AD4C-6719-E0A9-56D21BFB0BCD','E8A75615-1CBA-5DFF-8032-D16BCF234E10','72C54F0A-C973-4C35-BDD4-FBA760A33326')
  AND session_last_timestamp >= '2026-11-02 00:00:00' AND session_last_timestamp < '2026-11-09 06:00:00'
  AND session_ts >= '2026-11-02 00:00:00' AND session_ts < '2026-11-09 00:00:00' GROUP BY 1;

-- Q0c: truth data in Snowflake (ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY, same columns as Athena starfleet_production.truth_data_history).
-- One label per session (latest ingest), all November + December ingest partitions. Result by session-create day (labels / Legit / Nonlegit /
-- conflicting labels / verified): Figma 6 Nov 1,823 / 1,185 / 638 / 0 / 1,823; Figma 13 Nov 1,583 / 916 / 667 / 0 / 1,582;
-- Blizzard 9 Nov 3,716 / 0 / 3,716 / 0 / 3,716. (The main queries count 1,585 / 918 / 667 for Figma 13 Nov with the day >= 13 partition
-- filter and the label's own create timestamp; the 2-label difference comes from how the day is assigned here (the session's earliest
-- create timestamp across label rows); not investigated further.)
WITH t AS (SELECT public_key, arkose_session_id s, MAX_BY(is_legit_value, ingest_timestamp) lv, COUNT(DISTINCT is_legit_value) nl,
  MIN(session_create_timestamp) ct, MAX(is_verified) v FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE public_key IN ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA','E8A75615-1CBA-5DFF-8032-D16BCF234E10') AND year=2026 AND month IN (11,12)
    AND session_create_timestamp >= '2026-11-06' AND session_create_timestamp < '2026-11-14' GROUP BY 1,2)
SELECT LEFT(public_key,4) k, TO_CHAR(ct,'MM-DD') d, COUNT(*) n, COUNT_IF(lv=1) L, COUNT_IF(lv=0) N, COUNT_IF(nl>1) conflict, COUNT_IF(v=1) ver
FROM t GROUP BY 1,2 ORDER BY 1,2;

-- Q0d (Athena, database_id 2): the same count in Athena, as the brief asked. FAILED on 30 Dec 2026:
-- "INVALID_VIEW: Failed analyzing stored view 'awsdatacatalog.starfleet_production.truth_data_history': Table
--  'awsdatacatalog.starfleet_transient.prod_picard_truth_data_session_summary_1798584250' does not exist". So Athena could not be
-- cross-checked; the Snowflake table was used instead (all labels matched a session on the full session ID, see the main results).
WITH t AS (SELECT public_key, arkose_session_id s, max_by(is_legit_value, ingest_timestamp) lv, min(session_create_timestamp) ct
  FROM starfleet_production.truth_data_history WHERE public_key IN ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA','E8A75615-1CBA-5DFF-8032-D16BCF234E10')
    AND year = 2026 AND month IN (11,12) AND session_create_timestamp >= TIMESTAMP '2026-11-06 00:00:00'
    AND session_create_timestamp < TIMESTAMP '2026-11-14 00:00:00' GROUP BY 1,2)
SELECT substr(public_key,1,4) k, date_format(ct,'%m-%d') d, count(*) n, count_if(lv=1) l, count_if(lv=0) nl FROM t GROUP BY 1,2 ORDER BY 1,2;
