"""Rewrites the hand-reviewed 'Pressure recommendations by key' section in page.html.
Edit K below, run `python3 recs.py`, then `python3 build.py page`. Not part of the daily refresh."""
import html, os, re
H = os.path.dirname(os.path.abspath(__file__))
REVIEWED = '15 Dec 2026'
G = 'No good-user labels on this key; '
SDK = G + '0% globally, but few good-user labels come from SDK traffic'
K = [
 ('Payoneer - CLM - Registration - Key 3', 'Payoneer', 'payoneere3ef', [
  ('clear', 'g-spoofing-math-fingerprint-chrome-android-mismatch', 230, 397, '0.14% of Payoneer good users vs 0.7% of fraud (5×)', 'None', 'New copy; Blizzard uses hexogen_defence, sec-level 50'),
  ('test', 'g-header-anomaly-ua-length', 734, 758, '0.2% of Payoneer good users vs 1.3% of fraud (7×)', 'None', 'Low pressure first. Its owner notes false positives on TikTok and Baidu in-app browsers, so check those before raising it'),
  ('test', 'g-email-rule-moderate-mixed-abnormal-handle-composition', 1101, 1250, '0.9% of Payoneer good users vs 2.2% of fraud (2.4×)', 'payoneere3ef-h-rule-moderate-mixed-abnormal-handle-composition, no pressure', 'Low pressure, as on its email-moderate-abnormal-handle-composition copy (wheel, Low)')]),
 ('Blizzard - Production - ROW Registration - Key 2', 'Blizzard Entertainment Inc.', 'blizzard2', [
  ('clear', 'g-email-rule-moderate-mixed-abnormal-handle-composition', 562, 1073, G + '0.3% of good vs 2.0% of fraud globally', 'None', 'New copy, ML_defence medium'),
  ('test', 'g-email-intel-ml-score-very-high-confidence', 979, 4349, G + '0.2% on Figma good users, 8.1% on Payoneer', 'Auto-generated e- telltales only, no pressure', "Copy Figma's (ML_defence); start low and watch the challenge rate")]),
 ('Badoo - Social - Mobile - Production - Key 6', 'Bumble', 'bumble89c5', [
  ('clear', 'g-dp-spoofing-fp-hash-and-fp-missing', 368, 368, G + '0.008% globally', 'Only a narrower combined telltale (ML_defence)', 'New plain copy, ML_defence (its documented default)'),
  ('clear', 'g-fp-encryption-failed-v2-symmetric-key', 325, 325, G + '0% globally', 'None', "Copy Blizzard's (wall, sec-level 70)"),
  ('test', 'g-mobile-sdk-virtualised-device', 47, 58, SDK, 'None', 'Parent flag for emulators and VMs; covers android-x86-runtime (45 missed), so pressure the parent rather than each child'),
  ('test', 'g-mobile-sdk-automated-ui', 33, 37, SDK, 'None', 'Parent flag for ADB automation; covers adb-unheld-device (33 missed)')]),
 ('Bumble - SMS - Mobile - Production - Key 4', 'Bumble', 'bumblecc3f', [
  ('clear', 'g-dp-invalid-resolution', 147, 230, G + '0% globally', 'None', "Copy DigitalOcean's (high_wall)"),
  ('test', 'g-mobile-sdk-ios-device-spoofing', 514, 515, SDK, 'None', 'Owner calls the Paravirtual GPU tell a strong standalone signal; start with that'),
  ('test', 'g-mobile-sdk-virtualised-device', 46, 53, SDK, 'None', 'Parent flag; overlaps ios-device-spoofing, so add it after that one')]),
 ('Badoo - SMS - Web - Production - Key 7', 'Bumble', 'bumble3515', [
  ('clear', 'g-spoofing-math-fingerprint-chrome-android-mismatch', 330, 1017, G + '0.04% globally', 'None (Badoo Key 5 has one)', "Copy Badoo Key 5's (sweatshop_defence)")]),
 ('Badoo - Social - Web - Production - Key 5', 'Bumble', 'bumble85ad', [
  ('clear', 'g-dp-firefox-browser-webkit', 206, 241, G + '0.002% globally', 'None', "Copy DigitalOcean's (high_wall)"),
  ('clear', 'g-reputation-tor', 109, 194, G + '0.008% globally', 'None', "Copy Badoo Key 7's (sweatshop_defence)")]),
 ('Digital Ocean - Account Sign-up - Production Key 2', 'DigitalOcean, Inc.', 'digitalocean2', [
  ('clear', 'g-spoofing-webgl-ios-desktop-gpu', 183, 351, G + '0.02% globally', 'None', 'New copy, high_wall like its other device telltales'),
  ('clear', 'g-dp-spoofing-webgl-ios-mismatch', 51, 80, G + '0.007% globally', 'None', 'New copy, high_wall like its other device telltales'),
  ('clear', 'g-browser-objects-spoofing-chrome', 14, 14, G + '0.14% of good vs 1.2% of fraud on Figma and Payoneer', 'None', 'New copy, high_wall like its other device telltales')]),
 ('Figma - Registration - Production - Key 2', 'Figma', 'figmaa207', [
  ('clear', 'g-browser-objects-spoofing-chrome', 51, 873, '0.19% of Figma good users vs 6.1% of fraud (31×)', 'None', 'New copy, ML_defence like its other copies')]),
 ('Airbnb - Account Lookup - Production Key 6', 'Airbnb Inc.', 'airbnbinc513f', [
  ('clear', 'g-timezone-anomaly-ru', 64, 64, G + '0% globally', 'None', "Copy Figma's (failwhale, Medium). Feed has had no labels since 7 Dec")]),
 ('Hornet - Registration - Web - Production - Key 1', 'Hornet', 'hornet26aa', [
  ('clear', 'g-email-rule-long-subaddress', 23, 103, G + '0.004% globally', 'hornet26aa-h-email-rule-long-subaddress, no pressure', "Add pressure to the existing copy; Hornet Key 2 uses failwhale")]),
 ('ChatAndDate - Social - Web - Production - Key 10', 'Bumble', 'bumblef5bf', [
  ('clear', 'g-spoofing-math-fingerprint-chrome-android-mismatch', 21, 22, G + '0.04% globally', 'Only a narrower td- combined telltale (wall, sec-level 20)', 'New plain copy, wall like the combined one')]),
 ('Docusign - Abuse and Signup - Production - Key 2', 'Docusign Inc', 'docusign1', [
  ('test', 'g-ip-connection-type-velocity-short-term-abuse-wifi-15x', 21, 42, '0 of 8 Docusign good users; 0.001% globally', 'None', 'Low pressure; Docusign uses ML_defence, sec-level 20 on its other IP velocity copy')]),
 ('Hornet - Registration - SDK Android - Production - Key 2', 'Hornet', 'hornet4fdb', [
  ('test', 'g-mobile-sdk-automated-ui', 15, 18, SDK, 'None', 'Parent flag for ADB automation; covers adb-unheld-device (13 missed)')]),
 ('TVN - Login - Prod - Key 27', 'Skydance', 'wbddf78', [
  ('test', 'g-ip-velocity-short-term-abuse-2x', 14, 14, G + '0.04% globally', 'None', 'Low pressure; other keys use ML_defence on their copies')]),
]
def fam(tt):
    if tt.startswith('g-email'): return 'Email intel'
    if tt.startswith('g-mobile-sdk'): return 'Mobile SDK'
    if 'reputation' in tt: return 'Network'
    return 'Device and browser'
