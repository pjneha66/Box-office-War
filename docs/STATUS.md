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

Known follow-up: Android back exits the app instead of closing the open sheet
first (see `docs/MORNING_REPORT.md`). No crashes, saves safe.

Blockers: none.
