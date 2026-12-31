# Builds the combining query for one test date. Usage: python3 build_sql.py <test_date YYYY-MM-DD> <ref_date YYYY-MM-DD> [mode]
# Rule catalogue = every decided Bad / Strong / Medium rule (D-23..D-31), as (id, grade, group, SQL condition on CTE f).
# grade: B = Bad, S = Strong, M = Medium. group = the field (or field pair) the culprit sits in; Suspicious hits are counted per distinct group.
import sys
RULES = [
 # ---- UA field (D-26, the round-2 tiers run per key in field-ua/q8; T1 typo omitted, see summary) ----
 ('U_T2_all_lower','B','UA',"ua = LOWER(ua) AND ua LIKE 'mozilla/%'"),
 ('U_A1_automation','B','UA',"REGEXP_LIKE(ua,'.*(HeadlessChrome|PhantomJS|SlimerJS|Puppeteer|Playwright|Selenium|WebDriver|Nightmare|Cypress|jsdom|HtmlUnit|Zombie|CasperJS|Splash|wkhtmltopdf|Chrome-Lighthouse|PTST/).*','is')"),
 ('U_A2_http_lib','B','UA',"REGEXP_LIKE(ua,'^(python-requests|python-urllib|Python|aiohttp|httpx|Scrapy|curl/|Wget|Go-http-client|okhttp|axios|node-fetch|undici|Java/|Apache-HttpClient|libwww-perl|PostmanRuntime|insomnia|unirest).*','i')"),
 ('U_V2_chrome_not_4_numbers','B','UA',"cver IS NOT NULL AND NOT REGEXP_LIKE(cver,'[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+')"),
 ('U_V3_chrome_minor_not_0','B','UA',"REGEXP_LIKE(cver,'[0-9]+[.][1-9][0-9]*[.][0-9]+[.][0-9]+')"),
 ('U_V5_leading_zero','B','UA',"REGEXP_LIKE(ua,'.*(Chrome|Safari|AppleWebKit|Firefox|Version|Mozilla)/0[0-9].*')"),
 ('U_V9_desk_ff_gecko','B','UA',"fmaj >= 4 AND ua NOT LIKE '%Android%' AND ua NOT LIKE '%Mobile%' AND ua NOT LIKE '%Tablet%' AND geckov IS NOT NULL AND geckov <> '20100101'"),
 ('U_V9m_ff_macos11','B','UA',"fmaj >= 87 AND REGEXP_LIKE(ua,'.*Mac OS X (1[1-9]|[2-9][0-9])[._].*')"),
 ('U_K1_ff_rv','B','UA',"fmaj IS NOT NULL AND rv IS NOT NULL AND rv <> fmaj AND NOT (rv = 109 AND fmaj BETWEEN 110 AND 119)"),
 ('U_K2_ff_gecko_ver','B','UA',"fmaj IS NOT NULL AND geckov IS NOT NULL AND geckov <> '20100101' AND TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) <> fmaj AND NOT (TRY_TO_NUMBER(SPLIT_PART(geckov,'.',1)) = 109 AND fmaj BETWEEN 110 AND 119)"),
 ('U_K5_chrome120_android7','B','UA',"cmaj >= 120 AND amaj BETWEEN 1 AND 7"),
 ('U_K6_ios_safari_ver','B','UA',"wk = '605.1.15' AND ua LIKE '%Safari/604.1%' AND vmaj IS NOT NULL AND imaj IS NOT NULL AND ((imaj <= 17 AND vmaj <> imaj) OR (imaj = 18 AND vmaj NOT IN (18,26,27)))"),
 ('U_O2w_desk_mobile_word','B','UA',"NOT known_app AND REGEXP_LIKE(pb,'^(Windows NT|X11).*') AND REGEXP_LIKE(ua,'.*(Mobile Safari/| Mobile/).*')"),
 ('U_O3_win64_wow64','B','UA',"pb LIKE '%Win64%' AND (pb LIKE '%WOW64%' OR pb NOT LIKE '%x64%')"),
 ('U_V8_unfrozen_platform','S','UA',"plain_chrome AND cmaj >= 110 AND ua NOT LIKE '%Android%' AND pb NOT IN ('Windows NT 10.0; Win64; x64','Macintosh; Intel Mac OS X 10_15_7','X11; Linux x86_64','X11; CrOS x86_64 14541.0.0','X11; CrOS aarch64 14541.0.0')"),
 ('U_2b_not_mozilla5','S','UA',"NOT STARTSWITH(ua,'Mozilla/5.0 (') AND REGEXP_LIKE(ua,'.*(Chrome/|Firefox/|Safari/|AppleWebKit/).*') AND NOT declbot AND NOT known_app"),
 ('U_V1_mozilla4','M','UA',"STARTSWITH(ua,'Mozilla/') AND NOT STARTSWITH(ua,'Mozilla/5.0 ')"),
 ('U_V4_patch_gt400','M','UA',"TRY_TO_NUMBER(SPLIT_PART(cver,'.',4)) > 400"),
 ('U_V6_safari_tok','M','UA',"NOT known_app AND cmaj >= 40 AND wk = '537.36' AND sfv IS NOT NULL AND sfv <> '537.36' AND ua NOT LIKE '%like Mac OS X%'"),
 ('U_K3_edge_ne_chrome','M','UA',"edgmaj IS NOT NULL AND cmaj IS NOT NULL AND edgmaj <> cmaj"),
 ('U_K4_too_new_win7','M','UA',"(cmaj >= 110 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2')) OR (fmaj >= 116 AND nt IN ('6.0','6.1','6.2','6.3','5.1','5.2'))"),
 ('U_W2_bracket','M','UA',"NOT known_app AND (pb LIKE '%  %' OR pb LIKE '% ;%' OR pb LIKE '%;;%' OR pb LIKE '%; ;%' OR pb LIKE ' %' OR pb LIKE '% ' OR REGEXP_LIKE(pb,'.*;[^ ].*'))"),
 ('U_W3_khtml','M','UA',"NOT known_app AND ua LIKE '%KHTML%' AND NOT REGEXP_LIKE(ua,'.*[(]KHTML, like Gecko[);].*')"),
 # ---- browser version vs OS version (D-31) ----
 ('V2_chromium_new_macos','B','UA',"NOT declbot AND cmaj IS NOT NULL AND ua LIKE '%Macintosh%' AND ((macmin <= 10 AND cmaj > 87) OR (macmin IN (11,12) AND cmaj > 103) OR (macmin IN (13,14) AND cmaj > 116) OR (macmin = 15 AND mac15p IS NOT NULL AND mac15p <> 7 AND cmaj > 128))"),
 ('V4a_ios_safari_newer','B','UA',"NOT declbot AND iossaf AND vmaj IS NOT NULL AND iosv IS NOT NULL AND vmaj > iosv AND NOT (vmaj >= 26 AND iosv IN (18,19))"),
 ('V1_chromium_new_win','M','UA',"NOT declbot AND cmaj IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND cmaj > 49) OR (nt IN ('6.1','6.2','6.3') AND cmaj > 109))"),
 ('V3_firefox_new_os','M','UA',"NOT declbot AND fmaj IS NOT NULL AND ((nt IN ('5.1','5.2','6.0') AND fmaj > 52) OR (nt IN ('6.1','6.2','6.3') AND fmaj > 115) OR (ua LIKE '%Macintosh%' AND macmin IN (12,13,14) AND fmaj > 115) OR (ua LIKE '%Macintosh%' AND macmin <= 11 AND fmaj > 78))"),
 ('V5_chromium_new_android','M','UA',"NOT declbot AND cmaj IS NOT NULL AND amaj IS NOT NULL AND ((amaj <= 4 AND cmaj > 81) OR (amaj = 5 AND cmaj > 95) OR (amaj = 6 AND cmaj > 106) OR (amaj = 7 AND cmaj > 119) OR (amaj IN (8,9) AND cmaj > 138))"),
 ('B0_declared_bot','S','BOT',"declbot AND uos IS NOT NULL"),
 # ---- device_params (D-23 to D-25) ----
 ('C1c_mobile_flag_0_touch','B','DP',"mob = '1' AND tp = 0 AND NOT (plf IN ('iPhone','iPod touch','iPad') OR (os = 'Android' AND plf LIKE 'Linux a%'))"),
 ('C2b_touch_events_off','B','DP',"mobile_os AND tp > 0 AND (te = '0' OR ts = '0') AND plf <> '--'"),
 ('C6b_iphone_gt6_cores','B','DP',"NOT brave AND plf = 'iPhone' AND cores > 6"),
 ('D2a_platform_win_android','B','DP',"plf IN ('Windows','Android')"),
 ('C2a_0touch_events_on','S','DP',"tp = 0 AND (te = '1' OR ts = '1')"),
 ('C2c_touch_flags_disagree','S','DP',"te <> ts AND te IN ('0','1') AND ts IN ('0','1')"),
 ('C4a_colour_depth','S','DP',"cd NOT IN ('24','30','32','--')"),
 ('C6e_cores_gt64','S','DP',"cores > 64"),
 ('D1_values_missing','S','DP',"plf = '--' AND ua LIKE 'Mozilla/5.0 (%'"),
 ('C9_exotic_platform','S','DP',"plf ILIKE 'Linux sparc%' OR plf IN ('GNU','Linux amd64','Linux ia32') OR os IN ('NetBSD','Solaris','OpenBSD','FreeBSD')"),
 ('C6a_iphone_cores_ne4','S','DP',"NOT brave AND plf = 'iPhone' AND cores <> 4 AND cores <= 6"),
 ('C1a_ios_0_touch','M','DP',"plf IN ('iPhone','iPod touch','iPad') AND tp = 0"),
 ('C1b_android_arm_0_touch','M','DP',"os = 'Android' AND plf LIKE 'Linux a%' AND tp = 0"),
 ('C3a_mac_touch','M','DP',"plf = 'MacIntel' AND tp > 0 AND tp <> 5"),
 ('C4b_iphone_depth','M','DP',"plf IN ('iPhone','iPad','iPod touch') AND cd NOT IN ('24','--')"),
 ('C6c_mac_safari_cores','M','DP',"NOT brave AND plf = 'MacIntel' AND br ILIKE '%safari%' AND cores NOT IN (4,8)"),
 ('C6d_android_cores','M','DP',"NOT brave AND os = 'Android' AND (cores > 12 OR cores <= 2)"),
 ('C7c_websql','M','DP',"wsql = '1' AND cmaj >= 119"),
 ('C8a_mobile_flag_desk_os','M','DP',"mob = '1' AND desktop_os"),
 ('D2b_random_platform','M','DP',"plf <> '--' AND plf NOT IN ('Win32','MacIntel','iPhone','iPad','iPod touch','Linux x86_64','Linux i686','Linux aarch64','Linux armv81','Linux armv8l','Linux armv7l','PlayStation 4','PlayStation 5','Windows','Android','Win64') AND NOT plf LIKE 'Linux localhost %' AND NOT plf LIKE 'Linux 20%'"),
 ('D2w_platform_win64','M','DP',"plf = 'Win64'"),
 ('D4b_1_core','M','DP',"cores = 1"),
 ('D5b_1_touch','M','DP',"tp = 1"),
 # ---- screen ----
 ('S6_ios_monitor','B','SCR',"os = 'iOS' AND GREATEST(w,h) > 1000"),
 ('C5b_linux_no_panel','S','SCR',"plf = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND scr1 = scr2 AND NOT sw"),
 ('S7_ios_size','M','SCR',"os = 'iOS' AND GREATEST(w,h) <= 1000 AND (w||','||h) NOT IN ('844,390','956,440','874,402','852,393','932,430','896,414','926,428','812,375','693,320','667,375','912,420','736,414','568,320','678,466','678,386','678,457','678,377','871,669','780,360')"),
 ('S9_FS_desk_avail_eq_screen','M','SCR',"desktop_os AND aw = w AND ah = h"),
 # ---- WebGL (D-27) ----
 ('WB1_sw_apple_android','B','GL',"os IN ('iOS','iPadOS','Android','OS X') AND REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe).*','i')"),
 ('WB2_d3d_not_windows','B','GL',"os <> 'Windows' AND d3d"),
 ('WB3_apple_gpu_not_apple','B','GL',"os IN ('Windows','Android','GNU/Linux','Ubuntu','Chrome OS','Fedora','Debian') AND applegpu"),
 ('WB4_mobile_gpu_wrong_os','B','GL',"mobgpu AND (os IN ('iOS','iPadOS','OS X') OR (os = 'Windows' AND NOT angle))"),
 ('WB5_chromium_gl_nonchromium','B','GL',"nonchromium AND glver LIKE '%Chromium%'"),
 ('C5a_linux_sw_gpu','M','GL',"plf = 'Linux x86_64' AND NOT mobile_os AND tp = 0 AND REGEXP_LIKE(rnd,'.*(llvmpipe|SwiftShader|softpipe).*','i')"),
 ('G1w_sw_gpu_win_linux','M','GL',"sw AND os NOT IN ('iOS','iPadOS','Android','OS X')"),
 ('G9_webgl_missing','M','GL',"nogl"),
 ('G11_webgl_partial','M','GL',"NOT nogl AND gl LIKE '%--%'"),
 ('G6b_desk_chromium_no_angle','M','GL',"NOT nogl AND NOT sw AND chromium AND os IN ('Windows','OS X') AND NOT angle"),
 ('G8_bits_1024','M','GL',"bits = '16,16,1024,16'"),
 # ---- UA x platform / DI OS (D-28) ----
 ('P1w_win_ua_platform','B','PLAT',"hasplf AND uos = 'Windows' AND plf NOT LIKE 'Win%'"),
 ('P1i_ios_ua_platform','B','PLAT',"hasplf AND uos IN ('iOS','iPadOS') AND plf NOT IN ('iPhone','iPod','iPad','MacIntel')"),
 ('P1a_android_ua_platform','B','PLAT',"hasplf AND uos = 'Android' AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad')"),
 ('P1l_linux_ua_platform','B','PLAT',"hasplf AND uos IN ('Linux','ChromeOS') AND plf IN ('Win32','Win64','MacIntel','iPhone','iPad')"),
 ('P1m_mac_ua_platform','B','PLAT',"hasplf AND uos = 'Mac' AND plf <> 'MacIntel' AND NOT (plf = 'iPhone' AND applegpu)"),
 ('N1_ua_os_ne_di_os_desk','S','PLAT',"plat = 'desk' AND uos IS NOT NULL AND dos IS NOT NULL AND uos <> dos AND NOT (uos='Mac' AND dos='iPadOS')"),
 # ---- UA x JA4 (D-28); skipped on proxy keys and pass-through shapes ----
 ('K3_apple_tls_non_apple','B','JA4',"ja4ok AND tcp AND cb IN ('a09f3c656075','2802a3db6c62') AND uos IN ('Windows','Linux','ChromeOS','Android')"),
 ('K1_mob_chromium_h1','S','JA4',"ja4ok AND plat = 'mob' AND chr AND uos NOT IN ('iOS','iPadOS') AND tcp AND alpn IN ('h1','00')"),
 ('K4s_ios_chrome_cipher','S','JA4',"ja4ok AND tcp AND cb = '8daaf6152771' AND uos IN ('iOS','iPadOS') AND ua NOT LIKE '%CriOS/%'"),
 ('K1_desk_chromium_h1','M','JA4',"ja4ok AND plat = 'desk' AND chr AND tcp AND alpn IN ('h1','00')"),
 ('K2_tls12_or_lower','M','JA4',"ja4ok AND brw AND tv IN ('12','11','10','s3','s2')"),
 ('K4c_crios_chrome_cipher','M','JA4',"ja4ok AND tcp AND cb = '8daaf6152771' AND uos IN ('iOS','iPadOS') AND ua LIKE '%CriOS/%'"),
 ('K5_mob_firefox_chrome_cipher','M','JA4',"ja4ok AND plat = 'mob' AND ffx AND uos NOT IN ('iOS','iPadOS') AND tcp AND cb = '8daaf6152771'"),
 # ---- JA4 shape vs browser family (D-30) ----
 ('J_fam_strong','S','JA4',"ja4ok AND NOT inref AND fam IN ('ios_webkit','and_chrome','mac_safari')"),
 ('J_fam_medium','M','JA4',"ja4ok AND NOT inref AND fam IN ('desk_chrome','desk_firefox','desk_opera','and_webview','and_samsung','and_edge_opera','ios_chrome','ios_edge','ios_firefox')"),
 # ---- hardware consistency (D-29) ----
 ('H2_safari_angle','B','HW',"safari AND rnd LIKE 'ANGLE (%'"),
 ('H1_chromium_webkit_gpu','M','HW',"chr_desk AND uos IN ('Windows','Mac','Linux','ChromeOS') AND rnd = 'Apple GPU'"),
 ('H3_apple_m_lt8_cores','M','HW',"chr_desk AND uos = 'Mac' AND REGEXP_LIKE(rnd,'.*Apple M[0-9].*') AND cores < 8"),
 ('H4_desk_gpu_mobile_flag','M','HW',"deskgpu AND mob = '1'"),
 ('H7_desk_gpu_mobile_ua_touch','M','HW',"deskgpu AND uos IN ('Android','iOS','iPadOS') AND tp > 0"),
 ('H8_android_1_core','M','HW',"uos = 'Android' AND mobgpu AND cores = 1"),
]

