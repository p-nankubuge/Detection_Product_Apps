# Blizzard 9 Nov: what the 188 extra "step 2" sessions are (31 Dec 2026)

## Question

In the layered run (`layers_value_add.md`), adding single-field rules on Blizzard ROW Registration K2 (9 Nov) flagged 188 sessions that similarity did not put in Band D. Only 3.2% of them were High risk. What are they?

## Answer

| Similarity band | Single-field rules that fired | Sessions | High risk | Verified | Fraud-labelled |
|---|---|---:|---:|---:|---:|
| A | D2b (unusual navigator platform), G9 (no WebGL), C2a (0 touch points but touch events on) | 180 | 0 | 180 | 0 |
| A | G9, UV8 | 1 | 1 | 0 | 0 |
| B | UK2, UV9, UK4, V3 (Firefox version / Gecko mismatches) | 5 | 5 | 0 | 0 |
| C | UK4, V1, UV8 | 2 | 0 | 2 | 0 |

(Plus 45 sessions already in Band D, not part of the 188.)

**The 180 are all Nintendo Switch consoles** using the built-in Nintendo browser (`Mozilla/5.0 (Nintendo Switch; WebApplet) ... NintendoBrowser/5.x`), OS "Nintendo", Dict 63, screens 1280×720 or 1920×1080. The Switch really does report:
- navigator platform `unknown` (D2b),
- no WebGL (G9),
- 0 max touch points but touch events supported (C2a).

So these three rules misfire on a real device. Similarity scored them Band A (seen often in the key's Dict 63 traffic), which is correct. Blizzard is a games company, so Switch traffic is expected.

## Proposed fix (not applied)

Add the Nintendo Switch browser as a known-console exception, like PlayStation 4/5 already in the D2b allow-list:
- D2b: allow platform `unknown` when the UA contains `Nintendo Switch` and the OS is `Nintendo`.
- G9 and C2a: skip when the UA contains `Nintendo Switch` and the OS is `Nintendo`.

Spoofing risk: a bot could copy the Switch UA, but then it must also match the Switch screen, device_params and JA4 to stay in Band A. Similarity would catch a copy that doesn't.

## Files

- `q7a_blizzard_single_rules.sql`: field verdicts plus fired single-field rules per session (stored result `01c96ec4-0104-9f42-0011-84cf33e2e5f6`, 73,502 sessions).
- `q7b_blizzard_step2_rules.sql`: similarity band × fired rules for sessions with single-field verdict Bad.
- `_scripts/gen_bz_step2.py`: builds q7b.
- The device breakdown query (signature parts × count) was run ad hoc on the stored q7a result. Its result is the table above.
