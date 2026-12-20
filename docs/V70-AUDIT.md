# Box Office War v70.0.0 — Phase 0 Existing Code Audit

Base branch: `rebuild/v62-intelligent-assistants` (`f799c64`, `native-v62.1.0`)
Target branch: `rebuild/v70-streaming-empire` (`native-v70.0.0`, `70.0.0+120`)

## Root-Cause Defects Discovered & Fixed

1. **Unexplained `contentReplenishM` mystery deduction (`ott_system.dart` L565):**
   - Previous v62 code deducted up to `44%` of gross monthly revenue (`TxCategory.ottContentLicenseIn`) regardless of whether any contract, production, or license actually existed.
   - **Fix (V63):** Removed completely. Replaced with transparent 24-month straight-line **content amortization** (non-cash accounting profit) separate from real **cash flow** (actual platform-tracked `monthlyContentCashOutByPlatform`), bandwidth, tech, marketing, and operations expenses.
2. **Multi-platform accounting & market share overwrite (`ott_system.dart` L562 & L594):**
   - Previous code read `comp.ledger.currentMonthTx` across ALL platforms owned by the same company, mixing Platform A & B spend, and overwrote `comp.marketShareOtt` inside the loop instead of aggregating.
   - **Fix (V63):** Per-platform `V70PlatformAccounting` tracks each platform's own revenue, cash content outlay, amortization, cash flow, accounting profit, runway, break-even subs, 12-month forecast, and 6-tier `OttLifecycleStage`. `comp.marketShareOtt` aggregates across all active owned platforms.
3. **Hardcoded subscription plan distribution weights (`ott_system.dart` L538–551):**
   - Fixed `0.30/0.34/0.14/0.14/0.08` weights ignored pricing, ad loads, affordability, originals, and live sports rights.
   - **Fix (V67):** Replaced with `StreamingEmpireSystem.distributePlansByChoice(...)`, scoring active plans across 8 distinct audience segments (`budget`, `premium`, `movie_lovers`, `binge`, `families`, `sports`, `regional`, `casual`).
4. **Unbounded daily title retention attribution (`ott_system.dart` L367):**
   - Daily `estimatedSubsRetainedM += totalPaidSubscribersM * share * 0.008` did not reconcile against actual monthly gross adds/retained subscribers.
   - **Fix (V64):** Removed unnormalized daily accumulation; monthly `reconcileMonthlyTitleAttribution(...)` distributes actual `grossAddsM` and `retainedSubsM` across the active catalog so `sum(title) <= platform total`.
5. **`ContentType` string comparison bug (`assistant_system.dart`):**
   - `ott_license_series` checked `t.contentType == 'series'` against the `ContentType` enum, silently evaluating `false` for every title.
   - **Fix (V65):** Switched to `StreamingEmpireSystem.isSeriesTitle(t)` matching `webSeries`, `tvShow`, `reality`, `animation`, and `anime`.
6. **Naive series renewal threshold (`assistant_system.dart`):**
   - Renewed shows whenever `quality >= 64 && seasonRetention >= 0.62` without checking cost, subscriber value, or showrunner availability.
   - **Fix (V65):** Switched to `StreamingEmpireSystem.evaluateSeriesRenewal(...)`.
7. **Limited OTT UX & no smart time skips (`ott_tab.dart`, `game_controller.dart`):**
   - Renamed/reorganized the 4 equal-width tabs into **`Home`**, **`Content`**, **`Business`**, and **`Assistant`** + `Storefront` preview, added clickable Title Performance Pages, Top 10 charts, P&L/Amortization, 8-segment mix, Sponsorships, Streaming Wars Leaderboard, Assistant 3.0 3-alternative comparisons & natural directive parser, and authoritative smart time advancement (`Next Premiere`, `Prod Done`, `Next Approval`).
