"""STEP 5 · Build the mismatch section for the spike-scan SOC action pack.
python3 mismatch_pack.py --tsv data/daily_allkeys_<D>_win.tsv --keys data/keys_scan.txt --notes data/mismatch_notes_<D>.json \
    --win "<from> -> <to>" --today <D-1> --out ../spike_scan/data/mismatch_<D>.json
Episodes come from triage.py (merge <=6h, label by verified rate). Notes add the session-time verdict
(who / leak / coverage) from sql/05_profile_episode.sql; an episode without a note keeps the automatic label
and is marked 'not profiled'. Notes match on key prefix + a pair substring + (optional) start 'MM-DD HH'."""
import argparse, json
from triage import parse, episodes, SCALE

ap = argparse.ArgumentParser()
for f in ("--tsv", "--keys", "--notes", "--win", "--today", "--out"):
    ap.add_argument(f, required=f != "--notes")
a = ap.parse_args()
names = dict(l.strip().split("|", 1) for l in open(a.keys) if l.strip())
notes = json.load(open(a.notes)) if a.notes else {}
out = []
for line in open(a.tsv):
    if not line.strip():
        continue
    pk, packed = line.rstrip("\n").split("\t")
    eps = episodes(parse(packed))
    for e in eps:
        start = e["start"].strftime("%m-%d %H")
        note = next((n for n in notes.get("episodes", []) if pk.startswith(n["key"]) and n["pair"] in e["pair"]
                     and n.get("start", start) == start), None)
        out.append(dict(key=pk, key_name=names.get(pk, pk), check=e["type"], pair=e["pair"],
                        start=e["start"].strftime("%Y-%m-%d %H:00"), end=e["end"].strftime("%Y-%m-%d %H:00"), hours=e["hours"],
                        est_sessions=e["n"] * SCALE, verified=round(e["ver_rate"], 3), peak_share=round(e["peak_share"], 3),
                        auto_label=e["label"], recent=e["end"].strftime("%Y-%m-%d") >= a.today,
                        earlier=sum(1 for x in eps if x["pair"] == e["pair"] and x["start"] < e["start"]),
                        verdict=(note or {}).get("verdict", "not profiled"), evidence=(note or {}).get("evidence", ""),
                        action=(note or {}).get("action", "")))
order = {"getting through": 0, "suspicious": 1, "monitor": 2, "not profiled": 3, "mostly blocked": 4, "benign": 5}
out.sort(key=lambda r: (order.get(r["verdict"], 3), -r["est_sessions"]))
json.dump(dict(window=a.win, keys_scanned=len(names), episodes=out, flags=notes.get("flags", []),
               method=notes.get("method", []), changes=notes.get("changes", [])), open(a.out, "w"), indent=1)
print("wrote", a.out, len(out), "episodes")
