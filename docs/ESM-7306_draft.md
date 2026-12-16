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

### Domain risk score: proximity, malware, phishing, spam (every domain, nothing dropped)
Scores are 0-100 and come from production `EMAIL__DOMAIN_RISK_SCORE_COMPONENTS` over the last 7 days. Proximity is how close the domain is to known bad domains; 100 means 100% close. Bands use the proposed thresholds: **High** 70+, **Medium** 40-69, **Low** under 40.

**Summary (136 domains)**
- **High (70+): 35 domains.** Almost all are proximity-driven: 30 at proximity 91-100 with no malware or phishing score.
- **Medium (40-69): 17 domains.** All are proximity 46-57.
- **Low (<40): 14 domains.** These include temp-mail that only the disposable or MX IP rules catch: mailinator.com (13), guerrillamailblock.com (19), fusioninbox.com (38), necub.com (20), sudomail.com (15) and passinbox.com (0).
- **No production score (n/s): 70 domains.** They weren't in production Email Intel traffic in the last 7 days. Most are ssmo restaurant domains and rare dxweb domains.

**Domains with a malware, phishing or spam score (5)**
- kywa.uk: malware 72, phishing 40, spam 11, proximity 91
- gmaio.com: malware 16, phishing 27, spam 1, proximity 100
- gmail10p.com: malware 3, phishing 13, spam 46, proximity 50
- boxfi.uk: malware 6, phishing 6, spam 5, proximity 91
- adadad.uk: malware 5, phishing 3, spam 2, proximity 91
- necub.com (malware 12, phishing 7, spam 1) also has these scores, but it is in the Low band at 20 overall.

None of these flags fire on their own today. Proximity, malware and phishing only feed the overall score, which is checked by `high_risk_domain` (90+) and `med_risk_domain` (75-89). Both of those rules also need a volume spike.

**Anomaly:** gmaail.com has proximity 16 but an overall score of 100.

**Full table** (sorted by sign-ups; n/s = not seen in production in the last 7 days)

