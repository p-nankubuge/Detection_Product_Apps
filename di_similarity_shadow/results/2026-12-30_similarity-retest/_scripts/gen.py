# Generator for the retest (30 Dec): sanity test + main queries. Readable SQL -> results folder; executed (minified, unused
# intermediate columns dropped, res CTE removed) -> $SCRATCH/<name>_min.sql.
import sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import build, minify, R
from slim import slim_exec, drop_items
SP=os.environ.get('SCRATCH','/tmp/claude-0/s/567182751712/scratchpad/')
CUTS={'CUT_UADP_C':'1e-12','CUT_UADP_X':'1e-12','CUT_SCRDP_C':"IFF(s.pg = 'Mobile', 1e-4, 1e-12)",'CUT_SCRDP_X':'1e-12',
      'CUT_SCRGL':'1e-12','CUT_SCRPG':"IFF(s.pg = 'Mobile', 1e-4, 1e-12)",'CUT_EST':'0.05'}
DROP=['band_v1','t0','n0','band','t3','nwarn','nxw','x_ua_dp','x_scr_dp','band_a','band_b','band_c','ta','tb','tc',
      'f_ua_dp','f_scr_dp','f_scr_gl','f_scr_os','f_osv','f_dp_new','w_scr0','sb','code','score','pk','pk_v2']
def trim(m):
    """Executed-text trims (no logic change): lookup keys not used by any v4/v5 check are replaced by 0 (array positions kept),
    and columns no longer referenced are dropped."""
    import re
    for i,expr in [(0,'HASH(0,osf,hs)'),(1,'HASH(1,hs)'),(2,'HASH(2,osf,hd)'),(3,'HASH(3,osf,hu)'),(4,'HASH(4,osf,hg)'),(5,'HASH(5,osf,osv)'),
                   (6,'HASH(6,osf,hu,hd)'),(7,'HASH(7,osf,hs,hd)'),(8,'HASH(8,osf,hs,hg)'),(15,'HASH(15,pg,hs,hd)'),(16,'HASH(16,pg,hs,hg)'),
                   (18,'HASH(18,pg,hs,hdc)'),(19,'HASH(19,line,osv)')]:
        assert m.count(expr)==1, expr; m=m.replace(expr,'0')
    m=drop_items(m,['s_scr','fl','osv_num','line','mobile','osv_ok','nf2','nw3'])
    for a in [' s.osv,',' s.line,',' s.mobile,']:
        assert m.count(a)==1,a; m=m.replace(a,'')
    for w in ['s_scr','osv_num',' line',' mobile','s.line','s.mobile']:
        pass
    return m
def execmin(sql, extra_drop=()):
    m=minify(sql); i=m.index(", res AS ("); end=" FROM sess_raw r JOIN t ON t.h = r.h )"; j=m.index(end,i); m=m[:i]+m[j+len(end):]
    m=slim_exec(m); m=drop_items(m, DROP+list(extra_drop))
    m=m.replace(", omx AS (SELECT osf, MAX(osv_num) AS mx FROM wl GROUP BY osf)","").replace(" LEFT JOIN omx o ON o.osf = s.osf","")
    m=trim(m)
    return 'EXECUTE IMMEDIATE $$'+m+'$$'

