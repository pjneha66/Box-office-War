# STATUS — read me first

**STATUS: VERIFIED ON DEVICE** — v48.0 APK installs, launches and resumes saves
on an Android 15 arm64 emulator.

| Area | State |
|---|---|
| Pure rules module + tests | done (84 checks) |
| Full test suite | done, exit 0 (see TEST_REPORT.md) |
| Packaging/offline parity | done, exit 0 |
| Mobile 360/390/412 check | done, 0 overflow / 0 small targets / 0 errors |
| APK v48.0 | released, signed, verified |
| On-device emulator check | done — install, launch, new career, week advance, save restore |

Release: https://github.com/pjneha66/Box-office-War/releases/tag/v48.0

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

Known follow-up: Android back exits the app instead of closing the open sheet
first (see `docs/MORNING_REPORT.md`). No crashes, saves safe.

Blockers: none.