| Domain | Total | mx_portal | ssmo | dxweb | Proximity | Malware | Phishing | Spam | Risk score | Band (40/70) | Age (days) | MX valid | MX IP malicious |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| euploading.com | 190 | 71 | 58 | 61 | 53 | 0 | 0 | 0 | 53 | Medium | 7479 | Yes | Yes |
| instmail.uk | 54 | 0 | 0 | 54 | 91 | 0 | 0 | 0 | 91 | High | 1371 | Yes |  |
| boxfi.uk | 39 | 0 | 0 | 39 | 91 | 6 | 6 | 5 | 91 | High | 765 | Yes |  |
| gimail.com | 29 | 0 | 0 | 29 | 15 | 0 | 0 | 0 | 15 | Low | 8400 | No |  |
| gamil.com | 26 | 0 | 4 | 22 | 8 | 0 | 0 | 0 | 8 | Low | 10397 | Yes |  |
| instaddr.ch | 21 | 0 | 0 | 21 | 100 | 0 | 0 | 0 | 100 | High | - | Yes |  |
| gmeil.com | 16 | 0 | 0 | 16 | 100 | 0 | 0 | 0 | 100 | High | 4210 | Yes |  |
| iclud.com | 15 | 0 | 0 | 15 | 100 | 0 | 0 | 0 | 100 | High | 5697 | Yes |  |
| guerrillamailblock.com | 13 | 7 | 0 | 6 | 19 | 0 | 0 | 0 | 19 | Low | 6498 | Yes | Yes |
| gnail.com | 10 | 0 | 0 | 10 | 11 | 0 | 0 | 0 | 11 | Low | 8435 | Yes |  |
| iclod.com | 10 | 0 | 0 | 10 | 19 | 0 | 0 | 0 | 19 | Low | 8116 | Yes |  |
| send4.uk | 8 | 0 | 0 | 8 | 91 | 0 | 0 | 0 | 91 | High | 1064 | Yes |  |
| gmail10p.com | 6 | 0 | 0 | 6 | 50 | 3 | 13 | 46 | 50 | Medium | 1510 | Yes |  |
| perumaxnet.com | 6 | 0 | 0 | 6 | n/s | n/s | n/s | n/s | n/s | n/s | 54 | n/s |  |
| hotmai.com | 5 | 0 | 0 | 5 | 0 | 0 | 0 | 0 | 0 | Low | 10609 | Yes |  |
| embarqmail.com | 4 | 0 | 0 | 4 | 0 | 0 | 0 | 0 | 0 | Low | 7540 | Yes |  |
| knyda.com | 4 | 0 | 0 | 4 | 54 | 0 | 0 | 0 | 54 | Medium | 3044 | Yes | Yes |
| mail.euploading.com | 4 | 0 | 0 | 4 | n/s | n/s | n/s | n/s | n/s | n/s | 7479 | n/s |  |
| gmail.com.com | 3 | 0 | 0 | 3 | 15 | 0 | 0 | 0 | 15 | Low | 11571 | Yes |  |
| gmil.com | 3 | 0 | 0 | 3 | 100 | 0 | 0 | 0 | 100 | High | 9939 | Yes |  |
| jmail.com | 3 | 0 | 0 | 3 | 100 | 0 | 0 | 0 | 100 | High | 11154 | Yes |  |
| urbantreat.org | 3 | 0 | 3 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 422 | n/s |  |
| 5ivedom.com | 2 | 0 | 1 | 1 | 54 | 0 | 0 | 0 | 54 | Medium | 8143 | Yes | Yes |
| agmail.com | 2 | 0 | 0 | 2 | 51 | 0 | 0 | 0 | 51 | Medium | 9386 | Yes |  |
| digdig.org | 2 | 0 | 2 | 0 | 100 | 0 | 0 | 0 | 100 | High | 2182 | Yes |  |
| fldubai.com | 2 | 0 | 2 | 0 | 53 | 0 | 0 | 0 | 53 | Medium | 6748 | Yes | Yes |
| gmail.co.com | 2 | 0 | 0 | 2 | 100 | 0 | 0 | 0 | 100 | High | 4183 | No |  |
| gmaio.com | 2 | 0 | 0 | 2 | 100 | 16 | 27 | 1 | 100 | High | 8294 | Yes |  |
| gmaol.com | 2 | 0 | 0 | 2 | 100 | 0 | 0 | 0 | 100 | High | 8294 | Yes |  |
| instaddr.uk | 2 | 0 | 0 | 2 | 91 | 0 | 0 | 0 | 91 | High | 1674 | Yes |  |
| mail.grokbot.com | 2 | 0 | 0 | 2 | 100 | 0 | 0 | 0 | 100 | High | 2579 | No |  |
| mirafone.com | 2 | 0 | 0 | 2 | 54 | 0 | 0 | 0 | 54 | Medium | 6321 | Yes | Yes |
| passinbox.com | 2 | 0 | 0 | 2 | 0 | 0 | 0 | 0 | 0 | Low | 1404 | Yes |  |
| 101gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3534 | n/s |  |
| 123gmail.com | 1 | 0 | 0 | 1 | 57 | 0 | 0 | 0 | 57 | Medium | 4436 | Yes |  |
| 150gmail.com | 1 | 0 | 0 | 1 | 46 | 0 | 0 | 0 | 46 | Medium | 3367 | Yes |  |
| 1990gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3368 | n/s |  |
| 2003gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3353 | Yes |  |
| 2011gmail.com | 1 | 0 | 0 | 1 | 46 | 0 | 0 | 0 | 46 | Medium | 3534 | Yes |  |
| 223gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3367 | n/s |  |
| 23gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 4699 | Yes |  |
| 25icloud.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 303 | n/s |  |
| 317gmail.com | 1 | 0 | 0 | 1 | 46 | 0 | 0 | 0 | 46 | Medium | 3466 | Yes | Yes |
| 363gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3232 | n/s |  |
| 371gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 313 | n/s |  |
| 64gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3589 | Yes |  |
| 67gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3589 | Yes |  |
| 68gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3592 | Yes |  |
| 6gamil.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 700 | n/s |  |
| 78gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3603 | Yes |  |
| 80gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3597 | Yes |  |
| 81gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3597 | Yes |  |
| 93gmail.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3592 | Yes |  |
| 94gmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3589 | n/s |  |
| aapexart.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 38 | n/s |  |
| adadad.uk | 1 | 0 | 0 | 1 | 91 | 5 | 3 | 2 | 91 | High | 577 | Yes |  |
| airsmtp.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 1757 | n/s |  |
| arepastina.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 6 | n/s |  |
| aristonbrunch.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 54 | n/s |  |
| bamboxedandloaded.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 33 | n/s |  |
| bangban.uk | 1 | 0 | 0 | 1 | 91 | 0 | 0 | 0 | 91 | High | 1213 | Yes |  |
| bickfordfoods.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 29 | n/s |  |
| bionicossofia.casa | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 6 | n/s |  |
| bishkekshawerma.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 13 | n/s |  |
| biteandgo.net | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 691 | n/s |  |
| breakfastfoundry.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 8 | n/s |  |
| brightsidecafepgh.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 13 | n/s |  |
| brotherscargovanlogistics.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 2 | n/s |  |
| californiachickenandgyro.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 39 | n/s |  |
| caribbeanroses.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 49 | n/s |  |
| chearg.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 48 | n/s |  |
| coltfinancial.net | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 47 | n/s |  |
| costcrown.com | 1 | 0 | 0 | 1 | 54 | 0 | 0 | 0 | 54 | Medium | 1942 | Yes | Yes |
| dencoffeemn.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 41 | n/s |  |
| donalolacompany.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 49 | n/s |  |
| driverhteam.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 143 | n/s |  |
| dropmail.me | 1 | 1 | 0 | 0 | 100 | 0 | 0 | 0 | 100 | High | 4969 | Yes | Yes |
| eatferro.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 12 | n/s |  |
| eliatw.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 9 | n/s |  |
| ellyslapatrona.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 11 | n/s |  |
| enssupplycompany.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 47 | n/s |  |
| fireandfry.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 55 | n/s |  |
| firstfruitscafe.org | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 104 | n/s |  |
| fusioninbox.com | 1 | 0 | 0 | 1 | 38 | 0 | 0 | 0 | 38 | Low | 919 | Yes |  |
| garciastaqueriagilroy.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 7 | n/s |  |
| getnada.com | 1 | 1 | 0 | 0 | 53 | 0 | 0 | 0 | 53 | Medium | 3669 | Yes | Yes |
| gilmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 7502 | n/s |  |
| gimaill.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 3470 | n/s |  |
| gmaail.com | 1 | 0 | 0 | 1 | 16 | 0 | 0 | 0 | 100 | High | 8295 | Yes |  |
| gmaiil.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 8295 | Yes |  |
| hotml.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 10579 | Yes |  |
| hunnyspizza.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 36 | n/s |  |
| iclond.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 5486 | Yes |  |
| icloud.cm | 1 | 0 | 0 | 1 | 48 | 0 | 0 | 0 | 48 | Medium | 3518 | No |  |
| icloued.com | 1 | 0 | 0 | 1 | 53 | 0 | 0 | 0 | 53 | Medium | 5710 | Yes |  |
| iclound.com | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 5426 | Yes |  |
| ilritrovo.com.au | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | - | n/s |  |
| islandcornergrill.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 36 | n/s |  |
| iteropmail.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 286 | n/s |  |
| kalyecantina.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 34 | n/s |  |
| kevajuicelhc.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 43 | n/s |  |
| kosave.com | 1 | 0 | 0 | 1 | 54 | 0 | 0 | 0 | 54 | Medium | 1948 | Yes | Yes |
| kywa.uk | 1 | 0 | 0 | 1 | 91 | 72 | 40 | 11 | 91 | High | 210 | Yes |  |
| lhatc.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 503 | n/s |  |
| live.cm | 1 | 0 | 0 | 1 | 100 | 0 | 0 | 0 | 100 | High | 3024 | Yes |  |
| lolosgyrokitchenandmore.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 10 | n/s |  |
| lordofthewings.restaurant | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 28 | n/s |  |
| mail4.uk | 1 | 0 | 0 | 1 | 91 | 0 | 0 | 0 | 91 | High | 943 | Yes |  |
| mailinator.com | 1 | 1 | 0 | 0 | 13 | 0 | 0 | 0 | 13 | Low | 8568 | Yes | Yes |
| market2789.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 14 | n/s |  |
| mightymenweb.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 15 | n/s |  |
| mynichegate.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 59 | n/s |  |
| necub.com | 1 | 0 | 0 | 1 | 20 | 12 | 7 | 1 | 20 | Low | 516 | Yes |  |
| nemomo.org | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 457 | n/s |  |
| panchitoslemoore.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 28 | n/s |  |
| pasturekitchen.co | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 500 | n/s |  |
| phocafe.ca | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 5 | n/s |  |
| pizzadouglass.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 2 | n/s |  |
| priscillasvegancookies.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 7 | n/s |  |
| robbdoyle.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 95 | n/s |  |
| savatv.com | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 154 | n/s |  |
| sayfanicoppell.com | 1 | 1 | 0 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 354 | n/s |  |
| sendapp.uk | 1 | 0 | 1 | 0 | 91 | 0 | 0 | 0 | 91 | High | 1187 | Yes |  |
| shorelinehp.net | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 49 | n/s |  |
| sudomail.com | 1 | 0 | 1 | 0 | 15 | 0 | 0 | 0 | 15 | Low | 4833 | Yes |  |
| sweetandsqueezedsisters.org | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 44 | n/s |  |
| theartisanspantryfamily.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 24 | n/s |  |
| thechaicornerkitchen.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 24 | n/s |  |
| thegrazingdahlia.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 9 | n/s |  |
| thelabsales.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 26 | n/s |  |
| thelittlepizzashopofstaug.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 15 | n/s |  |
| websend.net | 1 | 0 | 0 | 1 | n/s | n/s | n/s | n/s | n/s | n/s | 1582 | n/s |  |
| wickeddovebeverages.com | 1 | 0 | 1 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 50 | n/s |  |
| woodkeys.com | 1 | 0 | 0 | 1 | 54 | 0 | 0 | 0 | 54 | Medium | 6687 | Yes | Yes |
| xoilachuoi.us | 1 | 1 | 0 | 0 | n/s | n/s | n/s | n/s | n/s | n/s | 16 | n/s |  |
| yahoo.com.com | 1 | 0 | 0 | 1 | 13 | 0 | 0 | 0 | 13 | Low | 11571 | Yes |  |

