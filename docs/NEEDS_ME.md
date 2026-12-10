# NEEDS ME — things only you can do

_None blocking._ The night ran unattended: pushes used the existing `gh` auth,
and the APK was signed by the repository's GitHub Actions secrets (the keystore
never touched the repo).

**Optional, 2 minutes:** no phone or emulator was attached here, so the APK was
verified headlessly (signature, versionCode 69, embedded assets) but not
installed. If you want a real-device smoke test, install
`BoxOfficeWar-48.0.apk` from the v48.0 release once and confirm it opens to the
start screen. If it does not, capture the error text and reopen `docs/STATUS.md`.
