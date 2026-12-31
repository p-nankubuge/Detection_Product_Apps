-- q4_single_key_shapes_by_key_03dec: Which keys carry the flagged single-key shapes, share of the key, %High, %verified. 1/32 sample, 3 Dec.
-- Read-only. Table ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY, QA key and Payoneer proxy keys excluded, DI-signature sessions only.
WITH s AS (SELECT p.public_key AS pk, p.latest_risk_band = 'High' AS high, COALESCE(p.sessions_verified,0) > 0 AS ver,
  SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0
    AND p.public_key NOT IN ('2EAD3543-36DC-4A77-90E1-F3AE6B16CF16','EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')
    AND p.di_highest_signature_at_session_created IS NOT NULL
    AND p.session_last_timestamp >= '2026-12-03' AND p.session_last_timestamp < '2026-12-04 06:00:00' AND p.session_ts >= '2026-12-03' AND p.session_ts < '2026-12-04'),
e AS (SELECT pk, high, ver, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp FROM s WHERE ja4 NOT IN ('','--')),
kt AS (SELECT pk, COUNT(*) kn FROM e GROUP BY 1),
ks AS (SELECT shp, pk, COUNT(*) n, COUNT_IF(high) hi, COUNT_IF(ver) v FROM e WHERE shp IN ('t12d00_b75078996b15','t12ds2_0bf03fa604e3','t13dh1_85036bcba153','t13dh2_c42a7efa14d1','t13dh1_b262b3658495','t13dh1_ab0a1bf427ad','t13dh1_5b57614c22b0','t13dh3_55b375c5d22e','t13dh1_55b375c5d22e','t13dh2_5b57614c22b0','t12dh2_8b80da21ef18','t13d00_e8a523a41297') GROUP BY 1,2),
r AS (SELECT ks.*, kt.kn, ROW_NUMBER() OVER (PARTITION BY shp ORDER BY n DESC) rn FROM ks JOIN kt ON kt.pk=ks.pk)
SELECT LISTAGG(shp||' '||LEFT(pk,8)||' n'||n||' ('||ROUND(100*n/kn)||'% of key) H'||ROUND(100*hi/n)||' V'||ROUND(100*v/n), ' ## ') WITHIN GROUP (ORDER BY shp, rn) AS result FROM r WHERE rn<=3
