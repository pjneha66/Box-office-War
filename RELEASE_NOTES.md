# Box Office War v48.1

Fully offline Android release. Installs over v48.0 without losing saves
(versionCode 70, versionName 48.1).

## Highlights

- **One-rail desk switchers.** Every desk switcher — Studio, Create, Market
  and the game desks — is a single horizontally scrolling 44px pill rail, with
  secondary tools on a second rail. Studio and Market each shed two to three
  rows of buttons before the week's content.
- **Shorter desk intros.** Every intro paragraph that ran long was rewritten
  at the source, so the first card sits above the fold on a 360px screen.
- **Compact More sheet.** Destination tiles drop from 64px to ~47px; all eight
  desks plus both accordions fit one phone screen.
- **44px touch floor.** Remaining 36px content controls (Profile, Buy, Invest,
  filter chips, event tiers) meet the system touch minimum.
- **Cleaner chrome.** Toasts dock above the week bar, Up Next collapses to one
  rail, and Home/Create keep nav and genre rows to single scrollers.

## Install

1. Download `BoxOfficeWar-48.1.apk` below on the phone.
2. Allow installs from the browser/file manager when prompted.
3. Open the app. Portrait, offline, saves stored locally.

The APK is signed with the same certificate as v48.0, so Android installs it
as an update and keeps your studio.

## Test status

`npm test` green (rules, smoke, UI flows, balance, scenarios, sandbox, guards,
bundle integrity), `npm run test:packaging` green, and the Chromium mobile
audit passes 14/14 at 360×800, 390×844 and 412×915. All 69 sub-tab screens
were swept with zero overflow, zero sub-40px targets and zero page errors.
On-device: installed over v48.0 on the Android 15 emulator and resumed an
existing career. See
[`docs/TEST_REPORT.md`](https://github.com/pjneha66/Box-office-War/blob/main/docs/TEST_REPORT.md).
