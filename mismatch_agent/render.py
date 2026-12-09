"""Fill a SQL template and print it on one line, ready to paste into execute_sql.
Usage: python3 render.py sql/03_detect_mismatch.sql key=... ts_from=... ts_to=... sample_pct=1 min_n=10 min_share=0.05 min_lift=10"""
import re, sys, pathlib
tpl = pathlib.Path(sys.argv[1]).read_text()
params = dict(a.split("=", 1) for a in sys.argv[2:])
sql = "\n".join(re.sub(r"--.*$", "", l) for l in tpl.format(**params).splitlines())
print(" ".join(sql.split()))