# ---------------- sanity test ----------------
def sanity():
    s=open(R+'../2026-11-26_similarity-confirm/sanity_test_confirm_executed.sql').read()
    a=s.index('WITH raw AS (')+5; b=s.index(', wt AS (')
    raw=s[a:b]
    chrome158="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"
    edge=lambda v: f"Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/{v}.0.0.0 Safari/537.36 Edg/{v}.0.0.0"
    gl3="~cANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)::16,16,16,16"
    dp3="Win32::0::1::24::4~e0::0::0::CCCCC"; dp0="Win32::0::1::24::8~e0::0::0::AAAAA"
    j3="t13d0000h2_cccccccccccc_cccccccccccc"
    extra=[('s','VF1 Chrome158 seenDP',f"Windows::10||t13d1516h2_8daaf6152771_02713d6af862||1920,1032::1920,1080||{dp0}||{chrome158}||~c~d::16,16,16,16"),
           ('s','VF2 Chrome158 newPair',f"Windows::10||{j3}||1920,1032::1920,1080||{dp3}||{chrome158}||{gl3}"),
           ('s','VF3 Edge151 thin',f"Windows::10||{j3}||1920,1032::1920,1080||{dp3}||{edge(151)}||{gl3}"),
           ('w','w14',f"Windows::10||t13d0000h2_hhhhhhhhhhhh_hhhhhhhhhhhh||1920,1032::1920,1080||{dp3}||{edge(150)}||{gl3}"),
           ('w','w15',f"Windows::10||t13d0000h2_iiiiiiiiiiii_iiiiiiiiiiii||1366,728::1366,768||{dp0}||{edge(151)}||{gl3}")]
    vals=''.join(f", ('{k}','{n}','{h}')" for k,n,h in extra)
    assert raw.rstrip().endswith('))')
    raw=raw.rstrip()[:-2]+')'+vals+')'
    pre=raw+",\n"
    sess="SELECT session, 0 AS d, h, NULL AS risk, NULL AS verified, NULL AS va, NULL AS ch, NULL AS solved FROM raw WHERE kind = 's'"
    wl="SELECT h, IFF(session = 'w14', 50, 1) AS n FROM raw WHERE kind = 'w'"
    tail=(", rz AS (SELECT r.session, t.* EXCLUDE (h) FROM sess_raw r JOIN t ON t.h = r.h)\n"
          "SELECT session||'|'||ROUND(score3,3)||'|'||band4||band_abc||band_2||band_3||band_2r||'|'||nfail||'|'||nwarn4||'|'||"
          "IFF(g_ua_dp,'a','-')||IFF(va_ua_dp,'v','-')||IFF(ar_ua_dp,'r','-')||'|'||COALESCE(s_mj::VARCHAR,'')||'>'||COALESCE(wl_mx::VARCHAR,'')||'/'||COALESCE(wl_mx_est::VARCHAR,'')"
          "||'|'||IFF(vfix,'F','-')||IFF(vfix_r,'R','-') AS r FROM rz ORDER BY session\n")
    hdr=("-- Sanity test for the retest: the 14 spec.md worked examples (confirm run's hand-built rows, toy whitelist) + 3 version-fix\n"
         "-- rows (VF1-VF3) and 2 extra whitelist rows (w14 Edge/150 weight 50, w15 Edge/151 weight 1). Main cut-offs of this run.\n"
         "-- Output: example|score|bands T0 T1 T2 T3 T2r|failed checks|warnings (T0 view)|a (coarse UAxDP never seen) v (a') r (a'r)|\n"
         "-- session major > whitelist newest / newest established|F = fix applies, R = rollout variant applies.\n")
    sql=hdr+build(pre, sess, wl, tail, CUTS)
    open(R+'q0_sanity_test.sql','w').write(sql)
    m=execmin(sql); open(SP+'q0_sanity_min.sql','w').write(m); print('sanity',len(m))

# ---------------- main ----------------
DAYS={
 'figma-1106':dict(key='A207F8A1-ED09-4325-ACE6-C8E26A458FBA', day='2026-11-06', wl0='2026-10-30', wlkeys=['A207F8A1-ED09-4325-ACE6-C8E26A458FBA','955D26AF-E956-4106-A4EF-2F63304776D9']),
 'figma-1113':dict(key='A207F8A1-ED09-4325-ACE6-C8E26A458FBA', day='2026-11-13', wl0='2026-11-06', wlkeys=['A207F8A1-ED09-4325-ACE6-C8E26A458FBA','955D26AF-E956-4106-A4EF-2F63304776D9']),
 'blizzard-1109':dict(key='E8A75615-1CBA-5DFF-8032-D16BCF234E10', day='2026-11-09', wl0='2026-11-02', wlkeys=['E8A75615-1CBA-5DFF-8032-D16BCF234E10','CF5C61EE-F062-45DF-A32F-E9398E2B4E0D','9C3260E3-AD4C-6719-E0A9-56D21BFB0BCD']),
}
def ts(day,h):
    import datetime as dt
    d=dt.datetime.fromisoformat(day)+dt.timedelta(hours=h); return d.strftime('%Y-%m-%d %H:%M:%S')
def wlsql(c):
    ks="','".join(c['wlkeys'])
    return f"""SELECT di_highest_signature_at_session_created AS h, COUNT(*) AS n
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY
  WHERE public_key IN ('{ks}')
    AND session_last_timestamp >= '{c['wl0']} 00:00:00' AND session_last_timestamp < '{ts(c['day'],6)}'
    AND session_ts >= '{c['wl0']} 00:00:00' AND session_ts < '{c['day']} 00:00:00'
    AND di_dictionary_num_matched_at_session_created = 63
  GROUP BY 1"""