### Recently registered domain (54 domains under 1 year old; 45 under 60 days)
Domain age in days at sign-up is shown in brackets.

- **ssmo: 37 domains, all 1 sign-up each. These look like merchants' own new business domains:** pizzadouglass.com (2), phocafe.ca (5), arepastina.com (6), bionicossofia.casa (6), priscillasvegancookies.com (7), garciastaqueriagilroy.com (7), breakfastfoundry.com (8), eliatw.com (9), thegrazingdahlia.com (9), lolosgyrokitchenandmore.com (10), ellyslapatrona.com (11), eatferro.com (12), brightsidecafepgh.com (13), bishkekshawerma.com (13), market2789.com (14), thelittlepizzashopofstaug.com (15), theartisanspantryfamily.com (24), thechaicornerkitchen.com (24), thelabsales.com (26), panchitoslemoore.com (28), lordofthewings.restaurant (28), bickfordfoods.com (29), kalyecantina.com (34), islandcornergrill.com (36), hunnyspizza.com (36), californiachickenandgyro.com (39), dencoffeemn.com (41), kevajuicelhc.com (43), sweetandsqueezedsisters.org (44), enssupplycompany.com (47), chearg.com (48), donalolacompany.com (49), caribbeanroses.com (49), wickeddovebeverages.com (50), aristonbrunch.com (54), fireandfry.com (55), firstfruitscafe.org (104)
- **mx_portal:** xoilachuoi.us (16, junk/spam domain), sayfanicoppell.com (354, restaurant)
- **dxweb:** brotherscargovanlogistics.com (2), mightymenweb.com (15), bamboxedandloaded.com (33), aapexart.com (38), coltfinancial.net (47), shorelinehp.net (49), **perumaxnet.com (54, 6 sign-ups from one new domain)**, mynichegate.com (59), robbdoyle.com (95), driverhteam.com (143), savatv.com (154), kywa.uk (210, malware, also disposable), iteropmail.com (286), 25icloud.com (303), 371gmail.com (313)
- No domain age returned: instaddr.ch, ilritrovo.com.au (ssmo)

