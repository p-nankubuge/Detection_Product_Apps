# Mismatch agent backtest

168 hourly alerts -> 50 episodes

| start (UTC) | hours | pair | est. sessions | verified | label |
|---|---|---|---|---|---|
| Nov 14 11:00 | 1 | ua_tls: webkit UA on firefox TLS (5b57614c22b0) | 226,000 | 89% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 15 07:00 | 2 | os_gpu: other UA with Direct3D | 434,400 | 95% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 16 03:00 | 1 | os_gpu: windows UA with Direct3D | 256,400 | 100% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 16 10:00 | 3 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 251,400 | 87% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 18 05:00 | 1 | os_gpu: other UA with Direct3D | 140,200 | 91% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 18 17:00 | 1 | ua_tls: firefox UA on webkit TLS (a09f3c656075) | 181,600 | 99% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 19 03:00 | 24 | headers: chromium sends Content-Type before Content-Length | 13,263,500 | 16% | attack, mostly blocked |
| Nov 19 09:00 | 5 | ua_tls: chromium UA on webkit TLS (f57a46bbacb6) | 277,400 | 95% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 19 10:00 | 5 | os_gpu: android UA with software renderer | 703,000 | 7% | attack, mostly blocked |
| Nov 19 14:00 | 4 | ua_tls: chromium UA on firefox TLS (5b57614c22b0) | 461,000 | 94% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 19 20:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 49,600 | 98% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 20 23:00 | 1 | os_gpu: android UA with software renderer | 112,100 | 80% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 21 01:00 | 1 | os_gpu: other UA with Direct3D | 109,100 | 81% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 21 06:00 | 1 | headers: firefox sends Content-Type before Content-Length | 545,000 | 97% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 21 12:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 49,900 | 97% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 21 21:00 | 2 | os_gpu: android UA with Direct3D | 875,000 | 65% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 21 22:00 | 1 | headers: chromium sends Content-Type before Content-Length | 1,165,600 | 44% | attack, partly getting through |
| Nov 25 05:00 | 1 | headers: chromium with no Accept-Language | 78,700 | 16% | attack, mostly blocked |
| Nov 25 05:00 | 1 | os_gpu: android UA with Direct3D | 134,100 | 9% | attack, mostly blocked |
| Nov 25 07:00 | 3 | ua_tls: chromium UA on firefox TLS (5b57614c22b0) | 1,069,300 | 93% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 25 11:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 64,400 | 78% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 25 18:00 | 1 | os_gpu: windows UA with software renderer | 173,400 | 71% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 25 21:00 | 3 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 156,600 | 53% | attack, partly getting through |
| Nov 26 10:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 89,600 | 90% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 26 15:00 | 1 | headers: firefox sends Content-Type before Content-Length | 454,300 | 62% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 28 08:00 | 1 | os_gpu: android UA with Direct3D | 101,800 | 6% | attack, mostly blocked |
| Nov 28 08:00 | 5 | ua_tls: chromium UA on firefox TLS (5b57614c22b0) | 1,263,400 | 52% | attack, partly getting through |
| Nov 28 09:00 | 6 | headers: chromium with no Accept-Language | 5,372,300 | 3% | attack, mostly blocked |
| Nov 28 09:00 | 1 | headers: firefox sends Content-Type before Content-Length | 495,600 | 90% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 28 11:00 | 1 | headers: chromium sends Content-Type before Content-Length | 1,953,100 | 3% | attack, mostly blocked |
| Nov 28 12:00 | 3 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 364,400 | 7% | attack, mostly blocked |
| Nov 28 12:00 | 6 | ua_tls: chromium UA on webkit TLS (f57a46bbacb6) | 305,000 | 70% | REVIEW: mostly verified (real users, or attack getting through) |
| Nov 29 06:00 | 3 | headers: firefox sends Content-Type before Content-Length | 536,900 | 2% | attack, mostly blocked |
| Nov 29 06:00 | 4 | ua_tls: firefox UA on chromium TLS (8daaf6152771) | 672,000 | 4% | attack, mostly blocked |
| Nov 29 21:00 | 1 | os_gpu: android UA with software renderer | 75,700 | 18% | attack, mostly blocked |
| Nov 30 00:00 | 1 | ua_tls: chromium UA on firefox TLS (5b57614c22b0) | 396,200 | 59% | attack, partly getting through |
| Nov 30 04:00 | 4 | os_gpu: android UA with software renderer | 1,611,400 | 11% | attack, mostly blocked |
| Nov 30 08:00 | 19 | headers: chromium sends Content-Type before Content-Length | 270,918,800 | 1% | attack, mostly blocked |
| Nov 30 08:00 | 19 | headers: chromium with no Accept-Language | 269,748,400 | 1% | attack, mostly blocked |
| Dec 01 17:00 | 1 | os_gpu: android UA with software renderer | 603,900 | 1% | attack, mostly blocked |
| Dec 02 04:00 | 2 | ua_tls: firefox UA on webkit TLS (a09f3c656075) | 535,600 | 62% | REVIEW: mostly verified (real users, or attack getting through) |
| Dec 02 05:00 | 1 | headers: firefox sends Content-Type before Content-Length | 484,300 | 51% | attack, partly getting through |
| Dec 04 06:00 | 1 | headers: firefox sends Content-Type before Content-Length | 359,500 | 3% | attack, mostly blocked |
| Dec 06 15:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 166,400 | 54% | attack, partly getting through |
| Dec 07 09:00 | 9 | headers: firefox sends Content-Type before Content-Length | 12,309,000 | 2% | attack, mostly blocked |
| Dec 07 13:00 | 6 | ua_tls: firefox UA on chromium TLS (8daaf6152771) | 10,218,100 | 0% | attack, mostly blocked |
| Dec 08 07:00 | 1 | ua_tls: chromium UA on webkit TLS (a09f3c656075) | 202,600 | 71% | REVIEW: mostly verified (real users, or attack getting through) |
| Dec 08 16:00 | 2 | headers: firefox sends Content-Type before Content-Length | 5,275,100 | 0% | attack, mostly blocked |
| Dec 08 16:00 | 2 | ua_tls: firefox UA on chromium TLS (8daaf6152771) | 5,175,600 | 0% | attack, mostly blocked |
| Dec 08 17:00 | 1 | os_gpu: windows UA with Apple GPU | 169,100 | 0% | attack, mostly blocked |

## Known incidents: did the agent see them before the complaint?

| incident | complaint | first alert | lead time | pair |
|---|---|---|---|---|
| Direct3D on non-Windows UA wave | 2026-11-25 06:56 (ZD 145745, ours) | Nov 21 21:00 | 82h earlier | android UA with Direct3D |
| Nov 28 no-Accept-Language wave | 2026-11-29 04:12 (ZD 146327, customer) | Nov 28 09:00 | 19h earlier | chromium with no Accept-Language |
| Nov 30 no-Accept-Language wave (13M/hr) | 2026-12-01 02:30 (ZD 146591, customer) | Nov 30 08:00 | 18h earlier | chromium sends Content-Type before Content-Length |
| Dec 4-8 Firefox on Chrome TLS wave | 2026-12-07 22:20 (ZD 147572, alert) | Dec 04 06:00 | 88h earlier | firefox sends Content-Type before Content-Length |
