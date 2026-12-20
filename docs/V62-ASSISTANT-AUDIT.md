# Box Office War v62.0.0 — Complete Assistant & Business UI Audit

- **Base branch / commit:** `rebuild/v61-intelligent-empire` (`fddf654`, tag `native-v61.0.0`)
- **Audit branch:** `rebuild/v62-intelligent-assistants`
- **Target release:** `native-v62.0.0` / `BoxOfficeWar-v62.0.0.apk` (`62.0.0+110`)

## Complete Inventory of Existing v61 Assistant Actions

| Role | Action ID | Real Execution Path | Financial Effect | v61 Defects Found |
| --- | --- | --- | --- | --- |
| `movieStudio` | `movie_greenlight` | `MovieSystem.greenlightMovie` | Immediate dev/cam/ins spend + budget commitment | Random `NamePools` title, max affordable budget, **empty cast/crew, no script, no ResearchLab check**, ignores protected movies/franchises/talent. |
| `movieStudio` | `movie_option_script` | `MovieSystem.optionScript` | `ipAcquisition` outflow | No genre/strategy fit check. |
| `movieStudio` | `movie_marketing` | `MarketingSystem.fundMovieCampaign` | `marketing` outflow | Fixed `budgetM * 0.25`, no saturation/overlap check with `marketing` assistant. |
| `ott` | `ott_original_movie` | `MovieSystem.greenlightMovie` | 25% upfront + remaining commitment | Triggered strictly by `<2` slots in 180d; empty cast/crew/script; ignores platform language/market/churn & Movie Studio Priority; doesn't produce editable proposals. |
| `ott` | `ott_original_series` | `SeriesSystem.greenlightSeries` | 25% upfront + season commitment | Picks first available talent regardless of role/skill; triggered solely by `<2` slots. |
| `ott` | `ott_renew_series` | `SeriesSystem.renewSeries` | 27% upfront + season commitment | Does not check entity permission `renew_series` or platform annual budget cleanly. |
| `ott` | `ott_schedule_premiere` | `ProgrammingCalendarSystem.scheduleMoviePremiere` | `$0` | Schedules any ready direct-to-OTT movie owned by `owner.id` onto the first platform — **can schedule onto the wrong platform when multiple share an owner**. |
| `ott` | `ott_launch_market` | `OttSystem.launchMarket` | `~$6M` `ottMarketing` | Ignores `expand_markets` permission and `entityProfile` when called from approval execution. |
| `ott` | `ott_tech_upgrade` | `OttSystem.upgradeTech` | `8 + techLevel * 6.5` | Always suggests upgrading even when platform cash/churn doesn't justify it; ignores `upgrade_tech` permission. |
| `ott` | `ott_license_title` | `AssistantSystem._licenseTitle` | `ottContentLicenseIn` / `intercompanyLicense` | **Bypasses `RightsSystem.executeLicense()`!** Hardcodes `RightsScope.nonExclusive`, yet **summary falsely claims "exclusively"**. |
| `ott` | `ott_price_adjust` | `OttSystem.configurePlan` | `$0` | Ignores `manage_prices` permission and individual platform OFF switch during approval execution. |
| `gameStudio` | `game_greenlight` | `GameStudioSystem.greenlight` | Committed `budgetM` | Evaluates 3 budgets for ONE genre/platform; **drops `storyFocus`/`playabilityFocus`/`techFocus` between forecast and `_execute()`**; `_matchingFranchiseId` blindly grabs any `action` franchise > `$35M` regardless of game genre. |
| `gameStudio` | `game_tech_upgrade` | `GameStudioSystem.upgradeTech` | `4 + tech * 3.5` | Ignores entity OFF switch & bottleneck check. |
| `gameStudio` | `game_qa` / `game_marketing` / `game_cancel` | `GameStudioSystem.*` | Variable ledger spend | Ignores individual studio OFF switch. |
| `gameStudio` | `game_retire` | `GameStudioSystem.retireGame` | `$0` | **Retires profitable live-service games solely because `liveServiceMonths > 60`!** |
| `social` | `social_found` | `SocialPlatformSystem.foundPlatform` | `$1.5M` + build commitment | Always defaults to `shortVideo` if none exists; no competitor/demand comparison. |
| `social` | `social_upgrade` | `SocialPlatformSystem.investLevel` | Escalating `socialProduct` | Picks lowest level number rather than actual bottleneck (capacity/churn/moderation/adTech). |
| `social` | `social_budget` / `social_expand` | `SocialPlatformSystem.*` | Monthly recurring + expansion fee | Ignores retention-first gating & entity OFF switch. |
| `cinema` | `cinema_buy_chain` | `CinemaOpsSystem.acquireChain` | Chain valuation | **Still uses stale `chain.screens * 0.011` opex formula in `_gatherCinema`!** |
| `cinema` | `cinema_build` / `cinema_plf` / `cinema_maintenance` / `cinema_price` | `CinemaOpsSystem.*` | Capex/opex | Treats ALL unowned market screens (`market.totalScreens * 0.34`) as buildable capacity ignoring rival screens and occupancy payback. |
| `marketing` | `movie_marketing` / `game_marketing` / `social_budget` | `MarketingSystem` / `GameStudioSystem` / `SocialPlatformSystem` | Variable | Fixed `%` of production budget; **duplicates campaigns alongside role assistants** with zero coordination or saturation checks. |
| `finance` | `finance_repay` | `FinanceSystem.repayLoan` | `loanRepayment` | **Mismatch bug:** selects highest-APR loan in rationale, but `FinanceSystem.repayLoan` repays loans in list order (no `loanId` parameter!). |
| `strategy` | `strategy_acquire` / `strategy_found_subsidiary` | `MaSystem.acquireCompany` / `CorporateSystem.foundSubsidiary` | Full purchase/capital | Buys cheapest company when `cash > 2x`; **spawns inactive subsidiaries solely because `cash > $300M`**. |

