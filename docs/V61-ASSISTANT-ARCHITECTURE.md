# Box Office War v61.0.0 — Assistant 2.0 & Budget Engine Architecture

## Core Fixes Over v60

1. **Candidate Fallback & Affordable Multi-Action Bundles (`assistant_system.dart`)**
   - `_plan()` scores ALL enumerated candidates with `riskTolerance + plan.adaptiveRiskDelta`, filters out per-action cooldown keys (`blockedUntilDayByKey`), and iterates down the FULL ranked list instead of stalling when #1 is blocked or awaiting CEO approval.
   - Executes up to 2 affordable non-conflicting actions per planning cycle, while reserving funds on pending approvals so competing assistants cannot spend the same dollars.
   - Records a 14-day cooldown on blocked items (21 days on execution failures) so impossible actions are never repeatedly attempted.
2. **Unified Company Budget Reservation Engine (`assistant_budget_engine.dart`)**
   - Enforces free cash on the **ACTUAL paying company's ledger**, never solely consolidated group cash.
   - `freeCashForCompanyM = cashM - (assistantMinReserveM + companyMonthlyObligationsM + activeReservedM + playerReservedCashM + emergencyLiquidityM)`.
   - Tracks `immediateM`, `futureCommitmentM`, and `recurringMonthlyM` separately without double counting.
   - Approval-time revalidation passes `excludeReservationKey: 'appr_<id>'` so the assistant verifies current liquidity before executing an approved request.
3. **Structured Multi-Task Manager (`AssistantTask`)**
   - Supports multiple tasks per role/entity with `priority` (1–4), `maxBudgetM`, `dependencyTaskIds`, `progress` (`0..1`), states (`pending`, `planning`, `inProgress`, `blocked`, `awaitingApproval`, `completed`, `failed`, `cancelled`), failure explanations, and recurring renewals.
   - `parseStructuredTasks()` validates natural-language goals and rejects vague/unparseable directives.
4. **Per-Business Management Profiles (`EntityManagementProfile`)**
   - Independent strategy, annual budget cap (`annualBudgetM`), target markets, enable/mode toggle, and policy flags (`originals_only`, `prefer_licensing`, `low_budget_profitable`, `weekly_retention`, `auto_renew_hits`) keyed by `ott:<id>`, `game_studio:<id>`, `social:<id>`, or `sub:<id>`.
5. **OTT Executive 2.0**
   - 180-day content drought detection commissions REAL original direct-to-OTT movies (`$8M` indie / `$24M` mid) and multi-episode original series via `MovieSystem.greenlightMovie` and `SeriesSystem.greenlightSeries`.
   - Renews profitable completed seasons (`ott_renew_series`) and schedules only **delivered** originals via `ProgrammingCalendarSystem.scheduleMoviePremiere` (zero free content bypass).
6. **Game Studio Assistant 2.0**
   - Fixes the v60 `'openWorld'` camelCase bug (`'open_world'` snake_case) and maps all 14 `GameGenre`s to realistic market demand trends.
   - Evaluates multiple project budget tiers (`min*1.15`, `min*1.9`, `cap*0.72`) and selects the best **risk-adjusted ROI** instead of maxing the ceiling.
7. **Evaluations & Deterministic Adaptation (`AssistantEvaluation`)**
   - Monthly/annual scorecards compare expected vs actual outcomes, tasks completed/failed, avoided waste, and budget utilization.
   - Deterministically tightens `adaptiveRiskDelta` when outcomes miss expectations (`<75%`) and loosens slightly on consistent hits (`>105%`), with zero LLM/network dependency.