FAM = """CASE WHEN ua NOT LIKE 'Mozilla/5.0 (%' THEN 'nonbrowser'
   WHEN ua LIKE '%Android%' AND (ua LIKE '%; wv)%' OR ua LIKE '%Version/4.0 Chrome/%') THEN 'and_webview'
   WHEN ua LIKE '%EdgiOS/%' THEN 'ios_edge' WHEN ua LIKE '%CriOS/%' THEN 'ios_chrome' WHEN ua LIKE '%FxiOS/%' THEN 'ios_firefox'
   WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%' THEN 'ios_webkit'
   WHEN ua LIKE '%SamsungBrowser/%' THEN 'and_samsung'
   WHEN ua LIKE '%Android%' AND ua LIKE '%Firefox/%' THEN 'and_firefox'
   WHEN ua LIKE '%Android%' AND (ua LIKE '%EdgA/%' OR ua LIKE '%OPR/%') THEN 'and_edge_opera'
   WHEN ua LIKE '%Android%' AND ua LIKE '%Chrome/%' THEN 'and_chrome'
   WHEN ua LIKE '%Firefox/%' THEN 'desk_firefox'
   WHEN ua LIKE '%Edg/%' THEN 'desk_edge' WHEN ua LIKE '%OPR/%' THEN 'desk_opera'
   WHEN ua LIKE '%Chrome/%' THEN 'desk_chrome'
   WHEN ua LIKE '%Macintosh%' AND ua LIKE '%Version/%Safari/%' THEN 'mac_safari'
   ELSE 'other' END"""
