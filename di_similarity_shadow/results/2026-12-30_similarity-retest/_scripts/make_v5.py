# Builds _core_template_v5.sql = the confirm run's _core_template_v4.sql (unchanged rules) + the version-safe coarse UA (retest, 30 Dec).
# Every v4 column is kept, so T0 (band4/t4v) and T1 (band_abc/tabc) come out exactly as before. Additions only:
#   wmaj / wnew: per platform group x browser family, the whitelist's newest major (mx) and the newest "established" major (mx_est:
#     newest major with >= {CUT_EST} of the family's whitelist sessions in that group; exploratory variant T2r, not requested).
#   c: s_mj (session browser major), vfix (major > mx: the requested fix applies), vfix_r (major > mx_est), and the coarse UA x DP pair
#     looked up with the major replaced by mx (r1) / mx_est (r2).
#   va_ua_dp (a'): version-safe coarse UA x DP never seen. If vfix: compared as mx; else unchanged (= g_ua_dp).
#   ar_ua_dp (a'r): rollout-safe variant. If vfix_r: never seen under its own major AND never seen as mx_est; else = g_ua_dp.
#   t3x (T3) = T0 + (b) 2+ warnings + (c) SCRxGL as a warning; t2x (T2) = T3 + a' alone; t2r (T2r) = T3 + a'r alone, with a'r also
#   replacing g_ua_dp in the failed-check count. Desktop only (non-Mobile groups); mobile = T0.
#   Closest-device search by lookup instead of the pair join (exact, same pk_s3; see the cmb / wk / sk CTEs).
import sys
R='/home/user/Detection_Product_Apps/di_similarity_shadow/results/'
src=open(R+'2026-11-26_similarity-confirm/_core_template_v4.sql').read()
def rep(a,b):
    global src
    assert src.count(a)==1,a; src=src.replace(a,b)
hdr=open(__file__).read().split('\nimport sys')[0].replace('# ','-- ',).replace('\n#','\n--')
src=hdr.replace('# Builds','-- Builds',1)+'\n-- Below: the v4 header, unchanged.\n'+src
rep("pgt AS (SELECT pg, SUM(wn) AS pgn FROM wl GROUP BY pg),",
"""pgt AS (SELECT pg, SUM(wn) AS pgn FROM wl GROUP BY pg),
wmaj AS (SELECT pg, bfam, TRY_TO_NUMBER(SPLIT_PART(ua_bm,'/',2)) AS mj, SUM(wn) AS n FROM wl WHERE ua_bm IS NOT NULL GROUP BY 1, 2, 3),
wnew AS (SELECT pg, bfam, MAX(mj) AS mx, MAX(IFF(sh >= {CUT_EST}, mj, NULL)) AS mx_est, SUM(n) AS fn
  FROM (SELECT wmaj.*, n / SUM(n) OVER (PARTITION BY pg, bfam) AS sh FROM wmaj WHERE mj IS NOT NULL) GROUP BY 1, 2),""")
rep("    (fsp > 0 AND fsp < {CUT_SCRPG}) AS r_scr_pg\n  FROM st s JOIN seen USING (h)",
"""    (fsp > 0 AND fsp < {CUT_SCRPG}) AS r_scr_pg,
    -- retest: version-safe coarse UA
    IFF(s.ub_ok, TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)), NULL) AS s_mj, vn.mx AS wl_mx, vn.mx_est AS wl_mx_est,
    COALESCE(s_mj > vn.mx, FALSE) AS vfix, COALESCE(s_mj > vn.mx_est, FALSE) AS vfix_r,
    s_dp AND IFF(vfix, r1.kk IS NULL, g_ua_dp) AS va_ua_dp,
    s_dp AND IFF(vfix_r, NOT (s_uac AND z[17]::BOOLEAN) AND r2.kk IS NULL, g_ua_dp) AS ar_ua_dp
  FROM st s JOIN seen USING (h)""")
rep("  LEFT JOIN pgt pt ON pt.pg = s.pg\n),",
"""  LEFT JOIN pgt pt ON pt.pg = s.pg
  LEFT JOIN wnew vn ON vn.pg = s.pg AND vn.bfam = s.bfam
  LEFT JOIN ref r1 ON r1.kk = IFF(s.ub_ok AND TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)) > vn.mx, HASH(17, s.pg, HASH(s.bfam||'/'||vn.mx::VARCHAR), s.hdc), NULL)
  LEFT JOIN ref r2 ON r2.kk = IFF(s.ub_ok AND TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)) > vn.mx_est, HASH(17, s.pg, HASH(s.bfam||'/'||vn.mx_est::VARCHAR), s.hdc), NULL)
),""")
rep("    IFF(tc AND NOT no_score,'D',sb3) AS band_c, IFF(tabc AND NOT no_score,'D',sb3) AS band_abc\n  FROM c",
"""    IFF(tc AND NOT no_score,'D',sb3) AS band_c, IFF(tabc AND NOT no_score,'D',sb3) AS band_abc,
    -- retest triggers (desktop; mobile = T0)
    IFF(mob2, nfail >= 1, nfail_c >= 2 OR (nfail_c >= 1 AND nwarn_c >= 1) OR nwarn_c >= 2) AS t3x,
    t3x OR (NOT mob2 AND va_ua_dp) AS t2x,
    nfail_c - IFF(g_ua_dp AND NOT mob2,1,0) + IFF(ar_ua_dp AND NOT mob2,1,0) AS nfail_r,
    IFF(mob2, nfail >= 1, nfail_r >= 2 OR (nfail_r >= 1 AND nwarn_c >= 1) OR ar_ua_dp OR nwarn_c >= 2) AS t2r,
    IFF(t3x AND NOT no_score,'D',sb3) AS band_3, IFF(t2x AND NOT no_score,'D',sb3) AS band_2, IFF(t2r AND NOT no_score,'D',sb3) AS band_2r
  FROM c""")
