# TEST REPORT — v48.0 overnight build

Run: 2026-12-11, macOS arm64, Node v24.22.1, Google Chrome (puppeteer-core).

## Verdict

**ALL GREEN.** `npm test` exits 0, `npm run test:packaging` exits 0, and the
360/390/412 px mobile audit passes with zero page errors, zero horizontal
overflow and zero undersized touch targets.

## 1. Pure rules (`npm run test:rules`)

| Suite | File | Result |
| --- | --- | --- |
| Rule formulas | `test/game-rules.mjs` | 68 checks passed |
| Engine wiring / fallback | `test/game-rules-wiring.mjs` | 16 checks passed |

Covers rentals, weekly gross, decay, legs clamps and edge cases, marketing
saturation/effects, star factor (scandal/toxic floors), opening base/clamp,
holiday and piracy, breakeven, ledger net (financing excluded, rounding),
competition factor, plus sentinel spies proving `engine.js` delegates to
`logic/game-rules.js` and still works when the module is absent.

## 2. Game + UI suites (`npm test`)

| Suite | Result |
| --- | --- |
| `test/smoke.js` — full scripted playthrough | ALL CHECKS PASSED |
| `test/collection-engine.mjs` | 25 checks passed |
| `test/ui-test.mjs` — 39 feature flows in jsdom | UI TEST PASSED |
| `test/balance.js` | BALANCE HARNESS PASSED |
| `test/scenario-playthrough.mjs` | ALL SCENARIOS PASSED |
| `test/sandbox-audit.mjs` | ALL SANDBOX CHECKS PASSED |
| `test/stage-division.mjs` | STAGE DIVISION SUITE PASSED |
| `test:guards` (7 suites) | ALL PASSED, incl. 127 guarded hooks and bundle integrity |

Guard chain: handler-name bridge, callable-state guard, desk actions (106 desks
rendered, all interactive/gated/read-only), duplicate globals, style coverage,
no-phantom-hooks, bundle/integrity.

## 3. Packaging / offline (`npm run test:packaging`)

PASS — offline precache manifest complete, `index.html` references precached,
web ↔ APK bundle parity, original art and vendor atlases intact, Capacitor
native staging matches the rebuilt `apk/www` tree, no service worker inside the
APK.

## 4. Mobile audit (`test/mobile-audit.cjs`)

Chromium at 360×800, 390×844, 412×915; portrait, touch enabled.

| Viewport | Home | Create | Market | More | Page errors |
| --- | --- | --- | --- | --- | --- |
| 360×800 | 0 overflow, 0 small targets | 0 overflow, 0 small targets | 0 overflow | 0 overflow | 0 |
| 390×844 | 0 overflow, 0 small targets | 0 overflow, 0 small targets | 0 overflow | 0 overflow | 0 |
| 412×915 | 0 overflow, 0 small targets | 0 overflow, 0 small targets | 0 overflow | 0 overflow | 0 |

A 360 px sweep of every main tab and visible subtab also reports zero page
errors. Screenshots: `assets/screenshots/v48.0/`. Raw data:
`docs/mobile-audit-v48.json`.

Note: the Create view has a deliberate horizontally scrollable genre board; it
is counted as wide elements but does not overflow the page (scrollWidth ==
viewport at every size).

## Fixes verified by this run

1. Stale `ui-test.mjs` Industry heading assertion updated to the v47.3+ copy.
2. `apk/build-www.js` now creates nested output dirs (`logic/game-rules.js`).
3. Capacitor staging refreshed so packaging parity passes.
4. `mentor-pool` dead-end removed: when no pairing exists the desk now offers a
   working "Advance a week" action instead of rendering only stat rows.
5. Portrait touch targets: genre chips, script-market filters, modal close,
   produce/develop actions and the genre-board link are now 44 px minimum.

## Not run here

- ~~Playwright e2e (`test/e2e-smoke.spec.js`): `@playwright/test` is not
  installed~~ — later revived: `npm run test:e2e` runs all 14 flows on the
  system Chrome and passes. See `docs/STATUS.md`.
- Gradle APK assembly: left to GitHub Actions (signed keystore secrets).
