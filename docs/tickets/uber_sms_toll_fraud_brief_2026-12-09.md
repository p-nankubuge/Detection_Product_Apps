# Uber SMS toll fraud: what Arkose does now, next, and later (brief for Kevin)

**The problem in one line:** attackers farm Arkose tokens on Uber's SMS key so Uber sends verification texts they profit from. Every token that gets through can become a paid SMS.

## What we see (Uber SMS Key 1)
- Three waves since Nov 21, one actor rotating disguises: the browser claims to be one thing, the connection shows another (Firefox UA on a Chrome TLS stack; Android UA with a Windows GPU; no Accept-Language with a bot header order). Residential IPs, 1–13M sessions/hour in bursts.
- **Challenges hold.** Nov 30 wave: about 3.9k verified out of about 289M challenged sessions.
- **Where tokens leaked:**
  - Nov 29 – Dec 3: about 4.6M tokens, all from sessions that were not challenged. The blocking rules also needed a timezone mismatch, and the attacker's timezone-matched slice skipped the challenge.
  - Dec 8: about 170k tokens from solved challenges (1.6% of 10.4M attack sessions).

## NOW: in place or ready this week, no work needed from Uber
1. **Close the unchallenged gap.** Rule on what the attacker never changed (no Accept-Language + bot header order + Content-Type before Content-Length), independent of UA and timezone. It matches 100% of the Nov 28/30 waves and near 0 normal traffic. Built and validated; goes live with pressure after SOC's full-day check.
2. **Block the current wave.** Two rules on the Firefox-on-Chrome-TLS wave cover 98.5% of its verified sessions on Dec 8, with 0 hits outside the targeted traffic. Pressure requested.
3. **Harder challenges for flagged traffic.** Attack traffic is identified at session start, so it can be routed to the tougher challenge tier. That shrinks the solved-challenge leak (170k on Dec 8).
4. **Earlier warning.** New detector for "claimed vs real" mismatches. Replayed on Uber's last 25 days, it flagged every wave 18–88 hours before the customer complaint or alert. We run it on Uber now; results go to SOC the same day.
5. **Per-wave reporting.** For each wave: sessions, how many were challenged, tokens issued, and the rule that caught it. This is the number Uber can tie to SMS spend.

## NEXT: weeks, Arkose-side
- Run the early-warning detector hourly and automatically across all keys, with a rule draft and false-positive checks ready for SOC to approve.
- Make the mismatch signals reusable building blocks so a new wave gets a rule in minutes, not hours.
- Catch slow-ramping waves (the Firefox wave built up over 3 days before it was large).

## LATER: with Uber
- **API SV:** the integration upgrade Uber has been offered since at least January 2024 (Liam: "a way to fully stop these attacks"). Confirm with Liam exactly what it adds over Uber's current token check before presenting it.
- **Destination signal:** pass the phone number's country/prefix with the session, so risk can reflect premium-rate and high-fraud ranges.
- **Feedback loop:** Uber's SMS-cost spikes by hour shared back to us, so we can match them to waves and confirm impact.

## Ask for the meeting
Agree the NOW items (pressure and harder challenge tier on flagged traffic) and put server-side verification on Uber's roadmap.
