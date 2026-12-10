# TASKS — overnight rebuild board

Legend: [x] done · [~] in progress · [ ] queued · [!] blocked

## Architect
- [x] Inspect repo, stack, release gate, save format
- [x] Write `docs/ANALYSIS.md` (how the game works, bugs, UX debt)
- [x] Confirm branch `rebuild/overnight` and push access
- [x] Decide stack: keep vanilla web + Capacitor (D2)
- [x] Decide rules source: shipped v47.7 rules (D1)

## Game logic
- [x] Create pure `logic/game-rules.js` (no DOM/storage)
- [x] Move opening base, star factor, marketing effect, legs/decay, weekly gross,
      rentals, holiday/piracy, breakeven, ledger net, competition into the module
- [x] Delegate `engine.js` to the module, keep inline fallback (D3)
- [x] Unit tests for every formula + edge cases (`test/game-rules.mjs`, 68 checks)
- [x] Wiring tests proving delegation (`test/game-rules-wiring.mjs`, 16 checks)
- [x] Load module in app, service worker, APK bundle, smoke harness

## UI / UX (mobile-first)
- [x] Fix broken `#modalRoot` selector in `lot-gameplay.css`
- [x] Verify 360×800, 390×844, 412×915: launch, Home, Create, Market, More
- [x] Screenshot each size; fix any overflow/overlap/cut-off text found
- [x] Re-check Studio Lot and People dialog at 360 px width
- [x] Confirm 48 px touch targets and bottom-reachable primary actions

## QA
- [x] Run fast suite (`npm test`) after the rules extraction
- [x] Run guard suites (`test:guards`)
- [x] Run packaging/offline test (`test:packaging`)
- [x] On-device emulator check: install, launch, new career, week advance,
      force-stop + save resume (Android 15 arm64)
- [x] Playwright mobile e2e (`test/e2e-smoke.spec.js`) — installed
      `@playwright/test`, runs on system Chrome, 14/14 passing; stale Box Office
      section count and scroll-rail assertions updated
- [x] Record results in `docs/TEST_REPORT.md`

## Build / release
- [x] Bump version to 48.0 (build.gradle 69, version.json, index meta)
- [x] Commit, push `rebuild/overnight`, merge `main` if green
- [x] Tag `v48.0`, let Actions build + sign the APK
- [x] Verify APK signature and embedded version, publish download link
- [x] Update README (rules, screenshots, run/build/install, APK link)
- [x] Write `RELEASE_NOTES.md` and `docs/MORNING_REPORT.md`

## v48.2 release (Android back + e2e)
- [x] Bump version to 48.2 (build.gradle 71, version.json, index meta, asset queries)
- [x] Advance offline cache to `bow-v142-cache`
- [x] Suite exit 0, e2e 14/14, packaging exit 0, mobile audit 14/14
- [x] Tag `v48.2`, Actions built and published the signed APK
- [x] Verify certificate matches v48.1 (`e09e7ce9…ecac2d`), installed over
      v48.1 on the emulator, career resumed, back chain verified end to end
- [x] Update STATUS, README links and device screenshots
      (`assets/screenshots/v48.2/`)

## E2E suite revived (post v48.1)
- [x] `@playwright/test` dev dependency; `npm run test:e2e` uses system Chrome
      (`channel: "chrome"` or `CHROME_PATH`)
- [x] Box Office subtab count 7 → 10; rail assertions allow the by-design
      horizontal scroll (each control must scroll fully into view)
- [x] Added missing section emojis for Events, Formats and Physical media
- [x] 14/14 e2e flows pass; suite, packaging and mobile audit re-run green

## Android back fix (post v48.1, ships next APK)
- [x] Root cause: Capacitor 8 `BridgeActivity` has no back interception; back
      finished the Activity with sheets/subtabs open
- [x] `window.bowBack()` in `ui.js`: sheet/dialog → desk root → exit; locked
      decision dialogs consume the press without dismissing
- [x] `OnBackPressedCallback` in `MainActivity` calls `bowBack()` via
      `evaluateJavascript`, with a pending flag against double presses
- [x] jsdom step `android back: sheet first, then desk root, then exit`
- [x] Suite exit 0, packaging exit 0, offline cache `bow-v140-cache`
- [x] Emulator chain: More sheet → Inbox sheet → Mega-chains → chart root →
      launcher (saves intact)

## v48.1 release (UI passes 1–4)
- [x] Bump version to 48.1 (build.gradle 70, version.json, index meta, asset queries)
- [x] Advance offline cache to `bow-v139-cache`
- [x] Suite (exit 0), packaging (exit 0), mobile audit (14/14), 69-screen sweep (0 flags)
- [x] Tag `v48.1`, Actions built and published the signed APK
- [x] Verify certificate matches v48.0 (`e09e7ce9…ecac2d`), install over v48.0 on
      emulator, resume saved career, check rail + More sheet on device
- [x] Update STATUS, RELEASE_NOTES and README
