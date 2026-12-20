# Box Office War v62.0.0 — Assistant Decision Engine & Governance

## Overview

Version 62 replaces superficial/random executive automation with a centralized, fully offline, deterministic **governance + research + evaluation** architecture inside `packages/bow_sim`:

- [`packages/bow_sim/lib/src/models/v62_models.dart`](../packages/bow_sim/lib/src/models/v62_models.dart) — Permissions, presets, protections, honest outcome statuses, `ContentProposal`, `SharedMarketingEntry`, and `V62AssistantState`.
- [`packages/bow_sim/lib/src/systems/assistant_intelligence.dart`](../packages/bow_sim/lib/src/systems/assistant_intelligence.dart) — `AssistantGovernance` central policy engine, researched proposal generator & executor, asset protection checks, and cross-assistant marketing deduplication.
- [`packages/bow_sim/lib/src/systems/assistant_system.dart`](../packages/bow_sim/lib/src/systems/assistant_system.dart) — Upgraded 8-role executive decision loop (`movieStudio`, `ott`, `gameStudio`, `social`, `cinema`, `marketing`, `finance`, `strategy`).

No cloud API, LLM, or large binary model is required. Everything executes offline in deterministic pure Dart.

## 1. Shared 4-Mode Control & Hierarchy

Every role and every individual business entity (`movie:<companyId>`, `ott:<id>`, `game_studio:<id>`, `social:<id>`, `cinema:<id>`, `company:<id>`) supports:

- **OFF** (`AssistantMode.off`) — Zero planning, zero proposals, zero automated actions.
- **Manual** (`AssistantMode.manual`) — Player controls directly; assistant idle.
- **Advisory** (`AssistantMode.advisory`) — Generates analysis, researched proposals, and recommendations; **never spends money or creates projects**.
- **Autonomous** (`AssistantMode.autonomous`) — Executes validated, affordable actions strictly within budget caps and enabled permissions.

**Strict Precedence Rule:**
1. Global `Emergency Stop` blocks ALL new automated commitments immediately (existing signed contracts remain binding).
2. Individual business `OFF` / `Manual` **always overrides** a global role-level `ON` / `Autonomous` switch.
3. Granular per-entity permission denials (`entityDeniedPermissions`) block specific actions (e.g., `create_original_movies = false` allows licensing/marketing without greenlighting originals).
4. Both candidate authorization (`_authorize`) **and** manual CEO approval execution (`AssistantSystem.approve`) pass through `AssistantGovernance.checkEntityAndPermission(...)`.

## 2. 22 Granular Permissions (`AssistantPermission`)

- Content & OTT: `create_original_movies`, `create_series`, `commission_content`, `license_movies`, `license_series`, `renew_rights`, `renew_series`, `change_release_dates`, `manage_prices`, `manage_marketing`, `expand_markets`, `upgrade_tech`
- Games: `develop_games`, `publish_games`, `retire_games`, `cancel_projects`
- Social & Cinema: `operate_social`, `operate_cinema`
- Finance & Corporate: `manage_debt`, `issue_financing`, `acquire_companies`, `found_subsidiaries`

## 3. Strategy Presets & Movie Studio Priority

Eight presets (`AssistantStrategyPreset`) configure risk tolerance, cash reserves, and objectives via the 8-step **Quick Assistant Setup Wizard** (`mobile/lib/ui/v62/assistant_wizard_sheet.dart`):

- `movieStudioPriority` — Protects all active player theatrical movies, raises cash reserve floor (`>= $85M` default), blocks debt/equity issuance, protects franchises.
- `conservative`, `balanced`, `aggressiveGrowth`, `maximumProfit`, `premiumContent`, `regionalExpansion`, `debtRecovery`.

## 4. Researched Proposals Instead of Random Greenlights

`AssistantGovernance.buildResearchedMovieProposal(...)` builds a validated `ContentProposal` before movie or OTT-original execution:

- Checks audience demand and regional fit via `ResearchLabSystem`.
- Picks an actual available, unprotected `directorTalentId` and lead/supporting `castTalentIds`.
- Sources an owned/available screenplay when possible (`scriptProjectId`, `scriptQuality`).
- Generates realistic downside / base / upside outcome ranges (`expectedDownsideM`, `expectedBaseM`, `expectedUpsideM`).
- **Hard execution gate (`ContentProposal.isCompleteForMovie`):** `executeProposal(...)` rejects any proposal missing a valid title, synopsis, director, non-empty cast, script quality `>= 40`, or positive budget.

## 5. Honest Per-Role Decision Upgrades

| Role | Key v62 Upgrade |
|---|---|
| **Movie Studio** | Multi-scale researched proposals; protects player movies/franchises/talent/scripts/dates; awareness-gap marketing (`< 0.72`). |
| **OTT Executive** | Rolling slate evaluation with separate permissions (`createOriginalMovies`, `createSeries`, `licenseMovies`, `renewSeries`, `expandMarkets`, `upgradeTech`, `managePrices`, `changeReleaseDates`); fixes `ott_schedule_premiere` to target the owning platform only; uses `RightsSystem.executeLicense(...)` directly with honest `(non-exclusive)` descriptions. |
| **Game Studio** | Multi-genre (`topGenre`, `action`, `puzzle`, `rpg`) and multi-budget evaluation; forwards `storyFocus`, `playabilityFocus`, `techFocus` to `GameStudioSystem.greenlight`; requires genre alignment + unprotected status for franchise adaptations; **never retires profitable live-service games solely due to age** (only retires after `>= 6` months if unprofitable and `< 0.08M` MAU). |
| **Social Platform** | Objective-aware category selection; bottleneck-driven upgrades (capacity, safety, recsys, adtech); retention-first market expansion (`retention30 >= 0.25 && satisfaction >= 52`). |
| **Cinema Ops** | Calibrated opex (`$0.0022M` booked / `$0.00045M` idle per screen/week); computes genuine market headroom subtracting rival-owned screens. |
| **Marketing** | Coordinated via `SharedMarketingEntry` (`canRunMarketing` / `recordMarketingRun`) cooldowns to prevent duplicate campaigns across roles; respects awareness saturation `< 0.72`. |
| **Finance** | Explicitly targets highest-APR loan via `FinanceSystem.repayLoan(..., loanId: loan.id)`, respects transaction caps, protects production/reserve cash via `freeCashForCompanyM`. |
| **Corporate Strategy** | Checks `acquireCompanies` / `foundSubsidiaries` permissions; evaluates strategic fit, debt load, reputation & regulatory odds; eliminates idle subsidiary spam. |

## 6. Honest Outcome Reporting (Zero Fake Multipliers)

All v61 fallback multipliers (`actualCostM * 0.6`, `totalPaidSubscribersM * 3.2`) were removed from `_reviewOutcomes()`. Decisions now record `baselineMetricValue`, `metricLabel`, `entityKey`, and explicit `outcomeStatus`:

- `pending_evaluation` — Unfinished movies/games/social launches stay open (`reviewed = false`, `reviewDay += 45`) instead of being closed with fabricated returns.
- `measured` — Observed actual profit/revenue delta once released or settled.
- `insufficient_data`, `indirect_impact`, `estimated_contribution` — Honest labels for non-attributable or multi-factor actions.

Inactivity reasons are tracked per role in `v62.inactivityReasonByRole[role.id]` and displayed directly in the UI so players always know why an assistant paused or skipped spending.
