# Box Office War v61.0.0 — Economy Balancing & Real-World Findings

## Critical v60 Bugs Discovered & Fixed

1. **Cinema Exhibition Opex Explosion (`cinema_ops_system.dart`)**
   - In v60, fixed weekly operating cost was `chain.screens * $0.011M` (`$11,000/week/screen`). On a 14,500-screen chain (`RegalStar Cinemas`), that burned **`$159.5M/week` (`$8.3B/year`)** regardless of bookings, causing Chapter 11 insolvency in **138 days (`$2.66B` debt)** during the `IntelEmpire` 3-year integration test.
   - **v61 fix:** Split booked vs idle screens using real title-level `CinemaBooking` allocations:
     - Booked screen opex: `$0.0022M/screen/wk` (`~$2,200/wk/screen`, realistic theater lease & staffing)
     - Idle/unbooked screen opex: `$0.00045M/screen/wk`
     - Variable per-patron cost: `$0.85M` per 1M admissions + maintenance backlog penalty `chain.screens * 0.00012 * backlog`.
   - Synced `monthlyMandatoryObligationsM` in both `AssistantBudgetEngine` and `AssistantSystem` (`0.011` → `0.0022`).
2. **OTT Original Movie Scale Floor (`assistant_system.dart`)**
   - `ContentData.scaleDef(MovieScale.mid)` requires `minBudget = $22.0M` (`80%` floor `$17.6M`). The autonomous OTT executive originally proposed `$16.0M` for `MovieScale.mid`, failing validation every cycle.
   - **v61 fix:** Raised default mid-tier OTT original budget from `$16.0M` to `$24.0M` (`low_budget_profitable` uses `MovieScale.indie` at `$8.0M`).
3. **Title-Level Cinema Settlement**
   - Exhibition revenue derives strictly from `CinemaBooking` records tied to active `MovieEntity` theatrical runs (`exhibitorShare = gross - distributorShare`). Chains with zero active bookings earn only modest non-ticket `cinemaAdvertising`, never phantom box office gross.

## Measured 2-Year & 3-Year Outcomes (Local Dart 3.14.4)

| Scenario | v60 Result | v61 Result |
| --- | --- | --- |
| `v60 [12]` 3y `OmniEmpire` | `groupCash=$85.39M · games=0 · ip=53` (paralyzed!) | `groupCash=$2.11B · games=6 · ip=140 · subs=1` |
| `v61 [3]` 2y `AutoForge` (Game Studio 2.0) | N/A | `projects=4 · launched=4` (100% autonomous) |
| `v61 [10]` 3y `IntelEmpire` (Full Empire + Manual Movie) | Bankrupted at d138 before cinema opex fix | `cash=$1.06B · games=10 (launched=10) · snaps=36 · evals=60 · articles=60` |

## Accounting Integrity

- Zero duplicate profits: studio rentals vs exhibitor share sum identically to ticket gross (`v61 [8]` verifies `grossM ≈ distributorShareM + exhibitorShareM`).
- Zero cross-assistant cash double-booking: `AssistantBudgetEngine` holds atomic `BudgetReservation`s per `payerCompanyId`.
- Zero free sister-company advertising: `SocialTrendsSystem` provides bounded organic lifts derived solely from real releases/trends.
- Save migration `v60 → v61` preserves existing assistants without auto-enabling any new permissions.
