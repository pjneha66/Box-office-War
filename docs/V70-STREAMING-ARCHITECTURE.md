# Box Office War v70.0.0 — Streaming Empire Architecture (v63–v70)

## Module Map

- [`packages/bow_sim/lib/src/models/v70_models.dart`](../packages/bow_sim/lib/src/models/v70_models.dart) — Additive `WorldState.v70` (`currentSchemaVersion = 70`): `OttLifecycleStage`, `V70PlatformAccounting`, `AdSponsorshipContract`, `V70LeaderboardEntry`, `V70AlternativeEval`, `V70StreamingState`.
- [`packages/bow_sim/lib/src/systems/streaming_empire_system.dart`](../packages/bow_sim/lib/src/systems/streaming_empire_system.dart) — Pure Dart offline simulation engine covering v63–v69.
- [`packages/bow_sim/lib/src/systems/ott_system.dart`](../packages/bow_sim/lib/src/systems/ott_system.dart) — Wired monthly/daily hooks (mystery 44% deduction removed, dynamic 8-segment plan choice, sponsorships, TVOD/EST, title attribution, multi-platform market-share fix).
- [`packages/bow_sim/lib/src/systems/world_simulation.dart`](../packages/bow_sim/lib/src/systems/world_simulation.dart) — Calls `StreamingEmpireSystem.refreshLeaderboard(state)` monthly after `OttSystem.tickMonthly(state)`.
- [`packages/bow_sim/lib/src/systems/assistant_system.dart`](../packages/bow_sim/lib/src/systems/assistant_system.dart) — Calls `compareOttAlternatives`, `evaluateSeriesRenewal`, `isSeriesTitle`, and `recordPlatformContentCashOut`.
- [`mobile/lib/ui/ott/v70_ott_views.dart`](../mobile/lib/ui/ott/v70_ott_views.dart) — `V70TimeAdvanceBar`, `V70OttAccountingCard`, `V70OttSegmentMixCard`, `V70OttSponsorshipCard`, `V70OttLeaderboardCard`, `V70OttChartsSection`, `showV70TitleDetailSheet`.
- [`mobile/lib/ui/ott/ott_tab.dart`](../mobile/lib/ui/ott/ott_tab.dart) — Simplified equal-width 4-tab layout (`Home`, `Content`, `Business`, `Assistant`) + `Storefront` preview.
- [`mobile/lib/ui/v62/business_assistant_panel.dart`](../mobile/lib/ui/v62/business_assistant_panel.dart) — Structured Directive input + 3-Alternative Strategic Comparison display.
- [`mobile/lib/services/game_controller.dart`](../mobile/lib/services/game_controller.dart) — Authoritative `advanceUntilNextPremiere`, `advanceUntilProductionCompletes`, and `advanceUntilApprovalNeeded`.

## Milestone Coverage

| Milestone | Implemented Core |
|---|---|
| **V63 — Engine 3.0** | Per-platform `V70PlatformAccounting` (cash flow vs accounting profit, 24-mo straight-line amortization, runway, break-even subs, 12-mo forecast), 6-tier `OttLifecycleStage`, mystery 44% deduction removed, multi-platform share fixed. |
| **V64 — Title Analytics** | Normalized non-double-counted monthly attribution; Daily Top 10 Movies/Series, Weekly, All-Time, Originals, Profitable Licensed & Underperforming charts; clickable Title Performance Page. |
| **V65 — Content & Series Studio** | Unified 12-format catalog (`original_movie`, `limited_series`, `multi_season`, `anthology`, `documentary`, `docuseries`, `reality`, `animated_series`, `children`, `standup`, `regional`, `live_ent`); profitability/retention/talent-aware `evaluateSeriesRenewal`. |
| **V66 — Streaming Wars** | Monthly competitive `V70LeaderboardEntry` ranking all player + rival services by subscribers, revenue, profit, share & originals; insolvent rival platform closure after 10 loss months. |
| **V67 — Dynamic Subscriber Economy** | 8-segment customer-choice plan distribution scoring price elasticity, ad fatigue, originals, movies & live sports; transactional TVOD/EST ledger settlement. |
| **V68 — Ads & Live Streaming** | Effective fill rate & CPM, `AdSponsorshipContract` brand deals settled into `TxCategory.ottAds`, ad-load satisfaction drag, live PPV/sports via `BroadcastRightsSystem`. |
| **V69 — Assistant 3.0** | `compareOttAlternatives` (3+ alternatives vs Do Nothing), `applyNaturalDirective` (parses sub/budget/priority/no-original-movies directives; rejects unsupported text), full crew & editable proposals, central `AssistantGovernance` & `AssistantBudgetEngine`. |
| **V70 — Complete OTT Redesign** | Equal-width 4-tab UI (`Home`, `Content`, `Business`, `Assistant`) + `Storefront`, clickable posters/charts, collapsible analytics, authoritative smart time advancement. |

## Save Compatibility

- Schema bumped cleanly from `62` → **`70`** (`'v'` stays the first JSON key for Kotlin `NativeVault.looksLikeSave`).
- `SaveMigrations.loadOrMigrate` upgrades `web-v48.4`, `native-v49`, `v50`, `v51`, `v51.1`, `v52`, `v52.1`, `v60`, `v61`, and `v62` saves to schema `70` without enabling any new autonomous permissions.