# v5 speed-up (exact): the closest-device search no longer joins every session signature to every whitelist signature of the same OS.
# A candidate's packed score depends only on which fields match (JA4 exact / QUIC-TCP variant / none, UA exact / browser+major / none,
# physical screen, device_params, WebGL). Each whitelist signature emits a lookup key for every subset of its fields (72 combos); each
# session emits the same keys (with the same item-9 guards as v4) and takes the max packed value over the keys found. Because the score
# and the match code only grow when more fields match, this max equals v4's max over candidates (pk_s3) exactly. pk_v2 / pk_s1 (v1/v2
# and S1 columns) are not computed in v5 (NULL); they are not used by this run.
i=src.index("bm AS (\n"); j=src.index("ref AS (SELECT x.value")
src=src[:i]+"""cmb AS (SELECT MOD(i,3) AS jo, MOD(FLOOR(i/3),3) AS uo, MOD(FLOOR(i/9),2) AS so, MOD(FLOOR(i/18),2) AS do_, MOD(FLOOR(i/36),2) AS go
  FROM (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1 AS i FROM TABLE(GENERATOR(ROWCOUNT => 72)))),
cmbs AS (SELECT m.*, t.value::STRING AS trv FROM cmb m, LATERAL FLATTEN(IFF(m.jo = 1, ARRAY_CONSTRUCT('t','q','d',''), ARRAY_CONSTRUCT('-'))) t),
wlc AS (SELECT DISTINCT osf, hj, tr, bfam, hu, hub, hsp, hd, hg FROM wl),
wk AS (SELECT DISTINCT HASH(w.osf, m.jo, CASE m.jo WHEN 2 THEN w.hj WHEN 1 THEN HASH(w.bfam, w.tr) ELSE 0 END, m.uo,
    CASE m.uo WHEN 2 THEN w.hu WHEN 1 THEN w.hub ELSE 0 END, m.so, IFF(m.so = 1, w.hsp, 0), m.do_, IFF(m.do_ = 1, w.hd, 0),
    m.go, IFF(m.go = 1, w.hg, 0)) AS kk FROM wlc w CROSS JOIN cmb m),
sk AS (
  SELECT s.h, ROUND(10000 * (s.w_ja4 * DECODE(m.jo, 2, 1, 1, 2/3, 0) + s.w_scr * m.so + s.w_dp * m.do_ + s.w_ua * DECODE(m.uo, 2, 1, 1, 0.5, 0)
      + s.w_gl * m.go)) * 100 + m.jo + 3 * m.uo + 9 * m.so + 18 * m.do_ + 36 * m.go AS pv,
    HASH(s.osf, m.jo, CASE m.jo WHEN 2 THEN s.hj WHEN 1 THEN HASH(s.bfam, m.trv) ELSE 0 END, m.uo,
    CASE m.uo WHEN 2 THEN s.hu WHEN 1 THEN s.hub ELSE 0 END, m.so, IFF(m.so = 1, s.hsp, 0), m.do_, IFF(m.do_ = 1, s.hd, 0),
    m.go, IFF(m.go = 1, s.hg, 0)) AS kk
  FROM st s CROSS JOIN cmbs m
  WHERE (m.jo <> 2 OR s.ja4_ok) AND (m.jo <> 1 OR (s.ja4_ok AND s.ja4_fam_ok AND s.bfam IS NOT NULL AND m.trv <> s.tr))
    AND (m.uo <> 2 OR s.ua_ok) AND (m.uo <> 1 OR s.ub_ok) AND (m.so = 0 OR s.sp_ok) AND (m.go = 0 OR s.gl_ok)
),
best AS (SELECT sk.h, NULL AS pk_v2, NULL AS pk_s1, MAX(sk.pv) AS pk_s3 FROM sk JOIN wk ON wk.kk = sk.kk GROUP BY sk.h),
"""+src[j:]
open(sys.argv[1],'w').write(src); print(len(src))
