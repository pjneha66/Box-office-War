# Box Office War v60 — Entertainment Empire Architecture

- **Branch:** `rebuild/v60-entertainment-empire`
- **Base:** `native-v52.1.0` (`fd477ca`)
- **Schema version:** `60` (`WorldState.currentSchemaVersion`)
- **Package version:** `60.0.0+90`

## Overview

v60 expands `packages/bow_sim` from a Movie & OTT simulator into a unified, multi-division Entertainment Empire simulation while preserving 100% of v50–v52.1 gameplay, save compatibility, determinism, and zero-dependency pure Dart execution.

All v60 state lives in an additive root container `EmpireState` persisted under `WorldState.toJson()['emp']`, allowing v52.1 and older saves to upgrade cleanly with zero data loss and all assistants defaulting **OFF** (`manual`).

## New Divisions & Ledger Topology

`BusinessDivision` in `packages/bow_sim/lib/src/core/ledger.dart` adds three operating divisions:

- `games` — `gameSales`, `gameMicrotransactions`, `gameDlc`, `gameSubscriptions`, `gameLicensingOut`, `gameDevelopment`, `gameMarketing`, `gamePlatformFees`, `gameServerCosts`, `gamePublishing`, `gameRoyalties`, `gameStudioPayroll`
- `social` — `socialAds`, `socialSubscriptions`, `socialCreatorRevenue`, `socialLicensing`, `socialInfra`, `socialModeration`, `socialCreatorPayouts`, `socialMarketing`, `socialProduct`
- `cinema` — `cinemaExhibition`, `cinemaConcessions`, `cinemaAdvertising`, `cinemaOperations`, `cinemaMaintenance`, `cinemaBooking`
- Plus `ipLicensingIn` (`movie` division) and three balance-sheet-only intercompany categories (`intercompanyLicense`, `intercompanyServices`, `subsidiaryCapital`) on `corporate` so internal group transfers never inflate consolidated operating profit.

## New `bow_sim` Modules

| Module | Path | Responsibility |
| --- | --- | --- |
| `empire_models.dart` | `packages/bow_sim/lib/src/models/empire_models.dart` | `TechEra`, `BusinessLine`, `Assistant*`, `Game*`, `Social*`, `CinemaOpsState`, `IpAsset`, `EmpireState` |
| `era_system.dart` | `packages/bow_sim/lib/src/systems/era_system.dart` | Historical year gating (1900–2032+) & sandbox/manual era unlocks |
| `corporate_system.dart` | `packages/bow_sim/lib/src/systems/corporate_system.dart` | Subsidiaries, capital injections, upstream dividends, cash-conserving divestitures, eliminated consolidation |
| `cinema_ops_system.dart` | `packages/bow_sim/lib/src/systems/cinema_ops_system.dart` | Screen buildout, PLF upgrades, pricing, maintenance backlog, weekly exhibitor P&L |
| `game_studio_system.dart` | `packages/bow_sim/lib/src/systems/game_studio_system.dart` | Game studios, project pipeline, forecasting, QA, launch, live-ops, monthly sales/servers |
| `social_platform_system.dart` | `packages/bow_sim/lib/src/systems/social_platform_system.dart` | Social product stages, capability upgrades, market expansion, MAU/DAU/creator economy P&L |
| `ip_registry_system.dart` | `packages/bow_sim/lib/src/systems/ip_registry_system.dart` | Shared IP registry synced from real entities, protection locks, intercompany & external licensing |
| `assistant_system.dart` | `packages/bow_sim/lib/src/systems/assistant_system.dart` | 8 autonomous executive assistants, task parser, spending caps, approvals, reports, emergency stop |

## `WorldSimulation` Tick Order (v60)

1. **Daily:** BoxOffice → Series → Commissions → Rights → RightsNegotiation → TalentNegotiation → MarketingCampaign → ProgrammingCalendar → WindowsSynergy → Ott → **GameStudio** → **SocialPlatform** → Festivals → **Assistant** → expire decisions
2. **Weekly (Sunday):** MovieWeekly → RivalAi → TalentRecovery → Expansions → **GameStudio** → **CinemaOps** → Finance → **Assistant** → ScriptMarket → shares/ledgers/charts
3. **Monthly:** AudienceCohort → Ott → **GameStudio** → **GameStudioMarketing** → **SocialPlatform** → **IpRegistry** → Finance → Economy → TalentCareer → Awards → **Assistant** → ledgers/objectives/charts
4. **Quarterly:** Finance → RivalAi → StrategicRival → ledgers/objectives
5. **Yearly:** shares → TalentAging → Franchise → ledgers/reset/charts

## Flutter UI Integration

All v60 interfaces reside under `mobile/lib/ui/empire/` (`empire_hub.dart`, `assistant_views.dart`, `divisions_views.dart`, `corporate_ip_views.dart`) and mount cleanly inside `CompanyTab` (`Empire` sub-tab) with a live summary strip on `HomeTab`. The bottom `NavigationBar` keeps 5 destinations for 320px portrait comfort.
