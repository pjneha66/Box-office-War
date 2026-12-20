# Box Office War v70.0.0 — Playtest & Verification Report

## Environment Honesty

- **Local (Termux on Android):** Dart SDK `3.14.4`, `git`, `gh` CLI.
  - No local `flutter` binary and no attached Android emulator/device — real Android UI screenshots and on-device frame-time measurements were NOT captured locally.
- **GitHub Actions CI (Linux):** Runs `dart analyze --fatal-infos`, full `bow_sim` test suite (128 tests incl. 25-year & 50-year stress tests), `flutter analyze --no-fatal-infos`, `flutter test` widget tests (320/360/390/412 portraits + 900×700 tablet + V70 4-tab OTT + Storefront), and signed release APK compilation (`BoxOfficeWar-v70.0.0.apk`, `70.0.0+120`).

## Local Verification (`bow_sim` v60–v70: `43/43 PASS`)

- `dart analyze --fatal-infos`: `No issues found!`
- `v60 [1–12]`: `12/12 PASS` (`3y OmniEmpire`: `groupCash=$3.73B · games=13 · ip=130 · subs=1`)
- `v61 [1–10]`: `10/10 PASS` (`2y AutoForge`: `projects=9 · launched=7`; `3y IntelEmpire`: `cash=$3.97B · games=12 (launched=10) · snaps=36 · evals=60 · articles=60`)
- `v62 [1–10]`: `10/10 PASS` (`Scenario A-G 2.3y`: `cash=$4.23B · ottSubs=44.16M · games=16 (launched=14) · socMau=11.43M · proposals=29`)
- `v62.1 [1–3]`: `3/3 PASS`
- `v70 [1–8]`: `8/8 PASS`

## V70 Milestone & Scenario Highlights

| Test | Measured Result |
|---|---|
| `v70 [1]` V63 Engine 3.0 | Two platforms tracked independently; 12-month forecast populated; cash flow vs accounting profit separated; mystery 44% deduction removed; multi-platform `marketShareOtt` aggregated cleanly. |
| `v70 [2]` V64 Title Analytics | Top 10 Movies/Series/All-Time charts populated from active delivered catalog; title subscriber attribution bounded `<=` actual platform gross adds (no double-counting). |
| `v70 [3]` V65 Content Studio & Renewal | All 12 streaming content formats exposed; Q88 weak-retention (28%) show rejected for renewal; high-retention (82%) profitable hit approved. |
| `v70 [4]` V66 Leaderboard & V67 8-Segment Economy | Monthly leaderboard ranked `#1..N`; raising Premium price from `$14.99` to `$49.99` shifted subscribers dynamically across 8 segments; TVOD revenue settled via ledger. |
| `v70 [5]` V68 Sponsorships | Signed `$4.0M/mo` sports deal with `1.8` ad-load penalty; exact `$4.0M` booked into `TxCategory.ottAds`; satisfaction declined honestly. |
| `v70 [6]` V69 Assistant 3.0 | Compared `>= 3` feasible alternatives vs Do Nothing; parsed all 3 exact natural directives (`10M subs / $100M yr`, `focus on theatrical movies`, `no original movies / acquire & series`); rejected nonsense directive. |
| `v70 [7]` Migration & Determinism | `v62 -> v70` preserved advisory mode, kept disabled assistants OFF, clean empty defaults; identical `cashM` & `paidSubscribersM` across save/reload. |
| `v70 [8]` OTT-only 2yr / Movie-only 1yr / Multi-difficulty | `V70 OTT-only 2y`: `cash=$528.0M · subs=8.54M · stage=regional_challenger · rev=$91.45M · prof=$32.47M · leaderboard=5`. Movie-only and easy/normal/hard Combined runs passed invariants. |

## Known Limitations

- No physical Android device screenshots or hardware GPU profiling were captured locally.
- The existing 43 non-fatal `flutter analyze` lints/warnings under `--no-fatal-infos` remain unchanged.
- `V70OttAccountingCard` & `V70OttChartsSection` reuse the existing bundled cinematic artwork engine and color grades rather than shipping an embedded image-generation ML model.
- Existing `ott_tab.dart` nested modal sheets (`ott_sheets.dart` / `ott_studio_views.dart`) are preserved intact under the simplified V70 `Home / Content / Business / Assistant` structure.
