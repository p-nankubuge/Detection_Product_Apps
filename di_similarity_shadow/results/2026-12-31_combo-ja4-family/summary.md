# Combination check 4: JA4 shape vs browser family (31 Dec 2026)

> **Decided (user, 31 Dec):** as proposed (D-30). The skip rule is widened to match the pass-through proxy definition in `CLAUDE.md`: TCP JA4 with cipher hash `55b375c5d22e` or ALPN `h3`. The runs below skipped only the cipher-hash case.

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample, QA key and Payoneer proxy keys excluded, DI-signature sessions with a JA4 only. Dates: 12 Nov and 3 Dec 2026. Framework: D-25. Spec items: C4 / N10.

## Plain-language idea

Every browser opens a secure (TLS) connection in its own way. The JA4 fingerprint records that "handshake".

- Combination check 2 tested a few hand-written pairs, e.g. Apple's TLS with a Windows UA (K3).
- This check is broader. For each browser family named in the UA, it learns which handshakes real traffic normally uses. It then flags a session whose handshake that family is never seen using.

**The "shape" we compare:**
- JA4 characters 1–4: protocol (TCP `t` / QUIC `q`), TLS version, and SNI;
- the ALPN (`h2`, `h3`, `h1`, `00` = none);
- the cipher hash (the middle part of the JA4).

The extension hash is left out on purpose because it changes with every browser release.

**Browser families come from the UA:**
- Android: Chrome, WebView, Samsung, Firefox, Edge/Opera;
- iOS: Safari/WebKit, Chrome (CriOS), Firefox (FxiOS), Edge (EdgiOS);
- desktop: Chrome, Edge, Firefox, Opera;
- Mac Safari.

Non-browser and unrecognised UAs are not judged.

**How the reference is built:**
- **Input:** non-High sessions on one day.
- **A shape counts as normal for a family** if it is ≥ 0.1% of that family's sessions and appears on ≥ 5 keys.
- **The test runs on the *other* day,** in both directions (12 Nov → 3 Dec and 3 Dec → 12 Nov). This way, a shape is never judged by a reference it helped build.

## What the profile showed (q1)

- **QUIC looks the same for every browser.**
  - `q13dh3_55b375c5d22e` is 45–85% of every family, Safari and Firefox included.
  - QUIC only allows the three TLS 1.3 ciphers, so its cipher hash says nothing about which browser it is.
- **`8daaf6152771` is not Chrome-only.**
  - It is 43% of desktop Firefox at 12% High, and 97% of Samsung Internet.
  - This matches what we found in D-28 (K5 Neutral).
- **Apple's hash `a09f3c656075` is normal on iOS Chrome / Edge / Firefox.**
  - All iOS browsers must use Apple's WebKit, so they share Apple's TLS.
- **Android WebView `8daaf6152771`:** 52% of WebView sessions at 68% High.
  - This is a normal shape with a lot of attack traffic on it, so this check can't catch it.

## A proxy quirk we had to remove (q3, q4)

The first run (q2a / q2b, kept as superseded) flagged TCP JA4s carrying the QUIC cipher hash: `t13dh3_55b375c5d22e` and `t13dh1_55b375c5d22e`.

- They come from Pinterest `F5675B21` (50% of the key), Pinterest `F7C0768A` (41%) and Adobe ARP FF K8 (3%).
- They are 0–3% High and 95–99% verified, in every browser family.
- Pinterest is already listed as a proxy key in CLAUDE.md. The customer's proxy passes the browser's QUIC hello along over TCP.
- These are **not judged** in the final runs (q5a / q5b).

The other single-key shapes are real attack-like traffic, so flagging them is correct:

| Shape | Key | Share of key | % High | % verified |
|---|---|---|---|---|
| `t12d00_b75078996b15` (TLS 1.2, no ALPN) | Amazon IDS K2 | 32% | 83% | 17% |
| `t13dh2_c42a7efa14d1` | Amazon IDS K2 | 9% | 83% | 18% |
| `t12ds2_0bf03fa604e3` / `t12dh2_8b80da21ef18` | gtop100 | 25% | 41–66% | 0–2% |
| `t13dh1_b262b3658495` / `t13dh1_85036bcba153` (`h1`) | Uber SMS K1 | 1% | 89–100% | |

Not every flagged session is bad:
- **Desktop Edge** has many small, clean shapes, e.g. `t13d00_c5da32f751cf` on 35 keys at 3% High. These are probably Edge's own background connections.
- **Mac Safari** `t13d00_6d1bcf7a4624`: 27 keys, 1% High.

## Grading (final runs q5a / q5b)

Proxy reading:
- **Lift** = how much more often flagged sessions are High than their key's normal rate.
- **Keys up** = keys with ≥ 30 flagged sessions where the High rate is ≥ 1.5× the key's normal.

