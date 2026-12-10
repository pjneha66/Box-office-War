# Box Office War v48.2

Fully offline Android release. Installs over v48.1 without losing saves
(versionCode 71, versionName 48.2).

## Highlights

- **Android back behaves like an app.** Back now peels one layer per press: an
  open sheet or dialog closes first, then the current desk returns to its root
  section, and only at a desk root does the app exit. Locked decision dialogs
  (sales, auctions, game over) consume the press without dismissing.
- **Real end-to-end suite.** The 14 Playwright phone flows now run against the
  system Chrome with `npm run test:e2e` — launch, resume, Market, every More
  desk, Studio Lot rooms and dialog rails.
- **Every Box Office section has its icon.** Events, Format rights and Physical
  media were missing their emoji chip on the section rail; all 10 sections now
  match.

## Install

1. Download `BoxOfficeWar-48.2.apk` below on the phone.
2. Allow installs from the browser/file manager when prompted.
3. Open the app. Portrait, offline, saves stored locally.

The APK is signed with the same certificate as v48.1, so Android installs it
as an update and keeps your studio.

## Test status

`npm test` green (rules, smoke, UI flows, balance, scenarios, sandbox, guards,
bundle integrity), `npm run test:e2e` green (14/14 Playwright flows at 320–390
px), `npm run test:packaging` green, and the Chromium mobile audit passes 14/14
at 360×800, 390×844 and 412×915. On-device: installed over v48.1 on the
Android 15 emulator, the saved career resumed, and back closed the More sheet,
returned Mega-chains to the chart root, then exited from the root. See
[`docs/TEST_REPORT.md`](https://github.com/pjneha66/Box-office-War/blob/main/docs/TEST_REPORT.md).