**How the live rules define "recent"** (Email Intelligence Rules Reference, `email_risk_score_policy.yaml`):

| Rule | In `grp-bad-domain`? | Condition |
|---|---|---|
| 1003 `email_rule_recent_domain_high_risk` | Yes | domain age 30 days or less AND domain seen 3+ times (count threshold) |
| 1004 `email_rule_recent_domain_med_risk` | Yes | domain age 60 days or less AND domain seen 5+ times |
| 1005 `email_rule_recent_domain_low_risk` | No | domain age 120 days or less AND 5+ in 6h |

So domains between 61 and 365 days old are **not** "recent" under the bad-domain group. Production confirms it: over the last 24h, recent-high only fires at 0-30 days and recent-medium at 31-60 days.

**Caveat on the ssmo restaurant domains:** each was used by **one** sign-up, below the 3+/5+ count the live rules need. They match in the offline backtest, but would most likely **not** match in production unless the same new domain is used several times. The ssmo false-positive figure from the backtest is therefore a worst case.

### No valid MX record (domain can't receive mail)
Live rule 1041 `email_rule_mx_record_not_found` exists, but it is **not** part of `g-email-grp-bad-domain` today. Sign-ups with no MX record fall into these groups:
- **Typo TLDs on major providers (real people who mistyped):** gmail.co, gmail.cm, yahoo.co, yahoo.cm, yahoo.co.com, yahoo.org, sbcglobal.com (should be .net), gmail.co.com, icloud.cm
- **Typo / lookalike domains:** gimsi.com, myyshoo.com, yaooh.com, yhoo.com, yahool.com, yahho.com, yahhoo.com, yohoo.com, mayyahoo.com, gamiel.com, guimel.com, hajoo.com, ioud.com, comcash.net, 53gm.com, gimail.com, rsanj.com, zoygurt.com, 69.com, int.nl
- **Disposable / junk:** instmail.com, mail.grokbot.com
- **Business domains with broken or missing mail setup:** mombasasstreeteats.com, mariscoselgueroandcatering.com, umamihopistalitygroup.com (misspelled "hospitality"), elegantra.onmicrosoft.com
- **Apple Hide My Email (`privaterelay.appleid.com`), about 27 sign-ups:** shows no MX in the export, but these addresses do work. They **must be excluded**. Most domain rules already skip private relay (DETCORE-4065); rule 1041 is not on that list.
- **Test / QA traffic, about 42 sign-ups:** `example.com`, `example.org`, `test.com`, `testinvalid.com`, including `artex.qa.*` and `artex.rchk.*` addresses. These look like DoorDash's own test accounts and should be removed from the backtest totals.

