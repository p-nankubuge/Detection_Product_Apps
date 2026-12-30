-- Snowflake (database_id 14). Main session, 30 Dec. Window and sample as in the SQL.
WITH e AS (
 SELECT SPLIT_PART(di_highest_signature,'||',4) dp, fp_session_storage ss, fp_local_storage ls, fp_indexed_db idb, navigator_cookie_enabled ck, os, browser_name br
 FROM ARK_PROD.events.vw_events
 WHERE timestamp >= '2026-12-29 08:00:00' AND timestamp < '2026-12-29 11:00:00' AND location='session_setup'
  AND MOD(ABS(HASH(session)), 64)=0 AND di_highest_signature IS NOT NULL AND public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16')
SELECT SPLIT_PART(dp,'::',2) p2, SPLIT_PART(dp,'::',3) p3, SPLIT_PART(dp,'::',6) p6, SPLIT_PART(dp,'::',7) p7, SPLIT_PART(dp,'::',8) p8, SPLIT_PART(dp,'::',9) p9,
  ss, ls, idb, ck, IFF(os IN ('iOS','Android','iPadOS'),'mob','desk') osgrp, COUNT(*) n, ANY_VALUE(br) br_ex, ANY_VALUE(os) os_ex
FROM e GROUP BY ALL ORDER BY n DESC;