## Cross-Cutting Architectural Defects

1. **Missing `AssistantMode.off`** — Cannot cleanly distinguish `OFF` (completely disabled) from `Manual` (observed/player-driven).
2. **Incomplete Individual Entity Enforcement** — `_authorize()` checks `ep.annualBudgetM` but NOT `ep.enabled`, `ep.mode`, or granular `permissions`. Global role ON overrides individual business OFF on non-OTT roles and during `approve()`.
3. **Approval Payload Commitment Loss** — `AssistantApproval` drops `commitmentM`, `recurringMonthlyM`, `requiredReserveM`, `payerCompanyId`, `entityKey`, `permissionKey`, `maxAuthorizedCostM`. `approve()` reconstructs `_Candidate` with `commitmentM: 0.0`!
4. **Commitment Double/Mis-counting** — `existingCommitmentsM()` uses `m.budgetM - m.totalCostM` (mixing expensed marketing with capitalized production budget!) instead of `m.budgetM - m.spentM`, and omits active `SeriesEntity` remaining season budgets.
5. **Fake Outcome Reporting** — `_reviewOutcomes()` sets `default: benefit = d.actualCostM * 0.6`, uses total platform subscribers (`* 3.2`) for `ott_launch_market` instead of incremental deltas, and permanently marks unfinished projects `reviewed = true`.
6. **Overloaded OTT UI** — `ott_tab.dart` shows 10 primary tabs (`Overview`, `Content Studio`, `Productions`, `Programming`, `Rights Market`, `Library`, `Analytics`, `Subscriptions`, `Global Markets`, `Finances`), confusing players.

## v62 Remediation Plan

All defects above are addressed cleanly on `rebuild/v62-intelligent-assistants` while preserving 100% of v50–v61 save compatibility (additive schema `62` under `WorldState.v62`, all new permissions/assistants defaulting OFF on migration) and zero paid APIs/cloud LLMs.