## What this means for (a) vs (b)

- **mx_portal:** 82 of 83 bad-domain matches are temp-mail. Blocking on any bad domain (a) is low-risk.
- **ssmo:** about 44 of 113 bad-domain matches (39%) look like merchants using their own new restaurant domain (2-104 days old, 1 sign-up each). That's a worst case: the live recent-domain rules need the domain seen 3+ times. Use (b), or (a) on disposable only.
- **dxweb:** about 40% of matches are lookalike domains (real customers who mistyped, but on risky domains). Use (b), or prompt the user to re-enter their email.

Option (b) itself can't be backtested from this CSV (no session IDs or Artex/Cairn/agentic flags). DoorDash would need to join these domain matches to their own signals.

## Internal follow-ups (Arkose, DETCORE-4062)
- Separate the domain risk score (proximity, malware, phishing) out of the high-risk-domain rule into its own flags: high at 70+ and medium at 40-69 (validated in Dataswan, 7-day backtest done).
- Remove embarqmail.com from the disposable list.
- Live rule thresholds explain the gaps: `email_rule_high_risk_domain` needs risk score 90+ **and** a volume spike, and `email_rule_med_risk_domain` needs 75-89 **and** a volume spike. Nothing covers 40-74, and single-use high-risk domains are missed. Hence the separate domain risk flags (high at 70+, medium at 40-69; definitions validated in Dataswan).
- Add `email_rule_mx_record_not_found` (1041) to `g-email-grp-bad-domain`, excluding Apple private relay. Rule 1041 should also get the `!private_relay` guard.
- Exclude test domains (`example.com`, `test.com`, `testinvalid.com`) from match rates.
