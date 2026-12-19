# Box Office War v50 — Phase 0 Audit & Rebuild Architecture

**Date:** 2026-12-19  
**Source References:** `v48.4.0` (Web/Capacitor) · `native-v49.0.0` / `main` (`56e01d2`, Flutter/Dart/Kotlin/GLSL)  
**Development Branch:** `rebuild/v50-movie-ott` (`main`, `v48.4.0`, and `native-v49.0.0` remain untouched)

See also: `AGENTS.md`, `docs/GAME-LOGIC.md`, `docs/GRAPH-MAP.md`, `docs/DECISIONS.md`.

## Key Audit Highlights

### Web `v48.4.0`
- Shadowed `DATA.*` constants (`SAVE_VERSION` assigned 6×: 4..15; `WINDOWS` overwritten; `RATINGS` overwritten causing `expectedWeightOf()` = 0 / -0.1056; `DF_TIERS` overwritten).
- Migration `9` reads global `G.week` instead of `s.week` (cold-boot crash).
- Unseeded `Math.random()` and non-persisted `nid()` counter (ID collisions after load).
- Direct cash writes bypassing the ledger (`mezzanineLoan`, `repayMezzanine`, `goPublic`, `secondaryOffering`, `claimLegacy`, `star_scandal`, `syndication-tv.js`, `exhibition-plf-concessions.js`).
- Double Pay-1 payout (`tickPay1()` + `maybePay1()` = 12% WW).
- Streamer launch threshold mismatch (`canLaunchStreamer`: 40/250 vs `launchStreamer`: 35/140).
- Dead OTT fields/hooks (`adRevenue`, `econStreamChurnMult`, `outputDeal`, `ownWindow`).
- `euShareOf()` geography bug (`toronto`/`queensland` counted as EU, `|| true` filter).
- Double `ageTalent()` call in Week 1; human roster truncated via `.slice(-52)`.
- `applyBailout()` double-counts debt + `G.mezz`; `applyFiresale()` never removes assets; `runAwards()` double-pays Best Picture.
- Disconnected extensions (`theater-chains.js`, `exhibition-plf-concessions.js`, `event-cinema.js` double-cost charge, `physical-media.js` skipped last week + rounding to $0.0M, `box-office-collection-engine.js` `reReleaseFilm` typo, `bond-market.js` outside `maxDebt()`, `tickRivalAI()` comment stubs, `rivalAcquire()` raw slate copy).

### Native `v49.0.0` (`mobile/`)
- OTT is only a passive `AssetDef('streamer')` upgrade.
- `_tickFinance()` both calls `spend('interest', interest)` AND adds `interest` onto `g.debt`.
- Direct `g.cash = 0` write on negative cash.
- `sellToStreamer()` adds fake `value * 2.1` to `g.totalWW`.
- `presales > 0` sets `f.intl = 0` instead of withholding studio rental only.
- `advanceWeek()` news return breaks when `g.news.length == 160`.
- Unseeded `Random()`, no schema migrations, no daily sim, no capacity-constrained BO, no global territories, no talent aging, no rival balance sheets/AI, no M&A.
- `NativeVault.looksLikeSave()` requires `"v"` inside the first 24 bytes of the JSON save.
- `AndroidManifest.xml` locks portrait orientation.

## Rebuild Package Layout

- `packages/bow_sim/` — Pure Dart simulation engine (zero Flutter imports, zero network, zero third-party runtime dependencies).
- `mobile/` — Flutter mobile/tablet UI (responsive dark & light themes, 5 tabs: Home, Movies, OTT, Market, Company), reusing Kotlin native edge (`com.pjneha66.boxofficewar`, `NativeVault`, haptics, tones, ambient, widget, tile, shortcuts, signing) and 4 GLSL shaders.
- `.github/workflows/flutter-v50.yml` — CI workflow for `flutter analyze`, `flutter test`, and Android APK build.

## Architectural Decisions Log

1. **Package boundary enforcement:** Pure Dart simulation lives in `packages/bow_sim/` with zero Flutter imports; `mobile/` depends on `path: ../packages/bow_sim`.
2. **Offline zero-dependency test runner:** `packages/bow_sim/tool/test_runner.dart` runs all test suites directly with `dart run` (no pub.dev downloads required), while `mobile/test/` provides standard `flutter_test` suites for CI.
3. **Deterministic daily tick:** `advanceWeek()`, `advanceMonth()`, and `advanceDays()` all step one day at a time through `advanceDay()`. Single-day vs multi-week stepping yields bit-identical state.
4. **Central ledger with idempotency:** Every cash movement routes through `Ledger.earn` / `Ledger.spend` with private `_cash`, category validation, and optional idempotency key preventing duplicate payments. Operating net excludes `financing`.
5. **Dual-primary business architecture:** Theatrical Movies and OTT Streaming Platforms are co-equal pillars connected through release windows, licensing rights, auctions, subscriber lift, spin-offs, shared talent/franchises, and consolidated + divisional accounting.
6. **Save format & compatibility:** Versioned envelope (`"v": 50` as first JSON key for `NativeVault`), CRC/FNV-1a integrity check + SHA-256 native vault, persisted PRNG state & monotonic ID counter, explicit migrators from `native-v49.0.0` (`v: 1`) and `web v48.4.0` (`v: 1..15` JSON/base64 export).
