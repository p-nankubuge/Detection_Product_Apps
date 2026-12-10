"""STEP 3 (all keys) · run triage.py's episode logic per key and print one summary.
python3 triage_all.py data/daily_allkeys_<date>.tsv data/keys_top35.txt --today 2026-12-09
Input TSV: public_key <TAB> packed cell from sql/04_detect_mismatch_all_keys.sql.
Adds: 'today' flag (episode overlaps the scan day) and 'recurring' (same pair also alerted earlier in the window)."""
import argparse
from datetime import datetime
from triage import parse, episodes, SCALE

ap = argparse.ArgumentParser(); ap.add_argument("tsv"); ap.add_argument("keys"); ap.add_argument("--today", required=True)
a = ap.parse_args()
names = dict(l.strip().split("|", 1) for l in open(a.keys) if l.strip())
today = datetime.fromisoformat(a.today)
print("| key | start (UTC) | hours | pair | est. sessions | verified | label | today | earlier episodes |\n|---|---|---|---|---|---|---|---|---|")
for line in open(a.tsv):
    if not line.strip(): continue
    pk, packed = line.rstrip("\n").split("\t")
    eps = episodes(parse(packed))
    for e in eps:
        prior = sum(1 for x in eps if x["pair"] == e["pair"] and x["start"] < e["start"])
        is_today = e["end"] >= today
        print(f"| {names.get(pk, pk)} | {e['start']:%b %d %H:00} | {e['hours']} | {e['type']}: {e['pair']} | "
              f"{e['n']*SCALE:,} | {e['ver_rate']:.0%} | {e['label']} | {'yes' if is_today else ''} | {prior} |")
