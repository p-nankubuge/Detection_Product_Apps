"""Query A, layered (31 Dec): per-session field verdict with the rules split in two:
  single-field = every input comes from one field (UA string alone, device_params alone, WebGL alone)  -> layer 2
  cross-field  = reads a second field (DI OS column, UA vs platform, JA4 vs UA, GPU vs OS/browser, screen vs OS, ...)
                 -> partial step 3, kept for now, to be reviewed when step 3 is redone exhaustively.
Cross-field rules are tagged with a lower-case grade letter. Output per session: nb/ns/nm over ALL rules,
nb2/ns2/nm2 over single-field rules only. Verdict cut-offs as D-33.
Usage: python3 build_fv.py <marker> <key:day[:s|:t]> ...   (':s' = labelled sessions + 1/256 sample; ':t' = 1/10 sample by session-id digit)
"""
import sys, re, datetime
sys.path.insert(0, __file__.rsplit('/',1)[0])
import build_sql
SINGLE = ['U_T2_all_lower','U_A1_automation','U_A2_http_lib','U_V2_chrome_not_4_numbers','U_V3_chrome_minor_not_0','U_V5_leading_zero',
 'U_V9_desk_ff_gecko','U_V9m_ff_macos11','U_K1_ff_rv','U_K2_ff_gecko_ver','U_K5_chrome120_android7','U_K6_ios_safari_ver','U_O2w_desk_mobile_word',
 'U_O3_win64_wow64','U_V8_unfrozen_platform','U_2b_not_mozilla5','U_V1_mozilla4','U_V4_patch_gt400','U_V6_safari_tok','U_K3_edge_ne_chrome',
 'U_K4_too_new_win7','U_W2_bracket','U_W3_khtml','V2_chromium_new_macos','V4a_ios_safari_newer','V1_chromium_new_win','V3_firefox_new_os',
 'V5_chromium_new_android','B0_declared_bot',
 'C6b_iphone_gt6_cores','D2a_platform_win_android','C2a_0touch_events_on','C2c_touch_flags_disagree','C4a_colour_depth','C6e_cores_gt64',
 'C6a_iphone_cores_ne4','C1a_ios_0_touch','C3a_mac_touch','C4b_iphone_depth','D2b_random_platform','D2w_platform_win64','D4b_1_core','D5b_1_touch',
 'G9_webgl_missing','G11_webgl_partial','G8_bits_1024']
assert all(any(r[0]==s for r in build_sql.RULES) for s in SINGLE)
build_sql.RULES = [(i, g if i in SINGLE else g.lower(), grp, c) for i,g,grp,c in build_sql.RULES]
mk, kds = sys.argv[1], sys.argv[2:]
def nxt(d, n=1): return (datetime.date.fromisoformat(d)+datetime.timedelta(days=n)).isoformat()
parts=[]; byk={}
for kd in kds:
    k, d, *o = kd.split(':'); byk.setdefault((k, bool(o and o[0]=='s'), bool(o and o[0]=='t')), []).append(d)
for (k, smp, tsm), ds in byk.items():
    ds=sorted(ds)
    w = (f"p.public_key = '{k}' AND p.session_last_timestamp >= '{ds[0]}' AND p.session_last_timestamp < '{nxt(ds[-1])} 06:00:00'"
         f" AND TO_DATE(p.session_ts) IN ('" + "','".join(ds) + "')")
    if smp:
        d=ds[0]; assert len(ds)==1
        w += (f" AND (MOD(ABS(HASH(p.session)),256) = 0 OR p.session IN (SELECT arkose_session_id FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY"
              f" WHERE public_key = '{k}' AND year = 2026 AND month IN ({int(d[5:7])},{int(d[5:7])+1}) AND session_create_timestamp >= '{d}' AND session_create_timestamp < '{nxt(d)}'))")
    if tsm:
        # ':t' = 1/10 sample by a session-id digit, the same rule Athena can apply (risk_band_assessments FP lists)
        w += " AND SUBSTR(SPLIT_PART(p.session,'.',2),3,1) = '0'"
    parts.append(f"({w})")
k0, d0 = kds[0].split(':')[:2]
sql = build_sql.build(d0, '2026-12-03', 'sess', key=k0)
old = f"p.public_key = '{k0}'\n    AND p.di_highest_signature_at_session_created IS NOT NULL AND "
i = sql.index(old); j = sql.index('),', i)
sql = sql[:i] + "p.di_highest_signature_at_session_created IS NOT NULL AND (" + " OR ".join(parts) + ")" + sql[j:]
ps_old = re.search(r"ps AS \(SELECT sid,.*?FROM xs GROUP BY sid\),", sql, re.S).group(0)
ps_new = ("ps AS (SELECT sid, COUNT_IF(UPPER(g)='B') AS nb, COUNT(DISTINCT IFF(UPPER(g)='S',grp,NULL)) AS ns, COUNT(DISTINCT IFF(UPPER(g)='M',grp,NULL)) AS nm,\n"
          "    COUNT_IF(g='B') AS nb2, COUNT(DISTINCT IFF(g='S',grp,NULL)) AS ns2, COUNT(DISTINCT IFF(g='M',grp,NULL)) AS nm2 FROM xs GROUP BY sid),")
sql = sql.replace(ps_old, ps_new)
sql = sql.replace("COALESCE(ps.nm,0) AS nm FROM fl", "COALESCE(ps.nm,0) AS nm, COALESCE(ps.nb2,0) AS nb2, COALESCE(ps.ns2,0) AS ns2, COALESCE(ps.nm2,0) AS nm2 FROM fl")
t = sql.index(",\npr AS (")
sql = sql[:t] + f"\nSELECT '{mk}' AS mk, sid, plat, nb, ns, nm, nb2, ns2, nm2 FROM sess"
sql = re.sub(r",\nkb AS \(SELECT pk, plat, COUNT_IF\(high\)/COUNT\(\*\) AS hr FROM sess GROUP BY 1,2\)", "", sql)
hdr = (f"-- Field verdict per session, split: single-field rules ({len(SINGLE)}) vs all rules incl. cross-field ({len(build_sql.RULES)}). Marker {mk}.\n"
       f"-- Key-days (all sessions unless ':s' = labelled + 1/256 sample): {' '.join(kds)}. JA4 family reference 3 Dec (1/32 sample).\n"
       "-- Output per session: sid, plat, nb/ns/nm (all rules), nb2/ns2/nm2 (single-field only). Read back with RESULT_SCAN by q6.\n")
print(hdr + sql)
