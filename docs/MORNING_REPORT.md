# MORNING REPORT — Box Office War overnight build

**Status: done and released.** Everything runs unattended; no credentials or
interactive sign-in were used. There is nothing you must do to get the build.

- **APK:** [BoxOfficeWar-48.0.apk](https://github.com/pjneha66/Box-office-War/releases/download/v48.0/BoxOfficeWar-48.0.apk) (22 MB, signed)
- **Release:** https://github.com/pjneha66/Box-office-War/releases/tag/v48.0
- **Source:** `main` at `f4c5186`, tag `v48.0`
- **Verified:** versionCode 69 / versionName 48.0, app-version meta 48.0,
  certificate SHA-256 `e09e7ce9de7aa632f3eae20f28b7036d57393d624eaa35576879bf7d34ecac2d`
  — identical to v47.7, so it installs over the old app without losing saves.

## What was built

1. **Rules engine as a pure module.** The box-office math was scattered through
   `engine.js`. It now lives in `logic/game-rules.js` (no DOM, no storage):
   rentals, opening weekend, star power, marketing saturation, legs/decay,
   weekly gross, holiday and piracy, breakeven, ledger net, competition. The
   engine delegates to it and keeps inline fallbacks, so old harnesses still
   work. 84 checks (68 formula + 16 wiring) lock it down.
2. **Mobile audit at the target widths.** New `test/mobile-audit.cjs` drives real
   Chromium at 360×800, 390×844 and 412×915: asserts no page errors, no
   horizontal overflow, and counts touch targets under 44 px. It also sweeps
   every visible tab/subtab at 360 px. Screenshots in
   `assets/screenshots/v48.0/`; raw data in `docs/mobile-audit-v48.json`.
3. **README + release notes** rewritten for v48.0: rules, screenshots, run,
   build, install. `RELEASE_NOTES.md` and `docs/TEST_REPORT.md` added.

## Bugs found and fixed

| Bug | Fix |
| --- | --- |
| Genre chips / market filters / dialog close / produce-develop buttons measured 36 px on portrait and were hard to tap | 44 px minimum rules in `system/vertical.css` (verified by audit: 0 small targets) |
| Stale UI test asserted the pre-v47.3 Industry heading ("Every desk. One industry.") | Assertion updated to the current subtitle; 24-system and ESG checks untouched |
| APK bundle build crashed copying nested `logic/game-rules.js` | `apk/build-www.js` creates nested output directories |
| Capacitor staging could go stale and fail packaging parity | Staging refreshed; packaging test green |
| Mentoring-pool desk rendered only stat rows when no pairing was possible (dead end) | Desk now offers a working "Advance a week" action in that state |
| Offline cache would serve the old shell | SW cache bumped to `bow-v138-cache`, all asset URLs cache-busted to 48.0 |

## Test results (all green)

`npm test` exit 0: rules 68 + wiring 16, smoke playthrough, collection engine 25,
39 UI flows, balance harness, scenario playthrough, sandbox audit, stage
division, and 7 guard suites (106 desks, 127 guarded hooks, bundle integrity).

`npm run test:packaging` exit 0: offline manifest, web ↔ APK parity, original
art, vendor atlases and Capacitor staging.

Mobile audit exit 0: 0 overflow, 0 page errors, 0 undersized targets at all
three widths. Full detail in `docs/TEST_REPORT.md`.

## APK verification

| Check | Result |
| --- | --- |
| Package | `com.pjneha66.boxofficewar` |
| versionCode / name | 69 / 48.0 |
| Embedded `app-version` | 48.0 |
| `logic/game-rules.js` inside APK | present, `?v=48.0` |
| Bundled web assets | 620 files |
| Signing cert SHA-256 | matches v47.7 exactly |

No device or emulator was attached when this report was first written; it has
since been verified on an Android emulator — see below.

## On-device verification (Android 15 emulator)

API 35 arm64 AVD (`praha_test`, Pixel 7 profile), headless, Google APIs image:

| Step | Result |
| --- | --- |
| `adb install BoxOfficeWar-48.0.apk` | Success |
| Cold launch | `MainActivity` resumed in ~1.5 s, no FATAL EXCEPTION in logcat |
| Start screen | renders portrait, safe areas correct, all buttons reachable |
| Create career | starts Y1 Jan W1, Home dashboard, bottom nav |
| Next Week | advances to W2, weekly events toasts, cash updates |
| Create tab | script market + genre chips render; chips meet 44 px |
| Force-stop + relaunch | start screen shows "SAVED CAREER · Blackwater Pics · Y1 W2 · $109.8M" |
| Resume career | restores the same W2 dashboard and cash |
| Portrait lock | `screenOrientation=1` in the manifest; no rotation |

Evidence: `assets/screenshots/v48.0/device-start.png` and
`device-home-resumed.png`. Only benign WebView code-cache warnings in logcat.

**One UX gap found:** the Android back button is not handled by the app. It
exits to the launcher even when the "More" sheet or a sub-tab is open. Nothing
crashes and saves are safe, but a native back handler that closes the top sheet
first, then returns to Home, would be the expected behavior. Not changed in
v48.0 because it needs a new build; tracked as a follow-up.

## What is not done / known gaps

- ~~**Android back button** is not intercepted~~ — fixed after v48.1:
  `window.bowBack()` in `ui.js` plus an `OnBackPressedCallback` in
  `MainActivity` now close the open sheet first, then return the desk to its
  root, and only then exit. Verified on the emulator; ships in the next APK.
- **Playwright e2e** (`test/e2e-smoke.spec.js`) did not run: `@playwright/test`
  is not installed locally. Its flows are covered by the jsdom UI suite plus the
  Chromium mobile audit and the on-device emulator pass.
- **Legacy `game/` tree** is still in the repo and still exercised by the desk
  guards; it is no longer shipped in the web bundle or APK. The planned Phase 6.5
  removal was not done tonight (nothing depends on it, but deleting 1,000+ files
  unsupervised was not worth the risk). It remains in git history either way.
- Root-app desk polish beyond the three audited tabs is unchanged; the audit
  swept all tabs at 360 px for errors and overflow but only screenshots
  Home/Create/Market/More.

## Decisions you may want to revisit

Full list in `docs/DECISIONS.md`; the ones worth a look:

- **D1** — your rules template was empty, so the shipped v47.7 mechanics were
  declared canonical and extracted verbatim. If you intended different numbers,
  `logic/game-rules.js` is now the single place to change them.
- **D4** — released as v48.0, not v1.0.0, to keep Android update ordering and the
  tag-based release gate consistent.
- **D10** — the mentoring dead end was fixed in the desk renderer rather than by
  relaxing the guard contract.
- **D11** — the stale UI assertion was corrected against the shipped UI.

## Commands (only if you want to reproduce)

```bash
npm ci
npm test                       # full suite
npm run test:packaging         # offline + bundle parity
CHROME_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  node test/mobile-audit.cjs   # 360/390/412 screenshots + audit
```

Install on Android: open the APK link on the phone, allow install from the
browser/file manager, tap the file. Saves are local to the app and survive
updates.
