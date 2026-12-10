# Box Office War v48.0

Fully offline Android release. Installs over earlier versions without losing saves
(versionCode 69, versionName 48.0).

## Highlights

- **Pure rules engine.** All box-office formulas now live in
  `logic/game-rules.js` — rentals, opening weekend, legs/decay, weekly gross,
  holiday and piracy effects, marketing saturation, star power, breakeven,
  ledger net and competition. The engine delegates to it, with inline fallbacks,
  and 84 unit/wiring checks lock the behavior down.
- **Phone-first QA.** Automated Chromium audit at 360×800, 390×844 and
  412×915: no page errors, no horizontal overflow, and 44 px minimum touch
  targets on Home, Create, Market and More. Full 360 px tab/subtab sweep too.
- **Touch fixes.** Genre chips, script-market filters, dialog close buttons,
  produce/develop actions and the genre-board link meet the 44 px target.
- **No dead-end desks.** The mentoring pool offers a working "Advance a week"
  action when no pairing is available.
- **Release plumbing.** The APK bundle copies the nested `logic/` directory;
  packaging tests verify web ↔ APK parity and Capacitor staging.

## Install

1. Download `BoxOfficeWar-48.0.apk` below on the phone.
2. Allow installs from the browser/file manager when prompted.
3. Open the app. Portrait, offline, saves stored locally.

## Test status

`npm test` green (rules, smoke, 39 UI flows, balance, scenarios, sandbox,
guards, bundle integrity) and `npm run test:packaging` green. See
[`docs/TEST_REPORT.md`](https://github.com/pjneha66/Box-office-War/blob/main/docs/TEST_REPORT.md).
