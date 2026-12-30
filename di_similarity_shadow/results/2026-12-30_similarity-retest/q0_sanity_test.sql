-- Sanity test for the retest: the 14 spec.md worked examples (confirm run's hand-built rows, toy whitelist) + 3 version-fix
-- rows (VF1-VF3) and 2 extra whitelist rows (w14 Edge/150 weight 50, w15 Edge/151 weight 1). Main cut-offs of this run.
-- Output: example|score|bands T0 T1 T2 T3 T2r|failed checks|warnings (T0 view)|a (coarse UAxDP never seen) v (a') r (a'r)|
-- session major > whitelist newest / newest established|F = fix applies, R = rollout variant applies.
-- Builds _core_template_v5.sql = the confirm run's _core_template_v4.sql (unchanged rules) + the version-safe coarse UA (retest, 30 Dec).
-- Every v4 column is kept, so T0 (band4/t4v) and T1 (band_abc/tabc) come out exactly as before. Additions only:
--   wmaj / wnew: per platform group x browser family, the whitelist's newest major (mx) and the newest "established" major (mx_est:
--     newest major with >= 0.05 of the family's whitelist sessions in that group; exploratory variant T2r, not requested).
--   c: s_mj (session browser major), vfix (major > mx: the requested fix applies), vfix_r (major > mx_est), and the coarse UA x DP pair
--     looked up with the major replaced by mx (r1) / mx_est (r2).
--   va_ua_dp (a'): version-safe coarse UA x DP never seen. If vfix: compared as mx; else unchanged (= g_ua_dp).
--   ar_ua_dp (a'r): rollout-safe variant. If vfix_r: never seen under its own major AND never seen as mx_est; else = g_ua_dp.
--   t3x (T3) = T0 + (b) 2+ warnings + (c) SCRxGL as a warning; t2x (T2) = T3 + a' alone; t2r (T2r) = T3 + a'r alone, with a'r also
--   replacing g_ua_dp in the failed-check count. Desktop only (non-Mobile groups); mobile = T0.
--   Closest-device search by lookup instead of the pair join (exact, same pk_s3; see the cmb / wk / sk CTEs).
-- Below: the v4 header, unchanged.
-- ja4_sim_v1, STANDALONE / SIMILARITY v4 = layer 1 v3 + pair checks GRADED BY FREQUENCY (D-18): common / rare / never.
-- v4 additions (everything v3 computed is still computed, so v1/v2/v3 bands come out of the same query):
--   * wl carries n (whitelist sessions per signature); ref = whitelist SESSION COUNT per lookup key (not just seen/not seen);
--     seen.zc = those counts per session key; pgt = whitelist sessions per platform group.
--   * pair frequency = whitelist sessions with the pair / whitelist sessions in the platform group, coarse and exact:
--       fuc / fux  UA x DP coarse / exact        fsc / fsx  screen x DP coarse / exact
--       fsg screen x WebGL (one level)            fsp screen x platform group
--     NULL = check not applicable (same "never both" preconditions as v3; exact level only where the coarse pair is seen).
--   * v4 grading: coarse never = failed check (as v3); rare = coarse < cut-off OR exact < cut-off (exact 0 included) = ONE warning
--     sign per pair; common = pass. Cut-offs = the CUT_* placeholders (in braces). Band D trigger unchanged.
--   * what-if triggers (desktop = non-Mobile groups; mobile trigger unchanged): ta = v4 + coarse UAxDP alone -> D; tb = v4 + 2+ warning
--     signs -> D; tc = screen x WebGL failure counted as a warning sign instead of a failed check; tabc = all three.
-- Below: the v3 header, unchanged.
-- ja4_sim_v1, STANDALONE / LAYER 1 v3 ("Seen-before rules" of the similarity-scorer agent file, items 5, 6 and 9 updated 25 Nov).
-- Snowflake, Superset database_id 14. Template: the PRE, SESS_RAW and WL_RAW placeholders (in braces, below) are
-- replaced by hand-built rows (sanity_test_v3.sql) or by the real Figma K2 window / 7-day uncleaned account whitelist.
--
-- Starts from results/2026-11-25_layer-1-v2/_core_template_v2.sql. Everything v2 computed is still computed (v1 and v2
-- bands, so both can be compared in the same query); v3 adds four steps on top of v2, applied in this order:
--   V2 = layer 1 v2 (verbatim: CTE best -> pk_v2, flags in c, t4 -> band_v2)
--   S1 = V2 + null fix (item 9 / D-10): an empty or unparsed value gets no credit, full or partial, and is never "seen".
--        In Snowflake HASH(NULL) = HASH(NULL), so every hashed comparison is guarded on the session side (a non-empty
--        session value can only hash-match the same non-empty whitelist value). Scoring and lookups.
--   S2 = S1 + physical screen in SCORING (item 6 / D-8): screen credit on `w,h` (part after '::') instead of the full string.
--        Changes the score and possibly the closest device.
--   S3 = S2 + physical screen in CHECKS: never-seen screen, screen x platform group, screen x DP, screen x WebGL on `w,h`.
--   S4 = S3 + two-level pair checks (item 5 / D-9): coarse pair never seen = failed check (as v2); coarse seen but exact
--        pair never seen = one warning sign (counts toward the desktop Band D trigger; reported only on mobile).   (= v3)
-- Sequential attribution: `cause3` lists the step(s) at which the band changed on the V2 -> S4 path.
--
-- Pair definitions in v3 (screen is the physical size at both levels, so screen x WebGL has one level only):
--   UA x DP     coarse (browser family/major, DP positions 1,4,5,10,11)  exact (full UA, full DP)
--   screen x DP coarse (w,h, DP positions 1,4,5,10,11)                     exact (w,h, full DP)
--   screen x WebGL (w,h, full WebGL block)                                 failed check only
-- "Never both": a pair check runs only if the screen and DP are each seen exactly in the platform group and the UA is seen at
-- the coarse level (as v2). The exact-level warning additionally needs the exact UA seen (a never-seen exact UA is neutral,
-- so it is not turned into a pair warning).
--
-- Lookup key types (array ks; 0-19 unchanged from v2):
--   0 osf+screen  1 screen (any OS)  2 osf+dp  3 osf+ua  4 osf+webgl  5 osf+osv  6 osf+ua+dp  7 osf+screen+dp
--   8 osf+screen+webgl  9 pg+screen  10 pg+dp  11 pg+ua  12 pg+webgl  13 pg+coarse ua  14 pg+ua+dp  15 pg+screen+dp
--   16 pg+screen+webgl  17 pg+coarse ua+coarse dp  18 pg+screen+coarse dp  19 OS line+osv
--   v3: 20 pg+phys screen  21 phys screen (any group)  22 pg+phys screen+dp  23 pg+phys screen+webgl  24 pg+phys screen+coarse dp
WITH raw AS (SELECT column1 AS kind, column2 AS session, REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(column3,'~a','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36'),'~b','Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) '),'~c','h::WebGL 1.0::GLSL ES 1.0::16384,16384::Vendor::'),'~d','ANGLE (NVIDIA, NVIDIA GeForce RTX 3060 Direct3D11 vs_5_0 ps_5_0, D3D11)'),'~e','::1::1::0::1::') AS h FROM VALUES ('s','Windows 1','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||~a||~c~d::16,16,16,16'), ('s','Windows 2','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36||~c~d::16,16,16,16'), ('s','Windows 3','Windows::10||q13d0312h3_55b375c5d22e_178839b6cec1||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||~a||~c~d::16,16,16,16'), ('s','Windows 4','Windows::10||t13d1715h2_5b57614c22b0_3d5424432f57||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||~a||~c~d::16,16,16,16'), ('s','Windows 5','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::16~e0::0::0::BBBBB||~a||~c~d::16,16,16,16'), ('s','Windows 6','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||~a||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16'), ('s','Windows 7','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1111,1111::1111,1111||Win32::0::1::24::2~e0::0::0::DDDDD||Mozilla/5.0 (X11; nothing) Foo/1||~cUnknown GPU X::16,16,16,16'), ('s','iOS 1','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('s','iOS 2','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.0 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('s','iOS 3','iOS::26.1||q13d0311h3_55b375c5d22e_f2a83c8e78ae||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('s','iOS 4','iOS::26.1||t13d1516h2_8daaf6152771_02713d6af862||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('s','iOS 5','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||852,393::852,393||iPhone::1::1::24::6~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('s','iOS 6','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple A17 GPU::16,16,16,16'), ('s','iOS 7','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||1,1::1,1||iPhone::9::9::9::9::9::9::9::9::9::9::9::ZZZZZ||Mozilla/5.0 (Foo) Bar/1||~cUnknown GPU Y::16,16,16,16'), ('w','w0','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||~a||~c~d::16,16,16,16'), ('w','w1','Windows::10||t13d0000h2_aaaaaaaaaaaa_aaaaaaaaaaaa||800,600::800,600||Win32::0::1::24::8~e0::0::0::AAAAA||Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36||~cANGLE (AMD, Radeon RX 580)::16,16,16,16'), ('w','w2','Windows::10||t13d0000h2_bbbbbbbbbbbb_bbbbbbbbbbbb||1920,1032::1920,1080||Win32::0::1::24::16~e0::0::0::BBBBB||~a||~cANGLE (AMD, Radeon RX 6600)::16,16,16,16'), ('w','w3','Windows::10||t13d0000h2_cccccccccccc_cccccccccccc||1920,1032::1920,1080||Win32::0::1::24::4~e0::0::0::CCCCC||Mozilla/5.0 (Windows NT 10.0; Win64; x64) Gecko/20100101 Firefox/150.0||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16'), ('w','w4','Windows::10||q13d0312h3_55b375c5d22e_178839b6cec1||640,480::640,480||Win32::0::1::24::2~e0::0::0::QQQQQ||~a||~cANGLE (AMD, Radeon RX 7600)::16,16,16,16'), ('w','w5','iOS::26.1||t13d2014h2_a09f3c656075_14788d8d241b||852,393::852,393||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU::16,16,16,16'), ('w','w6','iOS::26.1||t13d0000h2_dddddddddddd_dddddddddddd||390,844::390,844||iPhone::1::1::24::4~e5::1::1::5CC1A||~bVersion/26.0 Mobile/15E148 Safari/604.1||~cApple GPU Y::16,16,16,16'), ('w','w7','iOS::26.1||t13d0000h2_eeeeeeeeeeee_eeeeeeeeeeee||852,393::852,393||iPhone::1::1::24::6~e5::1::1::5CC1A||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU Z::16,16,16,16'), ('w','w8','iOS::26.1||t13d0000h2_ffffffffffff_ffffffffffff||852,393::852,393||iPhone::1::1::24::8~e5::1::1::5CC1A||~bCriOS/150.0 Mobile/15E148 Safari/604.1||~cApple A17 GPU::16,16,16,16'), ('w','w9','iOS::26.1||q13d0311h3_55b375c5d22e_f2a83c8e78ae||320,568::320,568||iPhone::1::1::24::2~e5::1::1::QQQQQ||~bVersion/26.1 Mobile/15E148 Safari/604.1||~cApple GPU Q::16,16,16,16'), ('w','w10','Windows::10||t13d0000h2_gggggggggggg_gggggggggggg||800,600::800,600||Win32::0::1::24::8~e0::0::0::FFFFF||Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36||~cANGLE (AMD, Radeon RX 580)::16,16,16,16'), ('w','w11','OS X::10.15.7||t13d2014h2_a09f3c656075_14788d8d241b||1512,945::1512,982||MacIntel::0::1::30::10::1::1::0::1::0::0::0::M1M1M||Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Safari/605.1.15||~cApple M2::16,16,16,16'), ('w','w12','OS X::10.15.7||t13d1516h2_8daaf6152771_02713d6af862||1440,875::1440,900||MacIntel::0::1::24::8::1::1::0::1::0::0::0::M2M2M||OtherApp/2.0 (Macintosh)||~cApple M1::16,16,16,16'), ('w','w13','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||::||Win32::0::1::24::12~e0::0::0::EEEEE||~a||~c~d::16,16,16,16'), ('s','VF1 Chrome158 seenDP','Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||Win32::0::1::24::8~e0::0::0::AAAAA||Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36||~c~d::16,16,16,16'), ('s','VF2 Chrome158 newPair','Windows::10||t13d0000h2_cccccccccccc_cccccccccccc||1920,1032::1920,1080||Win32::0::1::24::4~e0::0::0::CCCCC||Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16'), ('s','VF3 Edge151 thin','Windows::10||t13d0000h2_cccccccccccc_cccccccccccc||1920,1032::1920,1080||Win32::0::1::24::4~e0::0::0::CCCCC||Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16'), ('w','w14','Windows::10||t13d0000h2_hhhhhhhhhhhh_hhhhhhhhhhhh||1920,1032::1920,1080||Win32::0::1::24::4~e0::0::0::CCCCC||Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36 Edg/150.0.0.0||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16'), ('w','w15','Windows::10||t13d0000h2_iiiiiiiiiiii_iiiiiiiiiiii||1366,728::1366,768||Win32::0::1::24::8~e0::0::0::AAAAA||Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0||~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16')),

wt AS (
  SELECT column1 AS plat, column2 AS w_ja4, column3 AS w_scr, column4 AS w_dp, column5 AS w_ua, column6 AS w_gl
  FROM VALUES ('Windows',0.10,0.15,0.30,0.15,0.30), ('macOS',0.15,0.35,0.15,0.20,0.15),
              ('Linux',0.25,0.20,0.25,0.15,0.15),   ('ChromeOS',0.15,0.20,0.25,0.15,0.25),
              ('Android',0.05,0.30,0.05,0.20,0.40), ('iOS',0.15,0.40,0.05,0.30,0.10)
),
sess_raw AS ( SELECT session, 0 AS d, h, NULL AS risk, NULL AS verified, NULL AS va, NULL AS ch, NULL AS solved FROM raw WHERE kind = 's' ),   -- columns: session, d, h, risk, verified, va, ch, solved
wl_raw AS ( SELECT h, IFF(session = 'w14', 50, 1) AS n FROM raw WHERE kind = 'w' ),       -- columns: h, n (whitelist sessions per signature)
p AS (
  SELECT h, SPLIT_PART(SPLIT_PART(h,'||',1),'::',1) AS osf, SPLIT_PART(SPLIT_PART(h,'||',1),'::',2) AS osv,
    SPLIT_PART(h,'||',2) AS ja4, SPLIT_PART(h,'||',3) AS scr, SPLIT_PART(h,'||',4) AS dp,
    SPLIT_PART(h,'||',5) AS ua, SPLIT_PART(h,'||',6) AS gl
  FROM (SELECT h FROM sess_raw UNION SELECT h FROM wl_raw)
),
p2 AS (
  SELECT p.*, LEFT(ja4,1) AS tr,
    CASE WHEN ua RLIKE '.*Edg(e|A|iOS)?/[0-9].*' THEN 'Edge' WHEN ua RLIKE '.*(OPR|OPT)/[0-9].*' THEN 'Opera'
         WHEN ua RLIKE '.*SamsungBrowser/[0-9].*' THEN 'Samsung' WHEN ua RLIKE '.*(Firefox|FxiOS)/[0-9].*' THEN 'Firefox'
         WHEN ua RLIKE '.*(Chrome|CriOS)/[0-9].*' THEN 'Chrome'
         WHEN ua RLIKE '.*Version/[0-9.]+ (Mobile/[^ ]+ )?Safari/.*' THEN 'Safari' END AS bfam,
    COALESCE(TRY_TO_NUMBER(SPLIT_PART(osv,'.',1)),0)*1000000 + COALESCE(TRY_TO_NUMBER(SPLIT_PART(osv,'.',2)),0)*1000
      + COALESCE(TRY_TO_NUMBER(SPLIT_PART(osv,'.',3)),0) AS osv_num,
    CASE osf WHEN 'Windows' THEN 'Windows' WHEN 'OS X' THEN 'macOS' WHEN 'Chrome OS' THEN 'ChromeOS'
             WHEN 'Android' THEN 'Android' WHEN 'iOS' THEN 'iOS' WHEN 'iPadOS' THEN 'iOS' ELSE 'Linux' END AS plat,
    osf IN ('iOS','iPadOS','Android') AS mobile,                                   -- v1 mobile flag
    (osf = 'Windows' AND gl ILIKE '%Basic Render Driver%') AS basic,
    (gl ILIKE '%SwiftShader%' OR gl ILIKE '%llvmpipe%' OR gl ILIKE '%VirtualBox%' OR gl ILIKE '%VMware%') AS soft,
    NOT (soft OR gl ILIKE '%Basic Render Driver%') AS hw_gl,
    CASE WHEN soft THEN 'Other' WHEN gl ILIKE '%Basic Render Driver%' THEN IFF(osf = 'Windows','Windows RD/VM','Other')
         WHEN osf IN ('Windows','OS X','Chrome OS') THEN 'Desktop' WHEN osf IN ('iOS','iPadOS','Android') THEN 'Mobile'
         WHEN osf IN ('GNU/Linux','Ubuntu') THEN 'Linux' ELSE 'Other' END AS pg,           -- platform group
    CASE WHEN osf IN ('iOS','iPadOS') THEN 'iOS+iPadOS' WHEN osf IN ('GNU/Linux','Ubuntu') THEN 'Linux'
         WHEN osf IN ('Android','Windows','OS X','Chrome OS') THEN osf END AS line,        -- OS line (NULL = none)
    SPLIT_PART(dp,'::',1)||'::'||SPLIT_PART(dp,'::',4)||'::'||SPLIT_PART(dp,'::',5)||'::'||SPLIT_PART(dp,'::',10)
      ||'::'||SPLIT_PART(dp,'::',11) AS dpc,                                             -- coarse device_params
    IFF(SPLIT_PART(scr,'::',2) RLIKE '[0-9]+,[0-9]+', SPLIT_PART(scr,'::',2), NULL) AS spv  -- v3 physical screen (NULL = unparsed)
  FROM p
),
f AS (
  SELECT p2.*,
    bfam || '/' || CASE bfam WHEN 'Edge' THEN REGEXP_SUBSTR(ua,'Edg[A-Za-z]*/([0-9]+)',1,1,'e',1)
                             WHEN 'Opera' THEN REGEXP_SUBSTR(ua,'OP[RT]/([0-9]+)',1,1,'e',1)
                             WHEN 'Samsung' THEN REGEXP_SUBSTR(ua,'SamsungBrowser/([0-9]+)',1,1,'e',1)
                             WHEN 'Firefox' THEN REGEXP_SUBSTR(ua,'(Firefox|FxiOS)/([0-9]+)',1,1,'e',2)
                             WHEN 'Chrome' THEN REGEXP_SUBSTR(ua,'(Chrome|CriOS)/([0-9]+)',1,1,'e',2)
                             WHEN 'Safari' THEN REGEXP_SUBSTR(ua,'Version/([0-9]+)',1,1,'e',1) END AS ua_bm,
    HASH(ja4) AS hj, HASH(scr) AS hs, HASH(dp) AS hd, HASH(ua) AS hu, HASH(gl) AS hg, HASH(ua_bm) AS hub,
    HASH(COALESCE(ua_bm, ua)) AS huc, HASH(dpc) AS hdc, HASH(spv) AS hsp,
    -- v3 item 9 guards: TRUE only when the value is present and parsed
    (ja4 <> '') AS ja4_ok, (spv IS NOT NULL) AS sp_ok, (ua <> '') AS ua_ok, (ua_bm IS NOT NULL) AS ub_ok, (gl <> '') AS gl_ok,
    (ua_bm IS NOT NULL OR ua <> '') AS uc_ok, (osv <> '') AS osv_ok
  FROM p2
),
k AS (
  SELECT f.*, ARRAY_CONSTRUCT(HASH(0,osf,hs), HASH(1,hs), HASH(2,osf,hd), HASH(3,osf,hu), HASH(4,osf,hg), HASH(5,osf,osv),
    HASH(6,osf,hu,hd), HASH(7,osf,hs,hd), HASH(8,osf,hs,hg), HASH(9,pg,hs), HASH(10,pg,hd), HASH(11,pg,hu), HASH(12,pg,hg),
    HASH(13,pg,huc), HASH(14,pg,hu,hd), HASH(15,pg,hs,hd), HASH(16,pg,hs,hg), HASH(17,pg,huc,hdc), HASH(18,pg,hs,hdc),
    HASH(19,line,osv),
    HASH(20,pg,hsp), HASH(21,hsp), HASH(22,pg,hsp,hd), HASH(23,pg,hsp,hg), HASH(24,pg,hsp,hdc)) AS ks
  FROM f
),
wl AS (SELECT k.*, r.n AS wn FROM k JOIN wl_raw r ON r.h = k.h),
pgt AS (SELECT pg, SUM(wn) AS pgn FROM wl GROUP BY pg),
wmaj AS (SELECT pg, bfam, TRY_TO_NUMBER(SPLIT_PART(ua_bm,'/',2)) AS mj, SUM(wn) AS n FROM wl WHERE ua_bm IS NOT NULL GROUP BY 1, 2, 3),
wnew AS (SELECT pg, bfam, MAX(mj) AS mx, MAX(IFF(sh >= 0.05, mj, NULL)) AS mx_est, SUM(n) AS fn
  FROM (SELECT wmaj.*, n / SUM(n) OVER (PARTITION BY pg, bfam) AS sh FROM wmaj WHERE mj IS NOT NULL) GROUP BY 1, 2),
jf AS (SELECT DISTINCT hj, bfam FROM wl WHERE bfam IS NOT NULL),
st AS (
  SELECT k.*, (jf.hj IS NOT NULL) AS ja4_fam_ok,
    IFF(basic, w.w_ja4/0.70, w.w_ja4) AS w_ja4, IFF(basic, w.w_scr/0.70, w.w_scr) AS w_scr,
    IFF(basic, w.w_dp/0.70, w.w_dp) AS w_dp,    IFF(basic, w.w_ua/0.70, w.w_ua) AS w_ua,
    IFF(basic, 0, w.w_gl) AS w_gl
  FROM k JOIN wt w ON w.plat = k.plat
  LEFT JOIN jf ON jf.hj = k.hj AND jf.bfam = k.bfam
  WHERE k.h IN (SELECT h FROM sess_raw)
),
-- closest device, three variants in one join: packed = round(score*10000)*100 + match code
--   pk_v2 = verbatim layer 1 / v2 arithmetic (unguarded; HASH(NULL)=HASH(NULL) gives 1/2 UA credit between two unparsed UAs)
--   pk_s1 = null-guarded (item 9), full screen string          pk_s3 = null-guarded, physical screen (v3 scoring)
--   per-candidate match codes: jc JA4 (2 exact, 1 QUIC/TCP variant of the same browser family), uc UA (2 exact, 1 browser+major),
--   sv full screen, pv physical screen, dv device_params, gv WebGL (1 = equal)
cmb AS (SELECT MOD(i,3) AS jo, MOD(FLOOR(i/3),3) AS uo, MOD(FLOOR(i/9),2) AS so, MOD(FLOOR(i/18),2) AS do_, MOD(FLOOR(i/36),2) AS go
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
ref AS (SELECT x.value::NUMBER AS kk, SUM(wl.wn) AS cnt FROM wl, LATERAL FLATTEN(wl.ks) x GROUP BY 1),
seen AS (
  SELECT q.h, ARRAY_AGG(r.kk IS NOT NULL) WITHIN GROUP (ORDER BY q.i) AS z, ARRAY_AGG(COALESCE(r.cnt, 0)) WITHIN GROUP (ORDER BY q.i) AS zc
  FROM (SELECT s.h, x.index AS i, x.value::NUMBER AS kk FROM st s, LATERAL FLATTEN(s.ks) x) q
  LEFT JOIN ref r ON r.kk = q.kk GROUP BY q.h
),
omx AS (SELECT osf, MAX(osv_num) AS mx FROM wl GROUP BY osf),
lv AS (SELECT w.line, w.osv, MAX(w.osv_num) AS vn, SUM(r.n) AS n FROM wl w JOIN wl_raw r ON r.h = w.h WHERE w.line IS NOT NULL GROUP BY 1, 2),
lmx AS (SELECT line, MAX(vn) AS mx, MAX_BY(osv, n) AS top_osv, MAX(n) / SUM(n) AS top_share FROM lv GROUP BY line),
c AS (
  SELECT s.h, s.osf, s.osv, s.pg, s.line, s.mobile, s.basic, s.ua_bm, s.ua_ok, s.ub_ok, (s.pg = 'Mobile') AS mob2,
    (s.osf IN ('','--') OR s.dp = '') AS no_score,
    COALESCE(b.pk_v2, 0) AS pk, FLOOR(pk / 100) / 10000 AS score, MOD(pk, 100) AS code,
    COALESCE(b.pk_s1, 0) AS pk1, FLOOR(pk1 / 100) / 10000 AS score1, MOD(pk1, 100) AS code1,
    COALESCE(b.pk_s3, 0) AS pk3, FLOOR(pk3 / 100) / 10000 AS score3, MOD(pk3, 100) AS code3,
    CASE WHEN no_score THEN 'no score' WHEN score >= 0.85 THEN IFF(s.basic,'B','A') WHEN score >= 0.65 THEN 'B'
         WHEN score >= 0.40 THEN 'C' ELSE 'D' END AS sb,                            -- v2 score band (before the Band D trigger)
    CASE WHEN no_score THEN 'no score' WHEN score1 >= 0.85 THEN IFF(s.basic,'B','A') WHEN score1 >= 0.65 THEN 'B'
         WHEN score1 >= 0.40 THEN 'C' ELSE 'D' END AS sb1,
    CASE WHEN no_score THEN 'no score' WHEN score3 >= 0.85 THEN IFF(s.basic,'B','A') WHEN score3 >= 0.65 THEN 'B'
         WHEN score3 >= 0.40 THEN 'C' ELSE 'D' END AS sb3,                          -- v3 score band
    -- v1 (S0) flags, verbatim
    z[3]::BOOLEAN AND z[2]::BOOLEAN AND NOT z[6]::BOOLEAN AS f_ua_dp, z[0]::BOOLEAN AND z[2]::BOOLEAN AND NOT z[7]::BOOLEAN AS f_scr_dp,
    s.hw_gl AND z[0]::BOOLEAN AND z[4]::BOOLEAN AND NOT z[8]::BOOLEAN AS f_scr_gl, z[1]::BOOLEAN AND NOT z[0]::BOOLEAN AS f_scr_os,
    NOT z[5]::BOOLEAN AND NOT (s.osv_num > COALESCE(o.mx,-1)) AS f_osv, NOT z[2]::BOOLEAN AS f_dp_new, NOT z[0]::BOOLEAN AND NOT s.mobile AS w_scr0,
    -- v2 flags, verbatim
    z[11]::BOOLEAN AND z[10]::BOOLEAN AND NOT z[14]::BOOLEAN AS p_ua_dp, z[9]::BOOLEAN AND z[10]::BOOLEAN AND NOT z[15]::BOOLEAN AS p_scr_dp,
    s.hw_gl AND z[9]::BOOLEAN AND z[12]::BOOLEAN AND NOT z[16]::BOOLEAN AS p_scr_gl, z[1]::BOOLEAN AND NOT z[9]::BOOLEAN AS p_scr_pg,
    NOT z[10]::BOOLEAN AS p_dp_new, NOT z[9]::BOOLEAN AND s.pg <> 'Mobile' AS w_scr1,
    z[13]::BOOLEAN AND z[10]::BOOLEAN AND NOT z[17]::BOOLEAN AS c_ua_dp, z[9]::BOOLEAN AND z[10]::BOOLEAN AND NOT z[18]::BOOLEAN AS c_scr_dp,
    -- S1/S2 flags = v2 checks with item 9 guards (full screen string)
    (z[9]::BOOLEAN AND s.sp_ok) AS s_scr, z[10]::BOOLEAN AS s_dp, (z[13]::BOOLEAN AND s.uc_ok) AS s_uac,
    (z[11]::BOOLEAN AND s.ua_ok) AS s_ua, (z[12]::BOOLEAN AND s.gl_ok) AS s_gl, (z[20]::BOOLEAN AND s.sp_ok) AS s_sp,
    s_uac AND s_dp AND NOT z[17]::BOOLEAN AS g_ua_dp, s_scr AND s_dp AND NOT z[18]::BOOLEAN AS g_scr_dp,
    s.hw_gl AND s_scr AND s_gl AND NOT z[16]::BOOLEAN AS g_scr_gl, z[1]::BOOLEAN AND s.sp_ok AND NOT z[9]::BOOLEAN AS g_scr_pg,
    NOT s_scr AND s.pg <> 'Mobile' AS g_w_scr,
    -- S3 flags: physical screen in the checks (UA x DP unchanged = g_ua_dp)
    s_sp AND s_dp AND NOT z[24]::BOOLEAN AS h_scr_dp, s.hw_gl AND s_sp AND s_gl AND NOT z[23]::BOOLEAN AS h_scr_gl,
    z[21]::BOOLEAN AND s.sp_ok AND NOT z[20]::BOOLEAN AS h_scr_pg, NOT s_sp AND s.pg <> 'Mobile' AS h_w_scr,
    z[9]::BOOLEAN AS scr_seen_pg, s_sp AS sp_seen_pg,
    -- S4 flags: exact-only pair mismatches = warning signs
    s_uac AND s_dp AND NOT g_ua_dp AND s_ua AND NOT z[14]::BOOLEAN AS x_ua_dp,
    s_sp AND s_dp AND NOT h_scr_dp AND NOT z[22]::BOOLEAN AS x_scr_dp,
    -- OS version status (reported only; v3 adds the empty-version guard)
    CASE WHEN s.line IS NULL THEN 'skip: no OS line' WHEN l.top_share >= 0.90 THEN 'skip: frozen line'
         WHEN NOT s.osv_ok THEN 'skip: empty version'
         WHEN z[19]::BOOLEAN THEN 'seen' WHEN s.osv_num > l.mx THEN 'newer than newest seen' ELSE 'older, not seen (warning)' END AS osv_status,
    -- v4 pair frequencies (share of the platform group's whitelist sessions; NULL = not applicable)
    pt.pgn AS pgn,
    IFF(s_uac AND s_dp, zc[17]::NUMBER / pt.pgn, NULL) AS fuc,
    IFF(s_uac AND s_dp AND s_ua AND zc[17]::NUMBER > 0, zc[14]::NUMBER / pt.pgn, NULL) AS fux,
    IFF(s_sp AND s_dp, zc[24]::NUMBER / pt.pgn, NULL) AS fsc,
    IFF(s_sp AND s_dp AND zc[24]::NUMBER > 0, zc[22]::NUMBER / pt.pgn, NULL) AS fsx,
    IFF(s.hw_gl AND s_sp AND s_gl, zc[23]::NUMBER / pt.pgn, NULL) AS fsg,
    IFF(s.sp_ok AND z[21]::BOOLEAN, zc[20]::NUMBER / pt.pgn, NULL) AS fsp,
    -- v4 rare flags (coarse seen but below the cut-off at the coarse or the exact level)
    (fuc > 0 AND (fuc < 1e-12 OR COALESCE(fux < 1e-12, FALSE))) AS r_ua_dp,
    (fsc > 0 AND (fsc < IFF(s.pg = 'Mobile', 1e-4, 1e-12) OR COALESCE(fsx < 1e-12, FALSE))) AS r_scr_dp,
    (fsg > 0 AND fsg < 1e-12) AS r_scr_gl,
    (fsp > 0 AND fsp < IFF(s.pg = 'Mobile', 1e-4, 1e-12)) AS r_scr_pg,
    -- retest: version-safe coarse UA
    IFF(s.ub_ok, TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)), NULL) AS s_mj, vn.mx AS wl_mx, vn.mx_est AS wl_mx_est,
    COALESCE(s_mj > vn.mx, FALSE) AS vfix, COALESCE(s_mj > vn.mx_est, FALSE) AS vfix_r,
    s_dp AND IFF(vfix, r1.kk IS NULL, g_ua_dp) AS va_ua_dp,
    s_dp AND IFF(vfix_r, NOT (s_uac AND z[17]::BOOLEAN) AND r2.kk IS NULL, g_ua_dp) AS ar_ua_dp
  FROM st s JOIN seen USING (h) LEFT JOIN best b ON b.h = s.h LEFT JOIN omx o ON o.osf = s.osf LEFT JOIN lmx l ON l.line = s.line
  LEFT JOIN pgt pt ON pt.pg = s.pg
  LEFT JOIN wnew vn ON vn.pg = s.pg AND vn.bfam = s.bfam
  LEFT JOIN ref r1 ON r1.kk = IFF(s.ub_ok AND TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)) > vn.mx, HASH(17, s.pg, HASH(s.bfam||'/'||vn.mx::VARCHAR), s.hdc), NULL)
  LEFT JOIN ref r2 ON r2.kk = IFF(s.ub_ok AND TRY_TO_NUMBER(SPLIT_PART(s.ua_bm,'/',2)) > vn.mx_est, HASH(17, s.pg, HASH(s.bfam||'/'||vn.mx_est::VARCHAR), s.hdc), NULL)
),
t AS (
  SELECT c.*,
    -- v1 and v2, verbatim
    IFF(f_ua_dp,1,0)+IFF(f_scr_dp,1,0)+IFF(f_scr_gl,1,0)+IFF(f_scr_os,1,0)+IFF(f_osv,1,0)+IFF(f_dp_new,1,0) AS n0,
    IFF(c_ua_dp,1,0)+IFF(c_scr_dp,1,0)+IFF(p_scr_gl,1,0)+IFF(p_scr_pg,1,0) AS n3x,
    n3x + IFF(p_dp_new AND mob2,1,0) AS n4,
    IFF(mobile, n0 >= 1, n0 >= 2 OR (n0 >= 1 AND (w_scr0 OR f_dp_new))) AS t0,
    IFF(mob2, n4 >= 1, n4 >= 2 OR (n4 >= 1 AND (w_scr1 OR p_dp_new))) AS t4,
    IFF(t0 AND NOT no_score,'D',sb) AS band_v1, IFF(t4 AND NOT no_score,'D',sb) AS band_v2,
    -- S1 / S2 (v2 checks, guarded)
    IFF(g_ua_dp,1,0)+IFF(g_scr_dp,1,0)+IFF(g_scr_gl,1,0)+IFF(g_scr_pg,1,0)+IFF(p_dp_new AND mob2,1,0) AS ng,
    IFF(mob2, ng >= 1, ng >= 2 OR (ng >= 1 AND (g_w_scr OR p_dp_new))) AS tg,
    IFF(tg AND NOT no_score,'D',sb1) AS bs1, IFF(tg AND NOT no_score,'D',sb3) AS bs2,
    -- S3 (physical screen in checks, coarse pairs only)
    IFF(g_ua_dp,1,0)+IFF(h_scr_dp,1,0)+IFF(h_scr_gl,1,0)+IFF(h_scr_pg,1,0)+IFF(p_dp_new AND mob2,1,0) AS nfail,   -- = v3 failed checks
    IFF(mob2, nfail >= 1, nfail >= 2 OR (nfail >= 1 AND (h_w_scr OR p_dp_new))) AS th,
    IFF(th AND NOT no_score,'D',sb3) AS bs3,
    -- S4 = v3: warning signs. Desktop (non-Mobile groups): never-seen screen, never-seen DP, exact-only pair mismatches.
    -- Mobile: only the exact-only pair mismatches are counted (reported; they never trigger D on mobile).
    IFF(x_ua_dp,1,0)+IFF(x_scr_dp,1,0) AS nxw,
    IFF(mob2, nxw, nxw + IFF(h_w_scr,1,0) + IFF(p_dp_new,1,0)) AS nwarn,
    IFF(mob2, nfail >= 1, nfail >= 2 OR (nfail >= 1 AND nwarn >= 1)) AS t3,
    IFF(t3 AND NOT no_score,'D',sb3) AS band,
    -- v4: same failed checks as v3 (nfail); warning signs = rare pairs (one per pair) + desktop never-seen screen / DP
    IFF(r_ua_dp,1,0)+IFF(r_scr_dp,1,0)+IFF(r_scr_gl,1,0)+IFF(r_scr_pg,1,0) AS nrare,
    IFF(mob2, nrare, nrare + IFF(h_w_scr,1,0) + IFF(p_dp_new,1,0)) AS nwarn4,
    IFF(mob2, nfail >= 1, nfail >= 2 OR (nfail >= 1 AND nwarn4 >= 1)) AS t4v,
    IFF(t4v AND NOT no_score,'D',sb3) AS band4,
    -- what-if triggers (desktop only; mobile = t4v)
    t4v OR (NOT mob2 AND g_ua_dp) AS ta,
    t4v OR (NOT mob2 AND nwarn4 >= 2) AS tb,
    nfail - IFF(h_scr_gl AND NOT mob2,1,0) AS nfail_c, nwarn4 + IFF(h_scr_gl AND NOT mob2,1,0) AS nwarn_c,
    IFF(mob2, nfail >= 1, nfail_c >= 2 OR (nfail_c >= 1 AND nwarn_c >= 1)) AS tc,
    IFF(mob2, nfail >= 1, nfail_c >= 2 OR (nfail_c >= 1 AND nwarn_c >= 1) OR g_ua_dp OR nwarn_c >= 2) AS tabc,
    IFF(ta AND NOT no_score,'D',sb3) AS band_a, IFF(tb AND NOT no_score,'D',sb3) AS band_b,
    IFF(tc AND NOT no_score,'D',sb3) AS band_c, IFF(tabc AND NOT no_score,'D',sb3) AS band_abc,
    -- retest triggers (desktop; mobile = T0)
    IFF(mob2, nfail >= 1, nfail_c >= 2 OR (nfail_c >= 1 AND nwarn_c >= 1) OR nwarn_c >= 2) AS t3x,
    t3x OR (NOT mob2 AND va_ua_dp) AS t2x,
    nfail_c - IFF(g_ua_dp AND NOT mob2,1,0) + IFF(ar_ua_dp AND NOT mob2,1,0) AS nfail_r,
    IFF(mob2, nfail >= 1, nfail_r >= 2 OR (nfail_r >= 1 AND nwarn_c >= 1) OR ar_ua_dp OR nwarn_c >= 2) AS t2r,
    IFF(t3x AND NOT no_score,'D',sb3) AS band_3, IFF(t2x AND NOT no_score,'D',sb3) AS band_2, IFF(t2r AND NOT no_score,'D',sb3) AS band_2r
  FROM c
),
res AS (
  SELECT r.session, r.d, r.h, r.risk, r.verified, r.va, r.ch, r.solved, t.* EXCLUDE (h),
    CASE WHEN r.d = 63 THEN 'A' WHEN r.d IN (31,15) THEN 'B' WHEN r.d = 7 THEN 'C' ELSE 'D' END AS agree_band,
    ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(band_v2<>bs1,'null fix',NULL), IFF(bs1<>bs2,'phys screen in scoring',NULL),
      IFF(bs2<>bs3,'phys screen in checks',NULL), IFF(bs3<>band,'two-level pairs',NULL)), ' + ') AS cause3,
    IFF(t0, 'chk:'||ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(f_ua_dp,'UAxDP',NULL), IFF(f_scr_dp,'SCRxDP',NULL),
      IFF(f_scr_gl,'SCRxGL',NULL), IFF(f_scr_os,'SCRxOS',NULL), IFF(f_osv,'OSver',NULL), IFF(f_dp_new,'DPnew',NULL),
      IFF(w_scr0,'+SCRnew',NULL)), ' '), NULL) AS chk_v1,
    IFF(t4, 'chk:'||ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(c_ua_dp,'UAxDP',NULL), IFF(c_scr_dp,'SCRxDP',NULL),
      IFF(p_scr_gl,'SCRxGL',NULL), IFF(p_scr_pg,'SCRxPG',NULL), IFF(p_dp_new AND mob2,'DPnew(fail)',NULL),
      IFF(w_scr1,'+SCRnew',NULL), IFF(p_dp_new AND NOT mob2,'+DPnew',NULL)), ' '),
      'diff:'||ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(CASE MOD(code,3) WHEN 1 THEN 'JA4qt' WHEN 0 THEN 'JA4' END,
      CASE MOD(FLOOR(code/3),3) WHEN 1 THEN 'UAmaj' WHEN 0 THEN 'UA' END, IFF(MOD(FLOOR(code/9),2)=0,'SCR',NULL),
      IFF(MOD(FLOOR(code/18),2)=0,'DP',NULL), IFF(MOD(FLOOR(code/36),2)=0 AND NOT basic,'GL',NULL)), '+')) AS reason_v2,
    -- v3 failed checks and warning signs (always listed, whatever the band)
    ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(g_ua_dp,'UAxDP',NULL), IFF(h_scr_dp,'SCRxDP',NULL), IFF(h_scr_gl,'SCRxGL',NULL),
      IFF(h_scr_pg,'SCRxPG',NULL), IFF(p_dp_new AND mob2,'DPnew',NULL)), ' ') AS fails3,
    ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(h_w_scr,'SCRnew',NULL), IFF(p_dp_new AND NOT mob2,'DPnew',NULL),
      IFF(x_ua_dp,'UAxDPx',NULL), IFF(x_scr_dp,'SCRxDPx',NULL)), ' ') AS warns3,
    -- v3 reason: the checks if Band D by trigger (fails, then +warning signs), else the fields that differ from the closest device
    IFF(t3, 'chk:'||fails3||IFF(warns3<>'',' +'||REPLACE(warns3,' ',' +'),''),
      'diff:'||ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(CASE MOD(code3,3) WHEN 1 THEN 'JA4qt' WHEN 0 THEN 'JA4' END,
      CASE MOD(FLOOR(code3/3),3) WHEN 1 THEN 'UAmaj' WHEN 0 THEN 'UA' END, IFF(MOD(FLOOR(code3/9),2)=0,'SCR',NULL),
      IFF(MOD(FLOOR(code3/18),2)=0,'DP',NULL), IFF(MOD(FLOOR(code3/36),2)=0 AND NOT basic,'GL',NULL)), '+')) AS reason,
    -- v4 warning signs and reason
    ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(h_w_scr AND NOT mob2,'SCRnew',NULL), IFF(p_dp_new AND NOT mob2,'DPnew',NULL),
      IFF(r_ua_dp,'UAxDPr',NULL), IFF(r_scr_dp,'SCRxDPr',NULL), IFF(r_scr_gl,'SCRxGLr',NULL), IFF(r_scr_pg,'SCRxPGr',NULL)), ' ') AS warns4,
    IFF(t4v, 'chk:'||fails3||IFF(warns4<>'',' +'||REPLACE(warns4,' ',' +'),''),
      'diff:'||ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(CASE MOD(code3,3) WHEN 1 THEN 'JA4qt' WHEN 0 THEN 'JA4' END,
      CASE MOD(FLOOR(code3/3),3) WHEN 1 THEN 'UAmaj' WHEN 0 THEN 'UA' END, IFF(MOD(FLOOR(code3/9),2)=0,'SCR',NULL),
      IFF(MOD(FLOOR(code3/18),2)=0,'DP',NULL), IFF(MOD(FLOOR(code3/36),2)=0 AND NOT basic,'GL',NULL)), '+')) AS reason4
  FROM sess_raw r JOIN t ON t.h = r.h
)
, rz AS (SELECT r.session, t.* EXCLUDE (h) FROM sess_raw r JOIN t ON t.h = r.h)
SELECT session||'|'||ROUND(score3,3)||'|'||band4||band_abc||band_2||band_3||band_2r||'|'||nfail||'|'||nwarn4||'|'||IFF(g_ua_dp,'a','-')||IFF(va_ua_dp,'v','-')||IFF(ar_ua_dp,'r','-')||'|'||COALESCE(s_mj::VARCHAR,'')||'>'||COALESCE(wl_mx::VARCHAR,'')||'/'||COALESCE(wl_mx_est::VARCHAR,'')||'|'||IFF(vfix,'F','-')||IFF(vfix_r,'R','-') AS r FROM rz ORDER BY session