e = html.escape
cards = []; tc = tt_ = 0
for name, acct, pre, items in K:
    c = sum(i[2] for i in items if i[0] == 'clear'); t = sum(i[2] for i in items if i[0] == 'test'); tc += c; tt_ += t
    fams = sorted({fam(i[1]) for i in items})
    rows = ''.join(f'<li class="rec {i[0]}"><div><span class="rt {i[0]}">{"Add pressure" if i[0]=="clear" else "Test first"}</span><code>{e(i[1])}</code></div><div class="rn"><b>{i[2]:,}</b> missed of {i[3]:,} fraud hits</div><dl><dt>Good users</dt><dd>{e(i[4])}</dd><dt>Key-level copy today</dt><dd>{e(i[5])}</dd><dt>Suggestion</dt><dd>{e(i[6])}</dd></dl></li>' for i in items)
    cards.append((c + t, f'<article class="kc"><header><h3>{e(name)}</h3><p>{e(acct)} · prefix <code>{e(pre)}-h-</code></p><p class="fam">{"".join(f"<span>{e(f)}</span>" for f in fams)}</p><p class="kt">{c:,} missed fraud behind clear cases · {t:,} behind test-first</p></header><ul>{rows}</ul></article>'))
cards = ''.join(x[1] for x in sorted(cards, key=lambda x: -x[0]))
sec = f'''<section class="band panel" id="recs"><div class="wrap">
<h2>Pressure recommendations by key</h2>
<p class="lede">Strong global telltales with no pressure on the key that fired on fraud we let through: at least 25 missed sessions on the five biggest keys, at least 10 on smaller ones. Grouped by key, showing only the signals each key actually sees: email intel appears only on keys that send email. <b>Add pressure</b>: low or zero hit rate on good users. <b>Test first</b>: good-user impact not measured or the owner flags a risk, so start low and watch the challenge rate. Pressure names copy what the same or a sibling key already uses; they are starting points, not tuned values. Reviewed {REVIEWED}; not refreshed daily.</p>
<div class="figs rf"><div><b>{tc:,}</b><span>missed fraud sessions behind clear cases</span></div><div><b>{tt_:,}</b><span>behind test-first cases</span></div><div><b>{len(K)}</b><span>keys</span></div></div>
<div class="kcs">{cards}</div>
<p class="lede" style="margin-top:20px">Left out on purpose:</p>
<ul class="lede">
<li>Building blocks that are never pressured alone, for example <code>g-mobile-sdk-adb-enabled</code>. Child flags are covered by their parent instead.</li>
<li>Grab Key 1 (no missed fraud) and FlashGap Key 11: no strong unpressured telltale reached 10 missed sessions.</li>
<li>Payoneer's <code>g-email-intel-ml-score-very-high-confidence</code>: it fires on 8.1% of Payoneer good users vs 10.6% of fraud.</li>
<li>Three cases where pressure already exists but fraud still passed: Figma and Payoneer <code>email-disposable-domain</code>, and Figma <code>ml-score-very-high</code>. Check timing first: the truthdata telltale list covers the whole session, so a telltale may have fired after the challenge decision.</li>
</ul>
<p class="lede">The mobile SDK telltales were added on 4 Dec 2026, so they have only a few days of data.</p>
</div></section>
'''
p = os.path.join(H, 'page.html'); s = open(p).read()
i = s.index('<section class="band panel" id="recs">'); j = s.index('</div></section>\n', i) + len('</div></section>\n')
open(p, 'w').write(s[:i] + sec + s[j:])
print(f'{len(K)} keys, {tc} clear, {tt_} test-first')
