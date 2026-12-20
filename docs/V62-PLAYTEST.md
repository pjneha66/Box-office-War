# Box Office War v62.0.0 — Playtest & Verification Report

## Environment & Testing Honesty

- **Local environment (Termux on Android):** Dart SDK `3.14.4`, `git`, `gh` CLI.
  - **No local Flutter SDK** (`flutter` binary unavailable in Termux).
  - **No local Android emulator or adb device session** — physical Android UI screenshots were NOT captured locally.
- **GitHub Actions CI (Linux runners):** Runs full `dart analyze --fatal-infos`, complete `bow_sim` test suite (including 25-year & 50-year balance tests), `flutter analyze --no-fatal-infos`, `flutter test` widget tests (320/360/390/412 portraits + 900x700 tablet + simplified 4-tab OTT UI + Assistant panel), and signed release APK compilation (`BoxOfficeWar-v62.0.0.apk`).

## Local Verification (`bow_sim` v60–v62, 32/32 PASS)

Executed against `packages/bow_sim` after `dart analyze --fatal-infos` (`No issues found!`):

- **v60 [1–12]:** `12/12 PASS`
  - `3y OmniEmpire`: `groupCash=$1.98B · games=15 · ip=135 · subs=1`
- **v61 [1–10]:** `10/10 PASS`
  - `2y AutoForge`: `projects=10 · launched=8`
  - `3y IntelEmpire`: `cash=$2.07B · games=16 (launched=14) · snaps=36 · evals=60 · articles=60`
- **v62 [1–10]:** `10/10 PASS`

## End-to-End Playtest Scenarios (A–H) & Measured Results

| Scenario | Setup | Verified Outcome |
|---|---|---|
| **A + F** | Player makes manual mid-budget drama (`Auteur Feature`) while OTT (`Movie Studio Priority`), Game Studio (`Nova Games`), and Social (`VibeClip`) operate autonomously (2.3 years). | Manual movie completed & released cleanly; `cash=$2.25B`, `ottSubs=28.47M`, `games=15 (13 launched)`, `socMau=11.43M`, `proposals=6`. |
| **B** | Platform 1 (`Ott62+`): `createOriginalMovies=false`, `licenseMovies=true` (180 days). | Zero original movies greenlit by OTT assistant; non-exclusive licenses accurately labeled `(non-exclusive)`. |
| **C** | Platform 1 autonomous + Platform 2 (`IndieStream`) explicitly `OFF`. | `IndieStream` received **0** assistant decisions, **0** proposals, and **0** scheduled premieres. |
| **D** | Autonomous mobile game studio with multi-genre evaluation & focus parameter forwarding. | Created **15** games, launched **13** legitimately; profitable 72-month live-service hit NOT retired. |
| **E** | Autonomous social platform (`RetainApp` + `VibeClip`) with retention-first gate (`retention30 >= 0.25 && satisfaction >= 52`). | Weak-retention app blocked premature market expansion; healthy app grew to `11.43M` MAU within budget. |
| **G** | Disable `social:<id>` mid-career at day 500. | Executed count froze immediately (`== socExecAtDisable`) with zero new automated commitments. |
| **H** | Save & reload at day 60 while autonomous assistants operate, then run 90 more days. | Identical `cashM` and `gameProjects.length` vs uninterrupted seed run (100% deterministic). |
| **Difficulty Matrix** | `easy`, `normal`, `hard` (1 year autonomous OTT each). | Zero NaNs, negative debt anomalies, or invariant failures across all 3 difficulties. |

## Real Bugs Caught & Fixed During Playtesting

1. **`entityProfileFor` auto-disable bug (`assistant_system.dart`):** Tracking `ep.spentYearM` after a business's first execution called `entityProfileFor()`, which auto-inserted a default disabled `EntityManagementProfile` (`enabled: false`), silently turning newly founded game studios, social apps, and cinemas **OFF** after a single action. Fixed by updating only existing explicit profiles.
2. **Rival OTT commissioning onto the player's studio (`rival_ai_system.dart`):** `CommissionSystem.eligibleProducers` included `c.isPlayer`, letting a rival OTT platform force-commission `"Hollow Reckoning"` on the player's company. Filtered `.where((c) => !c.isPlayer)` for rival AI calls.
3. **`_gatherOtt` ignoring v62 `entityModes` (`assistant_system.dart`):** `_gatherOtt` checked only legacy `v61.entityProfiles`, generating wasted proposals & `blocked` log entries for v62 `OFF` platforms. Switched to `AssistantGovernance.effectiveEntityMode(...)`.
4. **Blank failure rationales & creation `targetId` linking (`assistant_system.dart`):** Failure logs printed `res.message` (empty on `SimResult.failure`) instead of `res.error`, and creation actions recorded studio/platform ID instead of the newly created movie/game ID. Both fixed.
5. **Blocked decision traceability (`assistant_system.dart`):** Blocked entries now record `entityKey` cleanly.

## Known Limitations

- No physical Android device screenshot capture or frame-time profiling was performed locally in Termux; UI layout responsiveness (`320/360/390/412` portrait and `900x700` tablet) is verified by automated Flutter widget tests on GitHub Actions CI.
- `mobile/test/widget_test.dart` exercises the simplified 4-tab OTT UI (`Overview`, `Content`, `Growth`, `Assistant` + `Storefront` preview), `Quick Setup`, and `Movie Studio Priority`, but does not automate a full multi-year interactive tap-through on Android hardware.
- Advanced sub-flows inside OTT (`Content` / `Growth` chip strips) retain existing v52/v61 sheet widgets without redesigning every nested modal.

## v62.1.0 Deep Gaps Verification (`35/35` Local v60–v62.1 PASS)

After adding full essential crew selection, editable proposals, 9 new validated assistant actions (38 total `actionId`s), 8-step wizard growth targets, and quarterly/annual reports (`maxReports = 48`):

- `dart analyze --fatal-infos`: `No issues found!`
- `v60 [1–12]`: `12/12 PASS` (`3y OmniEmpire`: `groupCash=$1.98B · games=15 · ip=135 · subs=1`)
- `v61 [1–10]`: `10/10 PASS` (`2y AutoForge`: `projects=10 · launched=8`; `3y IntelEmpire`: `cash=$1.87B · games=15 (launched=13) · snaps=36 · evals=60 · articles=60`)
- `v62 [1–10]`: `10/10 PASS` (`Scenario A-G 2.3y`: `cash=$2.72B · ottSubs=45.75M · games=11 (launched=9) · socMau=11.43M · proposals=25`)
- `v62.1 [1–3]`: `3/3 PASS`
  - `[1]` Essential crew (`writer`, `cinematographer`, `editor`, `composer`) picked & forwarded; invalid edits rejected; valid edits re-forecasted; `v62.0` proposal JSON without `'crew'` loads cleanly.
  - `[2]` `weekly`, `monthly`, `quarterly`, and `annual` `ExecutiveReport`s all retained after raising `maxReports` from `14` to `48`; refinancing proposal respects approval gate.
  - `[3]` Game publishing deal & expansion DLC executed through `GamePublishingSystem`; cinema assistant reallocated screens from low-yield to high-yield active `CinemaBooking`.
