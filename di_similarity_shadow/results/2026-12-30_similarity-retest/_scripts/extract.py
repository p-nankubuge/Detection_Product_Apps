# Extract the q1_main results (aggregated section rows only, no session IDs) from this agent's transcript, since the Superset tool
# returns results only into the conversation. Writes q1_main_<run>_result.txt per run (identified by key + session window in the SQL).
import json, sys, re, glob, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
src = sys.argv[1]
runs = {}
for line in open(src):
    try: obj = json.loads(line)
    except Exception: continue
    def walk(o):
        if isinstance(o, dict):
            for v in o.values(): yield from walk(v)
        elif isinstance(o, list):
            for v in o: yield from walk(v)
        elif isinstance(o, str): yield o
    for s in walk(obj):
        if s.startswith('{"success":true') and 'LAB#' in s:
            try: r = json.loads(s)
            except Exception: continue
            sql = r['statements'][0]['original_sql']
            key = re.search(r"WHERE s\.public_key = '([0-9A-F-]+)'", sql).group(1)
            a, b = re.search(r"s\.session_ts >= '([^']+)' AND s\.session_ts < '([^']+)'", sql).groups()
            name = {'A207':'figma','E8A7':'blizzard'}[key[:4]] + '-' + a[5:7] + a[8:10] + '_' + a[11:13] + '-' + ('24' if b[11:13]=='00' else b[11:13])
            runs[name] = (a, b, [x['R'] for x in r['rows']], r.get('execution_time'))
for name, (a, b, rows, t) in runs.items():
    with open(R + f'q1_main_{name}_result.txt', 'w') as f:
        f.write(f"# Raw output of q1_main_{name}.sql: sessions created {a} to {b} UTC; ran in {t:.0f} s. Aggregated counts only (no session IDs).\n")
        for x in sorted(rows): f.write(x + '\n')
    print(name, len(rows))