PROXY = "('EE844FC3-499D-4A4D-A643-D7400F0FD4DE','E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF','7CC24C4A-611B-41C7-9808-B95722C7861C')"

def short(i):
    return i.split('_')[0]+i.split('_')[1] if i.startswith(('U_','J_')) else i.split('_')[0]

def win(d):
    y,m,dd = d.split('-'); import datetime
    n = (datetime.date(int(y),int(m),int(dd))+datetime.timedelta(days=1)).isoformat()
    return f"p.session_last_timestamp >= '{d}' AND p.session_last_timestamp < '{n} 06:00:00' AND p.session_ts >= '{d}' AND p.session_ts < '{n}'"

def build(test, ref, mode='cells', key=None):
    cols = ",\n".join(f"  IFF({c},'{g}|{grp}|{short(i)}',NULL) r{k}" for k,(i,g,grp,c) in enumerate(RULES))
    rlist = ",".join(f"r{k}" for k in range(len(RULES)))
    SFILT = f"p.public_key = '{key}'" if key else "MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16'"
    head = f"""WITH ref0 AS (
  SELECT SPLIT_PART(p.di_highest_signature_at_session_created,'||',2) AS ja4, p.public_key AS pk, p.ua_at_session_created AS ua
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE MOD(ABS(HASH(p.session)),32) = 0 AND p.public_key <> '2EAD3543-36DC-4A77-90E1-F3AE6B16CF16' AND p.public_key NOT IN {PROXY}
    AND p.di_highest_signature_at_session_created IS NOT NULL AND COALESCE(p.latest_risk_band,'') <> 'High' AND {win(ref)}),
s AS (
  SELECT p.session AS sid, p.public_key AS pk, p.latest_risk_band = 'High' AS high, COALESCE(p.sessions_verified,0) > 0 AS ver,
    p.os_at_session_created AS os, p.browser_name_at_session_created AS br, COALESCE(p.latest_browser_detection_brave, FALSE) AS brave,
    p.ua_at_session_created AS ua, p.di_highest_signature_at_session_created AS sig
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY p
  WHERE {SFILT}
    AND p.di_highest_signature_at_session_created IS NOT NULL AND {win(test)}),
u AS (SELECT NULL AS sid, pk, NULL AS high, NULL AS ver, NULL AS os, NULL AS br, NULL AS brave, ua, NULL AS sig, ja4 FROM ref0 UNION ALL SELECT s.*, SPLIT_PART(sig,'||',2) FROM s),
fm AS (SELECT u.*, SUBSTR(ja4,1,4)||SUBSTR(ja4,9,2)||'_'||SPLIT_PART(ja4,'_',2) AS shp, {FAM} AS fam,
    ja4 NOT IN ('','--') AND NOT (ja4 LIKE 't%' AND (SPLIT_PART(ja4,'_',2) = '55b375c5d22e' OR SUBSTR(ja4,9,2) = 'h3')) AS jok FROM u),
r1 AS (SELECT pk, shp, fam FROM fm WHERE sid IS NULL AND jok),
rf AS (SELECT fam, shp, COUNT(*) n, COUNT(DISTINCT pk) k FROM r1 GROUP BY 1,2),
rft AS (SELECT fam, SUM(n) tn FROM rf GROUP BY 1),
refm AS (SELECT rf.fam AS rfam, rf.shp AS rshp FROM rf JOIN rft ON rft.fam = rf.fam WHERE rf.n >= 0.001*rft.tn AND rf.k >= 5),
e AS (SELECT fm.*, SPLIT_PART(sig,'||',3) AS scr, SPLIT_PART(sig,'||',4) AS dp, SPLIT_PART(sig,'||',6) AS gl,
    CASE WHEN ua LIKE '%iPhone%' OR ua LIKE '%iPod%' THEN 'iOS' WHEN ua LIKE '%iPad%' THEN 'iPadOS' WHEN ua LIKE '%Android%' THEN 'Android'
         WHEN ua LIKE '%Windows NT%' THEN 'Windows' WHEN ua LIKE '%Macintosh%' THEN 'Mac' WHEN ua LIKE '%CrOS%' THEN 'ChromeOS'
         WHEN ua LIKE '%X11;%' OR ua LIKE '%Linux x86_64%' THEN 'Linux' END AS uos,
    CASE os WHEN 'OS X' THEN 'Mac' WHEN 'Chrome OS' THEN 'ChromeOS' WHEN 'GNU/Linux' THEN 'Linux' WHEN 'Ubuntu' THEN 'Linux' WHEN 'Fedora' THEN 'Linux' WHEN 'Debian' THEN 'Linux' ELSE os END AS dos,
    os IN ('iOS','iPadOS','Android') AS mobile_os, os IN ('Windows','OS X','Linux','GNU/Linux','Ubuntu','Chrome OS') AS desktop_os,
    ua ILIKE '%roblox%' OR ua LIKE '%CreativeCloud%' AS known_app,
    (ua ILIKE '%bot%' OR ua ILIKE '%compatible;%' OR ua ILIKE '%Synthetics%' OR ua ILIKE '%GoogleOther%' OR ua ILIKE '%crawler%' OR ua ILIKE '%spider%') AS declbot,
    REGEXP_SUBSTR(ua,'[(]([^)]*)[)]',1,1,'e',1) AS pb,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Chrome/([0-9]+)',1,1,'e',1)) AS cmaj, REGEXP_SUBSTR(ua,'Chrome/([^ ]*)',1,1,'e',1) AS cver,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Firefox/([0-9]+)',1,1,'e',1)) AS fmaj, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'rv:([0-9]+)',1,1,'e',1)) AS rv,
    REGEXP_SUBSTR(ua,'Gecko/([0-9.]+)',1,1,'e',1) AS geckov, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Edg[A]?/([0-9]+)',1,1,'e',1)) AS edgmaj,
    REGEXP_SUBSTR(ua,'Windows NT ([0-9.]+)',1,1,'e',1) AS nt, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Android ([0-9]+)',1,1,'e',1)) AS amaj,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'OS ([0-9]+)[0-9_]* like Mac OS X',1,1,'e',1)) AS imaj, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,' OS ([0-9]+)_[0-9]',1,1,'e',1)) AS iosv,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Version/([0-9]+)',1,1,'e',1)) AS vmaj,
    REGEXP_SUBSTR(ua,'AppleWebKit/([0-9.]+)',1,1,'e',1) AS wk, REGEXP_SUBSTR(ua,'Safari/([0-9.]+)',1,1,'e',1) AS sfv,
    TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10[_.]([0-9]+)',1,1,'e',1)) AS macmin, TRY_TO_NUMBER(REGEXP_SUBSTR(ua,'Mac OS X 10_15_([0-9]+)',1,1,'e',1)) AS mac15p,
    REGEXP_LIKE(ua,'^Mozilla/5[.]0 [(][^)]*[)] AppleWebKit/537[.]36 [(]KHTML, like Gecko[)] (Version/4[.]0 )?Chrome/[0-9.]+ (Mobile )?Safari/537[.]36$') AS plain_chrome,
    (ua LIKE '%iPhone%' OR ua LIKE '%iPad%' OR ua LIKE '%iPod%') AND ua LIKE '%Safari/%' AND ua NOT LIKE '%CriOS%' AND ua NOT LIKE '%FxiOS%' AND ua NOT LIKE '%EdgiOS%' AND ua LIKE '%Version/%Mobile/%' AS iossaf,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%CriOS/%' AND ua NOT LIKE '%FxiOS/%' AND ua NOT LIKE '%EdgiOS/%' AND ua NOT LIKE '%Android%' AS safari,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AND ua NOT LIKE '%Android%' AS chr_desk,
    ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Chrome/%' AS chr, ua LIKE 'Mozilla/5.0 (%' AND ua LIKE '%Firefox/%' AS ffx,
    ua LIKE 'Mozilla/5.0 (%' AND (ua LIKE '%Chrome/%' OR ua LIKE '%Firefox/%' OR ua LIKE '%Version/%Safari/%' OR ua LIKE '%CriOS/%' OR ua LIKE '%FxiOS/%') AS brw,
    ua LIKE '%Chrome/%' AND ua NOT LIKE '%like Mac OS X%' AS chromium,
    (ua LIKE '%Firefox/%' AND ua NOT LIKE '%like Mac OS X%') OR (ua LIKE '%Version/%Safari/%' AND ua NOT LIKE '%Chrome/%' AND ua NOT LIKE '%Android%') AS nonchromium
  FROM fm WHERE sid IS NOT NULL),
f0 AS (SELECT e.*,
    CASE WHEN uos IN ('iOS','iPadOS','Android') THEN 'mob' WHEN uos IS NOT NULL THEN 'desk' ELSE 'oth' END AS plat,
    SPLIT_PART(dp,'::',1) AS plf, SPLIT_PART(dp,'::',1) NOT IN ('','--') AS hasplf, SPLIT_PART(dp,'::',2) AS mob, SPLIT_PART(dp,'::',4) AS cd,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',5)) AS cores, SPLIT_PART(dp,'::',8) AS wsql,
    TRY_TO_NUMBER(SPLIT_PART(dp,'::',10)) AS tp, SPLIT_PART(dp,'::',11) AS te, SPLIT_PART(dp,'::',12) AS ts,
    SPLIT_PART(scr,'::',1) AS scr1, SPLIT_PART(scr,'::',2) AS scr2,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',1)) AS aw, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',1),',',2)) AS ah,
    TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',1)) AS w, TRY_TO_NUMBER(SPLIT_PART(SPLIT_PART(scr,'::',2),',',2)) AS h,
    SPLIT_PART(gl,'::',2) AS glver, SPLIT_PART(gl,'::',6) AS rnd, SPLIT_PART(gl,'::',7) AS bits,
    ja4 LIKE 't%' AS tcp, SUBSTR(ja4,2,2) AS tv, SUBSTR(ja4,9,2) AS alpn, SPLIT_PART(ja4,'_',2) AS cb,
    jok AND pk NOT IN {PROXY} AS ja4ok
  FROM e),
f AS (SELECT f0.*, m.rshp IS NOT NULL AS inref,
    rnd IN ('','--') AS nogl, REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe|VMware|VirtualBox|Basic Render).*','i') AS sw,
    rnd LIKE 'ANGLE (%' AS angle, rnd LIKE 'ANGLE (%' AND REGEXP_LIKE(rnd,'.*(Direct3D|D3D).*') AS d3d,
    REGEXP_LIKE(rnd,'^(Apple GPU|Apple M[0-9].*|ANGLE [(]Apple,.*)') AS applegpu,
    REGEXP_LIKE(rnd,'.*(Adreno|Mali|PowerVR|Xclipse|Immortalis|Maleoon).*','i') AS mobgpu,
    REGEXP_LIKE(rnd,'.*(Direct3D|D3D|GeForce|NVIDIA|Radeon|AMD |Intel[(]R[)]|Intel, |Iris|UHD Graphics|HD Graphics).*') AND NOT REGEXP_LIKE(rnd,'.*(SwiftShader|llvmpipe|Adreno|Mali).*','i') AS deskgpu
  FROM f0 LEFT JOIN refm m ON m.rfam = f0.fam AND m.rshp = f0.shp),
fl AS (SELECT sid, pk, plat, high, ver,
{cols}
  FROM f),
x AS (SELECT sid, rule FROM fl UNPIVOT (rule FOR c IN ({rlist}))),
xs AS (SELECT sid, SPLIT_PART(rule,'|',1) AS g, SPLIT_PART(rule,'|',2) AS grp, SPLIT_PART(rule,'|',3) AS rid FROM x),
ps AS (SELECT sid, COUNT_IF(g='B') AS nb, COUNT(DISTINCT IFF(g='S',grp,NULL)) AS ns, COUNT(DISTINCT IFF(g='M',grp,NULL)) AS nm,
    COUNT(*) AS nr FROM xs GROUP BY sid),
sess AS (SELECT fl.sid, fl.pk, fl.plat, fl.high, fl.ver, COALESCE(ps.nb,0) AS nb, COALESCE(ps.ns,0) AS ns, COALESCE(ps.nm,0) AS nm FROM fl LEFT JOIN ps ON ps.sid = fl.sid),
kb AS (SELECT pk, plat, COUNT_IF(high)/COUNT(*) AS hr FROM sess GROUP BY 1,2)"""
    if mode == 'sess':
        # one row per session of one key: platform, label counts, cell (D-33 cells), fired rules
        tail = """,
pr AS (SELECT sid, LISTAGG(DISTINCT g||':'||grp||':'||rid, ',') AS rl FROM xs GROUP BY sid)
SELECT 'MARK_FV' AS mk, sess.sid, sess.plat, sess.nb, sess.ns, sess.nm, pr.rl FROM sess LEFT JOIN pr ON pr.sid = sess.sid"""
    elif mode == 'both':
        tail = """,
rk AS (SELECT xs.rid, fl.plat, fl.pk, COUNT(*) AS n, COUNT_IF(fl.high) AS hi, MAX(kb.hr) AS hr FROM xs JOIN fl ON fl.sid = xs.sid JOIN kb ON kb.pk=fl.pk AND kb.plat=fl.plat GROUP BY 1,2,3),
ra AS (SELECT 'R '||rid||' '||plat AS o, 'R '||rid||' '||plat||' n'||SUM(n)||' x'||COALESCE(ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2)::STRING,'-')||' up'||COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0)||'/'||COUNT_IF(n>=30)||' H'||ROUND(100*SUM(hi)/SUM(n)) AS t FROM rk GROUP BY rid, plat),
c AS (SELECT sess.*, CASE WHEN nb > 0 THEN '0 BAD'
    WHEN ns >= 2 THEN '1 S2+' WHEN ns = 1 AND nm >= 2 THEN '2 S1+M2+' WHEN ns = 1 AND nm = 1 THEN '3 S1+M1' WHEN ns = 1 THEN '4 S1'
    WHEN nm >= 3 THEN '5 M3+' WHEN nm = 2 THEN '6 M2' WHEN nm = 1 THEN '7 M1' ELSE '8 none' END AS cell FROM sess),
tot AS (SELECT plat, COUNT(*) AS tn FROM c GROUP BY 1),
ck AS (SELECT c.cell, c.plat, c.pk, COUNT(*) AS n, COUNT_IF(c.high) AS hi, COUNT_IF(c.ver) AS vk, COUNT_IF(c.ver AND NOT c.high) AS vnh, MAX(kb.hr) AS hr FROM c JOIN kb ON kb.pk=c.pk AND kb.plat=c.plat GROUP BY 1,2,3),
ca AS (SELECT 'C '||ck.plat||' '||ck.cell AS o, 'C '||ck.plat||' '||ck.cell||' n'||SUM(n)||' ('||ROUND(100*SUM(n)/MAX(tot.tn),2)||'%) keys'||COUNT(*)||' x'||COALESCE(ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2)::STRING,'-')||' up'||COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0)||'/'||COUNT_IF(n>=30)||' H'||ROUND(100*SUM(hi)/SUM(n))||'% ver'||ROUND(100*SUM(vk)/SUM(n))||'% verNotHigh'||SUM(vnh) AS t
  FROM ck JOIN tot ON tot.plat = ck.plat GROUP BY ck.plat, ck.cell)
SELECT LISTAGG(t, ' ## ') WITHIN GROUP (ORDER BY o) AS result FROM (SELECT * FROM ca UNION ALL SELECT * FROM ra)"""
    elif mode == 'rules':
        tail = """,
rk AS (SELECT xs.rid, fl.plat, fl.pk, COUNT(*) AS n, COUNT_IF(fl.high) AS hi, MAX(kb.hr) AS hr FROM xs JOIN fl ON fl.sid = xs.sid JOIN kb ON kb.pk=fl.pk AND kb.plat=fl.plat GROUP BY 1,2,3),
agg AS (SELECT rid, plat, SUM(n) AS n, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup, ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp FROM rk GROUP BY 1,2)
SELECT LISTAGG(rid||' '||plat||' n'||n||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp, ' ## ') WITHIN GROUP (ORDER BY rid, plat) AS result FROM agg"""
    else:
        tail = """,
c AS (SELECT sess.*, CASE WHEN nb > 0 THEN '0 BAD'
    WHEN ns >= 2 THEN '1 S2+' WHEN ns = 1 AND nm >= 2 THEN '2 S1+M2+' WHEN ns = 1 AND nm = 1 THEN '3 S1+M1' WHEN ns = 1 THEN '4 S1'
    WHEN nm >= 3 THEN '5 M3+' WHEN nm = 2 THEN '6 M2' WHEN nm = 1 THEN '7 M1' ELSE '8 none' END AS cell FROM sess),
tot AS (SELECT plat, COUNT(*) AS tn FROM c GROUP BY 1),
rk AS (SELECT c.cell, c.plat, c.pk, COUNT(*) AS n, COUNT_IF(c.high) AS hi, COUNT_IF(c.ver) AS vk, COUNT_IF(c.ver AND NOT c.high) AS vnh, MAX(kb.hr) AS hr FROM c JOIN kb ON kb.pk=c.pk AND kb.plat=c.plat GROUP BY 1,2,3),
agg AS (SELECT rk.cell, rk.plat, SUM(n) AS n, ROUND(100*SUM(n)/MAX(tot.tn),2) AS sh, COUNT(*) AS nk, COUNT_IF(n>=30) AS k30, COUNT_IF(n>=30 AND hi>=1.5*n*hr AND hi>0) AS kup,
    ROUND(SUM(hi)/NULLIF(SUM(n*hr),0),2) AS lift, ROUND(100*SUM(hi)/SUM(n)) AS hp, ROUND(100*SUM(vk)/SUM(n)) AS vp, SUM(vnh) AS vnh
  FROM rk JOIN tot ON tot.plat = rk.plat GROUP BY 1,2)
SELECT LISTAGG(plat||cell||' n'||n||' '||sh||'% k'||nk||' x'||COALESCE(lift::STRING,'-')||' up'||kup||'/'||k30||' H'||hp||' v'||vp||' vnh'||vnh, ' ## ') WITHIN GROUP (ORDER BY plat, cell) AS result FROM agg WHERE plat <> 'oth'"""
    return head + tail

def minify(q):
    # collapse whitespace and drop the AS keyword of column aliases, only outside single-quoted literals
    import re
    parts = re.split(r"('(?:[^']|'')*')", q)
    out = []
    for k, part in enumerate(parts):
        if k % 2 == 0:
            part = re.sub(r'\s+', ' ', part)
            part = re.sub(r'\) AS ([a-z_0-9]+)(?=[,\s])', r') \1', part)
        out.append(part)
    return ''.join(out).strip()

if __name__ == '__main__':
    mode = sys.argv[3] if len(sys.argv) > 3 else 'cells'
    key = sys.argv[4] if len(sys.argv) > 4 else None
    print(minify(build(sys.argv[1], sys.argv[2], mode, key)))
