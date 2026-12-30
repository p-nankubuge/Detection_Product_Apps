# Sanity test (retest, 30 Dec 2026)

Executed: `q0_sanity_test.sql` (built by `_scripts/gen.py sanity`): the 14 `spec.md` worked examples on the confirm run's hand-built rows
and toy whitelist, plus 3 version-fix rows (VF1-VF3) and 2 extra whitelist rows (w14 Edge/150 weight 50; w15 Edge/151 weight 1,
on a different screen so it cannot become a closer device for the worked examples). Main cut-offs of this run. Ran in 5 s.

Columns: example | score | bands T0 T1 T2 T3 T2r | failed checks | warnings (T0 view) | a (coarse UAxDP never seen) / v (a', version-safe) /
r (a'r, rollout-safe) | session major > whitelist newest / newest established | F = fix applies, R = rollout variant applies

```
VF1 Chrome158 seenDP|0.850|AAAAA|0|0|---|158>157/157|FR
VF2 Chrome158 newPair|0.850|AADAD|0|0|-vr|158>157/157|FR
VF3 Edge151 thin|0.850|ADDAA|1|0|av-|151>151/150|-R
Windows 1|1.000|AAAAA|0|0|---|157>157/157|--
Windows 2|0.925|AAAAA|0|0|---|157>157/157|--
Windows 3|0.967|AAAAA|0|0|---|157>157/157|--
Windows 4|0.900|AAAAA|0|0|---|157>157/157|--
Windows 5|0.700|BBBBB|0|0|---|157>157/157|--
Windows 6|0.700|BBBBB|0|0|---|157>157/157|--
Windows 7|0.100|DDDDD|0|2|---|>/|--
iOS 1|1.000|AAAAA|0|0|---|26>26/26|--
iOS 2|0.850|AAAAA|0|0|---|26>26/26|--
iOS 3|0.950|AAAAA|0|0|---|26>26/26|--
iOS 4|0.850|AAAAA|0|0|---|26>26/26|--
iOS 5|0.950|AAAAA|0|0|---|26>26/26|--
iOS 6|0.900|AAAAA|0|0|---|26>26/26|--
iOS 7|0.150|DDDDD|1|0|---|>/|--
```

**Result: pass.** All 14 worked-example scores and bands match `spec.md` (Windows 1.00 A / 0.93 A / 0.97 A / 0.90 A / 0.70 B / 0.70 B / 0.10 D;
iOS 1.00 A / 0.85 A / 0.95 A / 0.85 A / 0.95 A / 0.90 A / 0.15 D) under all five triggers.
Version-fix rows behave as designed:
- VF1: Chrome 158 (newer than the newest whitelisted, 157) on device_params seen with Chrome 157: compared as Chrome 157, pair seen, no change (A everywhere).
- VF2: Chrome 158 on device_params only ever seen with Firefox: before the fix the pair check could not run (Chrome 158 never seen, so neutral);
  compared as Chrome 157 the coarse pair is never seen, so T2 and T2r put it in D. **The requested fix can add Band D, not only remove it.**
- VF3: Edge 151 is on the whitelist (1 session) but thin next to Edge 150 (50): the requested fix does not apply (151 is not newer than the newest),
  so T1 and T2 put it in D; only the rollout-safe variant (newest major with >= 5% share = 150) treats it as neutral (T2r A).

A first run had w15 on the same screen as the worked examples, which made it a closer device for "Windows 6" (0.75 instead of 0.70; band B
unchanged); w15 was moved to another screen and the test re-run. The result above is the re-run.

**Re-run with the lookup-based closest-device search (v5, used for all real-traffic queries):** identical output, all 17 rows
unchanged (scores, bands, flags), 6 s.
