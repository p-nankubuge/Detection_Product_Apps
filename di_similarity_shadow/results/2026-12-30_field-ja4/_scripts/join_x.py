# Local join of Athena truth-data label prefixes (scratchpad) to the Snowflake reverse-route export (X rows, scratchpad).
# X row: day|code|flagged sessions|flagged sessions with a shared prefix|base64(3-byte prefixes of unique-prefix flagged sessions)|hex list of shared prefixes
# Usage: python3 join_x.py X_FILE DAY LABEL_FILE [LABEL_FILE...]   -> prints aggregated rows only (no session data):
#   L|day|code|flagged|legit_matched|nonlegit_matched|labels_on_shared_prefix
#   T|day|labels L|labels N|matched L|matched N|on shared flagged prefix|unflagged (remainder, includes ~0.5% possible shared-prefix noise)
import sys, base64, collections
xf, day, labfiles = sys.argv[1], sys.argv[2], sys.argv[3:]
lab = {}
for lf in labfiles:
    for line in open(lf):
        line = line.strip()
        if line: lab[line[2:]] = line[0]
pref = {}; amb = {}; rows = []
for line in open(xf):
    p = line.rstrip('\n').split('|')
    if p[0] != 'X' or p[1] != day: continue
    _, d, code, n, na, b64, ambl = p[:7]
    hx = base64.b64decode(b64).hex() if b64 else ''
    ids = [hx[i:i+6] for i in range(0, len(hx), 6)]
    assert len(ids) + int(na) == int(n), (code, len(ids), n, na)
    for h in ids: pref[h] = code
    for h in (ambl.split(',') if ambl else []): amb[h] = code
    rows.append((code, int(n)))
cnt = collections.Counter(); ambc = collections.Counter()
for h, l in lab.items():
    if h in pref: cnt[(pref[h], l)] += 1
    elif h in amb: ambc[amb[h]] += 1
for code, n in sorted(rows):
    print(f"L|{day}|{code}|{n}|{cnt[(code,'L')]}|{cnt[(code,'N')]}|{ambc[code]}")
tl = sum(1 for v in lab.values() if v == 'L'); tn = len(lab) - tl
ml = sum(v for (c, l), v in cnt.items() if l == 'L'); mn = sum(v for (c, l), v in cnt.items() if l == 'N')
print(f"T|{day}|{tl}|{tn}|{ml}|{mn}|{sum(ambc.values())}|{len(lab) - ml - mn - sum(ambc.values())}")
