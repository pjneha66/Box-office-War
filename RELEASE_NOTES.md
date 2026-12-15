# Box Office War v48.4.0

Fully offline Android release. Installs over v48.3.1 without losing saves
(versionCode 74, versionName 48.4.0).

## Highlights

- **Front Page redesign.** Every screen re-skinned in one final layer
  (`system/frontpage.css`): warm ink surfaces, bone text, ember-red ink,
  serif headlines and mono data, a ruled dateline ticker in the masthead, a
  one-line numbered index rail for every desk, drawn SVG marks in the bottom
  nav, a bone-paper Next Week ticket and a front-page dashboard (4-up index,
  lead story, up next, telemetry, pipeline, shortcuts) that becomes two
  columns on desktop. Scrim, radii and 44 px touch targets are unchanged.
- **Play-test fixes.**
  - Life events roll 4% per talent per week and no longer move studio
    standing (a week with no roll used to fire for every talent and collapse
    rep before the first film shipped).
  - PR crises only fire when a picture is unreleased, post an inbox
    notification that names the desk, burn out after four unanswered weeks,
    clamp standing to 5..99 and never show "undefined".
  - Locking a release date now persists (`saveGame`) and books its P&A
    down payment through the ledger.
  - Production cards show the real location name and "SynthScribe" for AI
    scripts; Treasury's vs-last-week has a prior week to read; tofu briefcase
    glyphs are fixed.
- **Specialist desks.** Awards campaigns launch again (string/number film id
  match, readable quality, one active campaign per picture); corporate bond
  issue and buyback book through the ledger (`financing`).
- **Balance verified.** 52-week headless runs: empty slate holds standing
  28 ±1 with zero crises; an unreleased picture brings ~3 crises a year, each
  burning out after four weeks of damage, standing floored at 5.

## Install

1. Download `BoxOfficeWar-48.4.0.apk` below on the phone.
2. Allow installs from the browser/file manager when prompted.
3. Open the app. Portrait, offline, saves stored locally.

The APK is signed with the same certificate as v48.3.1, so Android installs it
as an update and keeps your studio.

## Test status

`npm test` green (rules, smoke, UI flows, balance, scenarios, sandbox, guards,
bundle integrity: 68 modules, 20 stylesheets, 241 precached assets),
`npm run test:management` and `npm run test:regression` green. The redesigned
screens were checked in the browser at 320, 360 and 393 px with no horizontal
overflow and zero console errors.
