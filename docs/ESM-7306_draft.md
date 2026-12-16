# ESM-7306: DoorDash Email Intelligence backtest (Dec 9-15, 2026), DRAFT

## Match rates (domain signals only)

| File | Sign-ups | `g-email-disposable-domain` | `g-email-grp-bad-domain` |
|---|---|---|---|
| mx_portal | 695 | 81 (11.7%) | 83 (11.9%) |
| ssmo | 1,982 | 69 (3.5%) | 113 (5.7%) |
| dxweb | 70,980 | 343 (0.48%) | 401 (0.56%) |
| All | 73,657 | 493 (0.67%) | 597 (0.81%) |

Daily rates are in the "Match rates" tab. 12 Dec is the attack day: 29% of mx_portal and 16% of ssmo sign-ups matched.

## Which category each domain falls into

`g-email-grp-bad-domain` = disposable OR domain risk (high/medium) OR recent domain (high/medium) OR malicious MX IP OR denylisted. A domain can fall into more than one category. Production results for each domain are listed below; categories marked **[pending]** need the per-row `TriggeredRules` from the backtest.

### Disposable (58 domains)
- **Temp-mail:** euploading.com, costcrown.com, kosave.com, knyda.com, woodkeys.com, 5ivedom.com, mirafone.com, guerrillamailblock.com, mailinator.com, getnada.com, dropmail.me, fldubai.com, digdig.org, fusioninbox.com, necub.com, gmail10p.com, instmail.uk, instaddr.uk, instaddr.ch, boxfi.uk, kywa.uk, adadad.uk, send4.uk, mail4.uk, sendapp.uk, bangban.uk
- **Lookalike / typo domains:** gamil.com, gnail.com, gimail.com, gmil.com, gmaol.com, gmaiil.com, gmaail.com, agmail.com, jmail.com, gmail.com.com, yahoo.com.com, hotmai.com, iclod.com, iclond.com, iclound.com, icloued.com, icloud.cm, 23/64/67/68/78/80/81/93/123/150/2003/2011gmail.com
- **Privacy alias services:** passinbox.com (Proton Pass), sudomail.com
- **Tagged disposable in error:** embarqmail.com (CenturyLink/Brightspeed ISP mailbox). Arkose will correct this.

### Malicious MX IP (13 domains)
euploading.com, costcrown.com, kosave.com, knyda.com, woodkeys.com, 5ivedom.com, mirafone.com, guerrillamailblock.com, mailinator.com, getnada.com, dropmail.me, fldubai.com, 317gmail.com. All are also disposable except 317gmail.com.

### Domain denied (1)
mailinator.com (also disposable and malicious MX IP)

### Domain risk score: proximity to known bad domains, malware, phishing
- **High (70+):** gmeil.com, iclud.com, gmaol.com, gmaiil.com, gmaail.com, jmail.com, gmil.com, iclound.com, iclond.com, dropmail.me, digdig.org, instaddr.ch, mail.grokbot.com, gmail.co.com, hotml.com, live.cm, gmaio.com (phishing 27), boxfi.uk / kywa.uk / adadad.uk (malware), the `.uk` temp-mail set (91), most NNgmail.com (100)
- **Medium (40-69):** euploading.com (53), costcrown/kosave/knyda/woodkeys/5ivedom/mirafone (54), gmail10p.com (50, phishing 13), agmail.com (51), icloud.cm (48), icloued.com (53), fldubai.com (53), getnada.com (53), 123gmail.com (57), 150/2011/317gmail.com (46)

### Recently registered domain (54 domains under 1 year old; 45 under 60 days)
Domain age in days at sign-up is shown in brackets.

- **ssmo: 37 domains, all 1 sign-up each. These look like merchants' own new business domains:** pizzadouglass.com (2), phocafe.ca (5), arepastina.com (6), bionicossofia.casa (6), priscillasvegancookies.com (7), garciastaqueriagilroy.com (7), breakfastfoundry.com (8), eliatw.com (9), thegrazingdahlia.com (9), lolosgyrokitchenandmore.com (10), ellyslapatrona.com (11), eatferro.com (12), brightsidecafepgh.com (13), bishkekshawerma.com (13), market2789.com (14), thelittlepizzashopofstaug.com (15), theartisanspantryfamily.com (24), thechaicornerkitchen.com (24), thelabsales.com (26), panchitoslemoore.com (28), lordofthewings.restaurant (28), bickfordfoods.com (29), kalyecantina.com (34), islandcornergrill.com (36), hunnyspizza.com (36), californiachickenandgyro.com (39), dencoffeemn.com (41), kevajuicelhc.com (43), sweetandsqueezedsisters.org (44), enssupplycompany.com (47), chearg.com (48), donalolacompany.com (49), caribbeanroses.com (49), wickeddovebeverages.com (50), aristonbrunch.com (54), fireandfry.com (55), firstfruitscafe.org (104)
- **mx_portal:** xoilachuoi.us (16, junk/spam domain), sayfanicoppell.com (354, restaurant)
- **dxweb:** brotherscargovanlogistics.com (2), mightymenweb.com (15), bamboxedandloaded.com (33), aapexart.com (38), coltfinancial.net (47), shorelinehp.net (49), **perumaxnet.com (54, 6 sign-ups from one new domain)**, mynichegate.com (59), robbdoyle.com (95), driverhteam.com (143), savatv.com (154), kywa.uk (210, malware, also disposable), iteropmail.com (286), 25icloud.com (303), 371gmail.com (313)
- No domain age returned: instaddr.ch, ilritrovo.com.au (ssmo)

Note: across all sign-ups, 181 used domains under 1 year old but were **not** flagged. The recent-domain rules only fire when the new domain also carries risk, so new domains are not flagged on age alone.

### No valid MX record (domain can't receive mail)
gimail.com, icloud.cm, gmail.co.com, mail.grokbot.com. This is **not** currently part of `g-email-grp-bad-domain`; listed for information.

## What this means for (a) vs (b)

- **mx_portal:** 82 of 83 bad-domain matches are temp-mail. Blocking on any bad domain (a) is low-risk.
- **ssmo:** about 44 of 113 bad-domain matches (39%) look like merchants using their own new restaurant domain. Most don't match the disposable signal. Use (b), or (a) on disposable only.
- **dxweb:** about 40% of matches are lookalike domains (real customers who mistyped, but on risky domains). Use (b), or prompt the user to re-enter their email.

Option (b) itself can't be backtested from this CSV (no session IDs or Artex/Cairn/agentic flags). DoorDash would need to join these domain matches to their own signals.

## Internal follow-ups (Arkose, DETCORE-4062)
- Separate the domain risk score (proximity, malware, phishing) out of the high-risk-domain rule into its own flags: high at 70+ and medium at 40-69 (validated in Dataswan, 7-day backtest done).
- Remove embarqmail.com from the disposable list.
- Consider invalid MX as its own category.
