"""Builds the Athena SQL for the daily truthdata refresh. Usage: python3 sql.py <name> [keys.json]"""
import json, sys, os
H = os.path.dirname(os.path.abspath(__file__))
EXCLUDE = {'476068BF-9607-4799-B53D-966BE98E2B81', 'A2A14B1D-1AF3-C791-9BBC-EE33CC7A0A6F',  # Roblox, removed on request
           'E2B95E32-21FE-4E68-8BB0-0AB02AC2BCEC'}  # Arkose Command Center Login Key 1, removed on request
FP = ('A207F8A1-ED09-4325-ACE6-C8E26A458FBA', 'E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF')  # Figma Key 2, Payoneer Key 3
TD = "starfleet_production.truth_data_history"
FIN = "starfleet_production.prod_finance_session_lvl_product"
WIN = "ingest_timestamp > date_add('day',-35,current_date) AND session_create_timestamp >= date_add('day',-30,current_date)"
EXCL = ",".join(f"'{k}'" for k in sorted(EXCLUDE))

def lst(keys): return ",".join(f"'{k}'" for k in keys)

def volume():
    return f"""SELECT public_key, count(DISTINCT CASE WHEN is_legit='Nonlegit' THEN arkose_session_id END) nonlegit, count(DISTINCT CASE WHEN is_legit='Legit' THEN arkose_session_id END) legit, cast(date(max(session_create_timestamp)) AS varchar) last_date FROM {TD} WHERE {WIN} AND public_key NOT IN ({EXCL}) GROUP BY 1 ORDER BY 2+3 DESC"""

def funnel(keys):
    kl = lst(keys)
    return f"""WITH t AS (SELECT arkose_session_id, public_key, max(CASE WHEN is_legit='Nonlegit' THEN 1 ELSE 0 END) nonlegit, max(is_verified) ver FROM {TD} WHERE {WIN} AND public_key IN ({kl}) GROUP BY 1,2), f AS (SELECT session, bool_or(session_was_challenged) ch, bool_or(session_was_transparent) tr FROM {FIN} WHERE timestamp >= date_add('day',-31,current_date) AND public_key IN ({kl}) GROUP BY 1) SELECT t.public_key, t.nonlegit, count(*) n, sum(CASE WHEN f.ch THEN 1 ELSE 0 END) ch, sum(CASE WHEN f.ch AND t.ver=1 THEN 1 ELSE 0 END) ch_ver, sum(CASE WHEN f.tr AND NOT f.ch THEN 1 ELSE 0 END) tr, sum(CASE WHEN f.tr AND NOT f.ch AND t.ver=1 THEN 1 ELSE 0 END) tr_ver FROM t LEFT JOIN f ON t.arkose_session_id=f.session GROUP BY 1,2 ORDER BY 1,2"""

def ttrates():
    return f"""WITH t AS (SELECT arkose_session_id, public_key, max(CASE WHEN is_legit='Nonlegit' THEN 1 ELSE 0 END) nl, array_distinct(flatten(array_agg(telltale_list))) tl FROM {TD} WHERE {WIN} AND public_key NOT IN ({EXCL}) GROUP BY 1,2), u AS (SELECT nl, public_key IN ({lst(FP)}) fp, tt FROM t CROSS JOIN UNNEST(tl) AS x(tt) WHERE tt LIKE 'g-%' AND tt <> 'g-sdc-enable') SELECT tt, sum(1-nl) lh, sum(nl) nh, sum(CASE WHEN fp THEN 1-nl ELSE 0 END) l2, sum(CASE WHEN fp THEN nl ELSE 0 END) n2 FROM u GROUP BY 1 HAVING sum(nl) > 0 UNION ALL SELECT '_totals', sum(1-nl), sum(nl), sum(CASE WHEN public_key IN ({lst(FP)}) THEN 1-nl ELSE 0 END), sum(CASE WHEN public_key IN ({lst(FP)}) THEN nl ELSE 0 END) FROM t ORDER BY 3 DESC"""

def gap(keys, cls):
    kl = lst(keys)
    strong = lst([t['tt'] for t in cls if t['tier'] == 'Strong']) or "''"
    mod = lst([t['tt'] for t in cls if t['tier'] == 'Moderate']) or "''"
    return f"""WITH t AS (SELECT arkose_session_id, public_key, array_distinct(flatten(array_agg(telltale_list))) tl FROM {TD} WHERE {WIN} AND public_key IN ({kl}) AND is_legit='Nonlegit' GROUP BY 1,2), f AS (SELECT session FROM {FIN} WHERE timestamp >= date_add('day',-31,current_date) AND public_key IN ({kl}) GROUP BY 1 HAVING bool_or(session_was_transparent) AND NOT bool_or(session_was_challenged)), g AS (SELECT t.public_key, filter(t.tl, x -> x <> 'g-sdc-enable') tl FROM t JOIN f ON t.arkose_session_id=f.session), b AS (SELECT public_key, CASE WHEN contains(tl,'payoneere3ef-c-control-group-allowlist') THEN 'holdout' WHEN cardinality(array_intersect(tl, ARRAY[{strong}]))>0 THEN 'strong' WHEN cardinality(array_intersect(tl, ARRAY[{mod}]))>0 THEN 'moderate' WHEN any_match(tl, x -> x LIKE 'g-%') THEN 'weak' WHEN cardinality(tl)>0 THEN 'keyonly' ELSE 'none' END bucket FROM g) SELECT public_key, bucket, count(*) n FROM b GROUP BY 1,2 ORDER BY 1,2"""

RBA = "arkoselabs.risk_band_assessments"

def fpcheck(keys):
    # Challenged sessions the risk-band model flags as likely false positives (is_fp=1), set against truthdata.
    # Truthdata wins: a Nonlegit label overrides the flag, a Legit label confirms an FP whether flagged or not.
    kl = lst(keys)
    return f"""WITH r AS (SELECT session, public_key, max(is_fp) fp FROM {RBA} WHERE dt >= cast(date_add('day',-31,current_date) AS varchar) AND public_key IN ({kl}) AND was_challenged=1 GROUP BY 1,2), t AS (SELECT arkose_session_id, max(CASE WHEN is_legit='Nonlegit' THEN 1 ELSE 0 END) nl, max(CASE WHEN is_legit='Legit' THEN 1 ELSE 0 END) lg FROM {TD} WHERE session_create_timestamp >= date_add('day',-31,current_date) AND public_key IN ({kl}) GROUP BY 1) SELECT r.public_key, count(*) ch, sum(fp) fp, sum(CASE WHEN fp=1 AND t.nl=1 THEN 1 ELSE 0 END) fp_bad, sum(CASE WHEN fp=1 AND t.lg=1 AND coalesce(t.nl,0)=0 THEN 1 ELSE 0 END) fp_good, sum(CASE WHEN fp=0 AND t.lg=1 AND coalesce(t.nl,0)=0 THEN 1 ELSE 0 END) nofp_good, sum(CASE WHEN fp=0 AND t.nl=1 THEN 1 ELSE 0 END) nofp_bad FROM r LEFT JOIN t ON r.session=t.arkose_session_id GROUP BY 1 ORDER BY 2 DESC"""

if __name__ == '__main__':
    name = sys.argv[1]
    if name == 'volume': print(volume())
    elif name == 'ttrates': print(ttrates())
    else:
        keys = [r['pk'] for r in json.load(open(sys.argv[2]))]
        if name == 'funnel': print(funnel(keys))
        elif name == 'fpcheck': print(fpcheck(keys))
        elif name == 'gap': print(gap(keys, json.load(open(os.path.join(H, '..', 'tt_class.json')))))
