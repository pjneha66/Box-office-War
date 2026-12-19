# Box Office War v60 — Playtest, Verification & Release Report

- **Branch:** `rebuild/v60-entertainment-empire`
- **Release Tag:** `native-v60.0.0`
- **APK Artifact:** `BoxOfficeWar-v60.0.0.apk` (`60.0.0+90`)
- **Base:** `native-v52.1.0` (`fd477ca`)

## Local Verification (Android Termux · Dart SDK 3.14.4)

- **`dart analyze --fatal-infos` (`packages/bow_sim`):** `No issues found!`
- **v60 regression suite (12 tests, isolated run):** `12 passed, 0 failed` (`25s`)
  - `v60 [1]` EraSystem historical gating & sandbox/manual unlocks — PASS
  - `v60 [2]` CorporateSystem subsidiary lifecycle, intercompany elimination (`$0.00` net) & cash-conserving divestiture — PASS
  - `v60 [3]` CinemaOpsSystem acquisition, screen buildout, PLF conversion, pricing, maintenance & weekly exhibitor P&L — PASS
  - `v60 [4]` GameStudioSystem full lifecycle (found → expand → tech → forecast → underfunded guard → greenlight → beta QA guard/pass → launch → monthly live-ops revenue → retire) — PASS
  - `v60 [5]` SocialPlatformSystem full lifecycle (found → upgrade → budgets → pre-launch expand guard → launch → `'uk'` expand → monthly P&L & `DAU <= MAU`) — PASS
  - `v60 [6]` AssistantSystem defaults OFF, Advisory `$0` spend, limits, min cash reserve & Emergency Stop — PASS
  - `v60 [7]` AssistantSystem custom task parser, preset goals, progress tracking & unparseable task rejection — PASS
  - `v60 [8]` IpRegistrySystem real-entity sync, protection locks, intercompany vs cash-conserving third-party licensing — PASS
  - `v60 [9]` SaveMigrations v52.1 (schema 54) → v60 (schema 60), assistants OFF, round-trip preservation — PASS
  - `v60 [10]` 180-day determinism with games, social, cinema ops & autonomous assistants — PASS
  - `v60 [11]` SaveValidator catches corrupted v60 invariants (`DAU > MAU`, negative spend counter) — PASS
  - `v60 [12]` 3-year full Entertainment Empire run (`groupCash=$85.39M · games=0 · ip=53 · subs=1`) — PASS
    *(Note: autonomous `gameStudio` assistant kept cash above its default `$60M` reserve after the `$50M` subsidiary capitalization & cinema chain purchase.)*
- **Pre-existing v50–v52.1 suite (through 25yr Movie-Only & 25yr OTT-Only):** All passing locally before moving the 50yr + full suite execution to GitHub Actions Linux CI for speed.
  - 25y Movie-Only (`establishedStudio`): `cash=$16.13B`, `movies=752`, `awards=200`, `talent=99`
  - 25y baseline (`25y` earlier run): `cash=$7.25B`, `movies=698`, `awards=200`, `talent=106`
- **Cross-check of Flutter UI calls to `bow_sim`:** 59 system calls checked across `mobile/lib/ui/empire/*.dart`, `0` missing symbols.

## Environment Limitations

- **No local Flutter SDK** is installed in this Termux environment (`flutter: command not found`). Therefore `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build apk --release` are verified directly by GitHub Actions CI (`.github/workflows/flutter-v50.yml`).
- Local Android device/emulator manual visual QA was not performed in this session.

## CI & Release Pipeline Checklist

- [ ] Push `rebuild/v60-entertainment-empire` and verify `bow_sim` job passes (including 25yr/50yr runs + all v50–v60 tests)
- [ ] Verify `flutter_mobile` job passes (`flutter analyze --no-fatal-infos`, `flutter test`, signed/verification `flutter build apk --release`)
- [ ] Tag `native-v60.0.0`, push tag, and verify GitHub Release publishes `BoxOfficeWar-v60.0.0.apk`