Figures are given as A / B:
- **A** = reference 12 Nov, tested on 3 Dec;
- **B** = reference 3 Dec, tested on 12 Nov.

| Family | Flagged n (A / B) | % High (A / B) | Lift (A / B) | Keys up (A / B) | Proposed |
|---|---|---|---|---|---|
| **All mobile** | 38,319 / 55,790 (2.7% / 5.0%) | 78 / 39 | 1.58 / 1.83 | 11/15, 15/20 | **Strong** |
| **All desktop** | 47,724 / 47,901 (3.8% / 4.3%) | 53 / 59 | 2.60 / 3.13 | 21/57, 24/63 | Medium (fewer than half the keys) |
| iOS Safari / WebKit | 19,086 / 34,053 | 83 / 48 | 1.57 / 1.84 | 8/11, 12/14 | **Strong** |
| Android Chrome | 7,973 / 8,487 | 69 / 27 | 1.63 / 1.93 | 4/7, 4/8 | **Strong** |
| Mac Safari | 4,727 / 3,347 | 91 / 77 | 5.05 / 2.76 | 7/8, 7/11 | **Strong** |
| Desktop Chrome | 37,594 / 40,404 | 53 / 62 | 2.43 / 3.36 | 17/44, 21/49 | Medium (< half the keys) |
| Android WebView | 10,162 / 11,460 | 76 / 21 | 1.57 / 1.65 | 3/5, 2/5 | Medium (< half the keys on B) |
| Desktop Firefox | 2,267 / 1,026 | 51 / 29 | 3.04 / 1.28 | 4/11, 6/11 | Medium (one date) |
| Samsung Internet | 366 / 686 | 54 / 32 | 1.28 / 1.77 | 0/2, 2/4 | Medium (one date) |
| Android Edge / Opera | 384 / 416 | 51 / 3 | 1.34 / 3.25 | 0/1, 1/1 | Medium (one date, 1 key) |
| iOS Chrome | 164 / 355 | 70 / 68 | 1.37 / 1.63 | 0/1, 1/1 | Medium (one date, 1 key) |
| iOS Edge | 67 / 136 | 51 / 54 | 1.20 / 1.79 | 0/1, 1/2 | Medium (one date) |
| iOS Firefox | 95 / 169 | 83 / 79 | 3.84 / 2.26 | 2/2, 2/2 | Medium (only 2 keys) |
| Desktop Opera | 39 / 68 | 44 / 59 | 1.55 / 1.99 | 0/0, 0/0 | Medium (no key with ≥ 30) |
| Desktop Edge | 3,097 / 3,056 | 3 / 6 | 0.22 / 0.54 | 2/25, 2/24 | **Neutral** |
| Android Firefox | 22 / 28 | 9 / 0 | 0.41 / 0.00 | 0/0 | **Neutral** |

The flagged sessions split into two kinds, and both are raised:
- **"Another family's shape"** (J1x), e.g. Apple TLS under a Chrome UA: lift 2.78 / 2.02 desktop, 1.82 / 2.01 mobile.
- **"A shape no family uses"** (J1u): lift 2.47 / 3.31 desktop, 1.54 / 1.79 mobile.

## Proposal (D-30)

- **No Bad.** The reference is learned from data, not from logic, so by D-25 it can't make anything Bad. The logic-based TLS contradictions are already Bad in D-28 (K3).
- **Strong:** the JA4 shape is not in the family's reference for:
  - iOS Safari / WebKit;
  - Android Chrome;
  - Mac Safari.
- **Medium:** the same check for:
  - desktop Chrome, desktop Firefox, desktop Opera;
  - Android WebView, Samsung Internet, Android Edge / Opera;
  - iOS Chrome, iOS Edge, iOS Firefox.
- **Neutral:**
  - desktop Edge (too many clean background-connection shapes);
  - Android Firefox (too few sessions).
- **Always skipped:**
  - TCP JA4s with the QUIC cipher hash `55b375c5d22e` (customer proxies);
  - non-browser and unrecognised UAs;
  - the existing proxy keys.
- **The reference has to be kept up to date.** Browser updates change the handshake, so it should be rebuilt on a rolling window (e.g. the last 7 days, non-High only) rather than fixed.

## What I didn't do

- **The reference uses non-High sessions only, not "non-High and verified".** Many keys rarely challenge, so requiring "verified" would leave too little data.
- **Overlap with D-28 not measured.** I didn't measure how much this overlaps K1 (Chromium + `h1` / no ALPN) and K2 (TLS ≤ 1.2) from D-28. Some of the flagged shapes (`t12…`, `…h1`, `…00`) are those checks again.
- **No truth data used.** The grades rely on the High-rate proxy.
- **Edge cases not handled.** I didn't split families by browser version, and I didn't handle Chromium-based browsers that pretend to be Chrome (Brave, Vivaldi), which count as desktop Chrome here.
- **Sampling.** All results are on a 1/32 sample of one day per date.