def labsql(c,t0,t1):
    m=int(c['day'][5:7]); d=int(c['day'][8:10])
    return f"""lab AS (SELECT arkose_session_id AS k, MAX_BY(IFF(is_legit_value = 1,'L','N'), ingest_timestamp) AS l
  FROM ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY
  WHERE public_key = '{c['key']}' AND year = 2026 AND ((month = {m} AND day >= {d}) OR month = {m+1})
    AND session_create_timestamp >= '{t0}' AND session_create_timestamp < '{t1}'
  GROUP BY 1),
"""
def sesssql(c,t0,t1):
    return f"""SELECT s.session, s.di_dictionary_num_matched_at_session_created AS d, s.di_highest_signature_at_session_created AS h,
    s.latest_risk_band AS risk, (s.sessions_verified > 0) AS verified, (s.sessions_verify_attempted > 0) AS va,
    (s.was_challenged > 0) AS ch, (s.sessions_solved > 0) AS solved, lab.l AS lab
  FROM ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY s LEFT JOIN lab ON lab.k = s.session
  WHERE s.public_key = '{c['key']}'
    AND s.session_last_timestamp >= '{t0}' AND s.session_last_timestamp < '{ts(c['day'],30)}'
    AND s.session_ts >= '{t0}' AND s.session_ts < '{t1}'"""
O="COUNT(*)||'|'||COUNT_IF(risk='High')||'|'||COUNT_IF(verified)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT COALESCE(solved,FALSE))"
H="COUNT(*)||'|'||COUNT_IF(risk='High')"
G=(", g AS (SELECT r.d, r.risk, r.verified, r.ch, r.solved, COALESCE(r.lab,'-') AS lab, t.*, IFF(t.pg='Mobile','mob','desk') AS md,"
   " IFF(no_score,'n',band4)||IFF(no_score,'n',band_abc)||IFF(no_score,'n',band_2)||IFF(no_score,'n',band_3)||IFF(no_score,'n',band_2r) AS bb,"
   " IFF(t4v AND NOT no_score,'D','p')||IFF(tabc AND NOT no_score,'D','p')||IFF(t2x AND NOT no_score,'D','p')||IFF(t3x AND NOT no_score,'D','p')||IFF(t2r AND NOT no_score,'D','p') AS tt,"
   " IFF(NOT mob2 AND g_ua_dp,'a','')||IFF(NOT mob2 AND va_ua_dp,'v','')||IFF(NOT mob2 AND ar_ua_dp,'r','')||IFF(NOT mob2 AND nwarn_c>=2,'b','') AS ab,"
   " ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(CASE MOD(code3,3) WHEN 1 THEN 'JA4qt' WHEN 0 THEN 'JA4' END, CASE MOD(FLOOR(code3/3),3) WHEN 1 THEN 'UAmaj' WHEN 0 THEN 'UA' END,"
   " IFF(MOD(FLOOR(code3/9),2)=0,'SCR',NULL), IFF(MOD(FLOOR(code3/18),2)=0,'DP',NULL), IFF(MOD(FLOOR(code3/36),2)=0 AND NOT basic,'GL',NULL)),'+') AS diff,"
   " IFF(diff LIKE '%+%','multi',diff) AS dg, LEAST(nfail,2) AS nf2, LEAST(nwarn4,3) AS nw3,"
   " ARRAY_TO_STRING(ARRAY_CONSTRUCT_COMPACT(IFF(g_ua_dp,'UAxDP',NULL), IFF(h_scr_dp,'SCRxDP',NULL), IFF(h_scr_gl,'SCRxGL',NULL), IFF(h_scr_pg,'SCRxPG',NULL), IFF(p_dp_new AND mob2,'DPnew',NULL)),' ') AS fl"
   " FROM sess_raw r JOIN t ON t.h = r.h)\n")
# Output (single pass over g: every session emits one key per section, then one GROUP BY; avoids re-evaluating the pipeline per section)
SK=("ARRAY_CONSTRUCT_COMPACT('X#'||d||'|'||bb, IFF(lab <> '-', 'XL#'||d||'|'||bb||'|'||lab, NULL), 'G3#'||md||'|'||tt||'|'||lab,"
    " IFF(d IN (1,3), 'G1#'||d||'|'||dg||'|'||TRANSLATE(bb,'ABCDn','YYNNN'), NULL),"
    " IFF(tt NOT IN ('ppppp','DDDDD'), 'ADD#'||md||'|'||tt||'|'||ab||'|'||lab, NULL),"
    " IFF((vfix OR vfix_r) AND NOT no_score, 'VF#'||pg||'|'||SPLIT_PART(ua_bm,'/',1)||'|'||s_mj||'|'||wl_mx||'|'||COALESCE(wl_mx_est::VARCHAR,'-')||'|'||IFF(vfix,1,0)||IFF(vfix_r,1,0)||'|'||IFF(g_ua_dp,1,0)||IFF(va_ua_dp,1,0)||IFF(ar_ua_dp,1,0)||'|'||lab, NULL))")
