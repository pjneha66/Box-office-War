# STATUS — read me first

**STATUS: VERIFIED ON DEVICE** — v48.2 APK installs over v48.1, launches,
resumes the existing save and handles hardware back layer by layer on an
Android 15 arm64 emulator.

| Area | State |
|---|---|
| Pure rules module + tests | done (84 checks) |
| Full test suite | done, exit 0 (see TEST_REPORT.md) |
| Playwright mobile e2e | 14/14 passing on system Chrome (`npm run test:e2e`) |
| Packaging/offline parity | done, exit 0 |
| Mobile 360/390/412 check | done, 0 overflow / 0 small targets / 0 errors |
| APK v48.2 | released, signed, verified |
| On-device emulator check | done — v48.2 installed over v48.1, resumed career, back chain verified |

Release: https://github.com/pjneha66/Box-office-War/releases/tag/v48.2

v48.2 (commit `74448f2`, tag `v48.2`): the Android back fix and the revived
e2e suite. Back now closes the open sheet first, returns the desk to its root
section second, and exits only at a root; locked decision dialogs consume the
press without dismissing. Signed by the same certificate as v48.1 (SHA-256
`e09e7ce9…ecac2d`), versionCode 71. Installed over v48.1 on the `praha_test`
Android 15 emulator without uninstalling; the saved Parallax Pictures career
resumed intact. On-device chain checked: More sheet → back (sheet closes, app
alive) → Mega-chains → back (chart root) → back (launcher) → relaunch (career
restored). Asset: `BoxOfficeWar-48.2.apk`. Screenshots:
`assets/screenshots/v48.2/device-*.png`.

v48.1 (commit `61b5885`, tag `v48.1`): first APK since v48.0 — carries UI
passes 1–4 (Home/Create declutter, docked toasts, single-rail desk switchers,
trimmed intros, compact More sheet, 44px content touch floor). Signed by the
same certificate as v48.0 (SHA-256 `e09e7ce9…ecac2d`), installed over v48.0 on
the `praha_test` Android 15 emulator without uninstalling, and the existing
career resumed intact — the new rail and More sheet render on device as
verified in the browser. Asset: `BoxOfficeWar-48.1.apk`, versionCode 70.
Screenshots: `assets/screenshots/v48.1/device-*.png`.

Post-release (web only, commit `1a69e26`): Home/Create declutter — toasts
capped at 2 main events + inbox summary (max 3 on screen), single-row nav and
genre scrollers. Full suite, packaging and mobile audit re-run green; live on
web via the network-first `?v=` strategy. The v48.0 APK does not include this
pass; a new build would be needed to ship it to Android.

UI pass 2 (also web only): toasts docked above the week bar as full-width
snackbars (never covering nav or the brief), three-row Up Next checklist
collapsed to one tappable rail, dashboard switcher frame removed, genre row
trails off with a fade. Suite, packaging and mobile audit green.

UI pass 3 (also web only): every desk switcher — Studio, Create, Market and the
game desks — is now the same one-row scrolling pill rail, and the secondary
tool row (Collection, Screenings, … on Market; the three Create tools) rides a
second scrollable rail. Studio and Market each shed two to three rows of
buttons (~100–190px) before the week's content. Suite (exit 0), packaging
(exit 0) and mobile audit (14/14 PASS) re-run green.

UI pass 4 (also web only): every desk intro paragraph longer than ~110
characters was rewritten at the source (Box Office's ten sections, Finance,
Library, Empire, Live, Games, Production, Develop) so the heading block no
longer pushes the first card below the fold. The More sheet is compacted —
destination tiles 64px → ~47px, tighter gaps and type — so all eight desks and
both accordions fit one 360×800 screen. A portrait-only touch floor raises the
remaining 36px content controls (Profile, Buy, Invest, filter chips, event
tiers, industry links) to the system's 44px minimum. Verification: all 69
sub-tab screens swept clean (0 horizontal overflow, 0 sub-40px targets, 0 page
errors), suite exit 0, packaging exit 0, mobile audit 14/14 PASS.

E2E suite revived (web only): `@playwright/test` is installed and
`npm run test:e2e` runs the 14 mobile flows against the system Chrome (or
`CHROME_PATH`). Two assertions predated the UI passes — the Box Office rail now
has 10 sections, and desk rails scroll horizontally by design — and the run
also caught three Box Office sections missing their emoji chip (Events, Formats,
Physical media), now added. Suite, packaging and mobile audit re-run green.

Android back (fixed, web + native, ships in the next APK): the hardware back
button now peels one layer per press — an open sheet or dialog closes first
(locked decision dialogs consume the press without dismissing), then the current
desk returns to its root section, and only at a desk root does the Activity
finish. `window.bowBack()` in `ui.js` holds the layer logic; `MainActivity`'s
`OnBackPressedCallback` calls it through `evaluateJavascript` and only lets the
default handler run when it returns false. Verified by a jsdom step
(`android back: sheet first, then desk root, then exit`) and a full on-device
chain on the `praha_test` Android 15 emulator (More sheet → Inbox sheet →
Mega-chains → Theatrical chart root → launcher). No crashes, saves safe.

Blockers: none.