TAIL=(G+", e AS (SELECT x.value::STRING AS kx, risk, verified, ch, solved FROM g, LATERAL FLATTEN("+SK+") x),\n"
      " a AS (SELECT SPLIT_PART(kx,'#',1) AS sec, SPLIT_PART(kx,'#',2)||'|'||COUNT(*)||'|'||COUNT_IF(risk='High')||IFF(sec = 'X', '|'||COUNT_IF(verified)||'|'||COUNT_IF(ch)||'|'||COUNT_IF(ch AND NOT COALESCE(solved,FALSE)), '') AS v FROM e GROUP BY kx)\n"
      "SELECT sec||'#'||LISTAGG(v,';') WITHIN GROUP (ORDER BY v) AS r FROM a GROUP BY sec\n"
      "UNION ALL SELECT 'LAB#'||COUNT(*)||'|'||COUNT_IF(l='L')||'|'||COUNT_IF(l='N') FROM lab\n"
      "UNION ALL SELECT 'WN#'||LISTAGG(pg||'|'||bfam||'|'||mx||'|'||COALESCE(mx_est::VARCHAR,'-')||'|'||fn,';') WITHIN GROUP (ORDER BY pg, bfam) FROM wnew\n")
HDR="""-- Similarity retest (30 Dec 2026): version-safe coarse UA; triggers T0 (v4), T1 (D-20 a+b+c), T2 (T3 + a' version-safe),
-- T3 (T0 + b + c), T2r (exploratory rollout-safe a'r, newest major with >= 5% of the family's whitelist sessions). Core = _core_template_v5.sql.
-- Run: {name}. Key {key}. Sessions created {t0} to {t1} UTC, ALL sessions (no sampling).
-- Whitelist (D-12): distinct Dict 63 signatures with session counts, sessions created {wl0} 00:00 to {day} 00:00 UTC, UNCLEANED, keys: {wlkeys}.
-- Truth data: Snowflake ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY (same table as Athena starfleet_production.truth_data_history, whose view
-- failed on 30 Dec), joined on the full session ID; latest label per session; ingest partitions from the day to the end of the next month.
-- Output: one row per section, 'NAME#' then items joined by ';'. Every item = key fields | n | High (X also | verified | challenged | challenged not solved).
-- Band / trigger strings are 5 letters in the order T0 T1 T2 T3 T2r ('n' = no score; trigger 'D' = Band D by trigger, 'p' = not):
--   X    today dict | bands (all sessions)
--   XL   today dict | bands | label (L/N; labelled sessions only)
--   G3   desk/mob | triggers | label
--   G1   today dict (1/3 only) | single differing field ('multi' = 2+, '' = none) | A/B under T0 T1 T2 T3 T2r (Y/N each)
--   ADD  desk/mob | triggers | parts (a = coarse UAxDP never seen, v = a' version-safe, r = a'r rollout-safe, b = 2+ warnings incl. SCRxGL) | label    (only trigger strings other than all-p / all-D)
--   VF   platform group | browser family | session major | whitelist newest major | newest established major | fix applies, rollout fix
--        applies (1/0 each) | a, a', a'r fire (1/0 each) | label     (sessions where either fix applies)
--   LAB  labels in the window | Legit | Nonlegit       WN  platform group | browser family | newest major | newest established (>= 5%) | whitelist sessions
"""
def main(name, windows):
    c=DAYS[name]
    for h0,h1 in windows:
        t0=ts(c['day'],h0); t1=ts(c['day'],h1)
        sql=HDR.format(name=name,key=c['key'],t0=t0,t1=t1,wl0=c['wl0'],day=c['day'],wlkeys=', '.join(c['wlkeys']))+build(labsql(c,t0,t1), sesssql(c,t0,t1), wlsql(c), TAIL, CUTS)
        tag=f"{name}_{h0:02d}-{h1:02d}"
        open(R+f'q1_main_{tag}.sql','w').write(sql)
        m=execmin(sql); open(SP+f'q1_{tag}_min.sql','w').write(m); print(tag,len(m))
if __name__=='__main__':
    if sys.argv[1]=='sanity': sanity()
    else: main(sys.argv[1], [tuple(map(int,w.split('-'))) for w in sys.argv[2:]])
