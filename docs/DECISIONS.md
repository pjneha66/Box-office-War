# DECISIONS — overnight rebuild (2026-12-11)

Decisions made autonomously while the user was asleep. Newest last.

## D1 — Rules section was blank: keep the shipped rules as canonical
**Context:** STEP 1 said “follow exactly”, but every rule bullet (core concept,
modes, flow, formulas, cards, win/lose, economy, what is wrong) was left empty.
**Decision:** Treat the rules implemented and shipped in v47.7 as *your* rules.
Document them, then move them into one pure module without changing balance.
**Alternative rejected:** Inventing a new ruleset — it would contradict “never
delete my original work” and silently change a game with an existing audience.
**Revisit:** Paste the real rules and the formulas can be swapped inside
`logic/game-rules.js` without touching UI or saves.

## D2 — Keep the vanilla web + Capacitor stack
The repo already is HTML/CSS/JS wrapped by Capacitor 8, with a working signed
release pipeline. It satisfies “no login” (GitHub Actions uses repo secrets) and
needs no Unity/Godot/Flutter migration. Rebuilding the stack would risk a working
APK for zero gameplay gain.

## D3 — Incremental extraction, not a rewrite
The app is ~1,379 tracked files and ~78 subtabs. A from-scratch rewrite in one
night would lose features. Instead:
- Core box-office/economy math now lives in `logic/game-rules.js` (pure, no DOM,
  no storage) and `engine.js` delegates to it.
- The original inline formulas remain as a fallback for tooling that loads
  `engine.js` alone, so legacy harnesses keep passing.
- UI/storage stay untouched except for fixes.

## D4 — Version 48.0, tag `v48.0` (not `v1.0.0`)
The brief’s `v1.0.0` is a template default for a fresh rebuild. This is a shipped
v47.7 app: Android needs a monotonically increasing `versionCode`, and users
install updates over 47.x. Setting the name back to 1.0.0 would look like a
downgrade and break the repo’s tag/version gate. Therefore:
`versionName 48.0`, `versionCode 69`, tag `v48.0`, all three version files in sync.
This is the “1.0 rebuild edition” release in spirit.

## D5 — Branches and release flow
Work on `rebuild/overnight`, commit often, merge into `main` only after the fast
suite (`npm test`), guards, packaging and browser smoke tests pass. Never
force-push. Tag and let `.github/workflows/release-apk.yml` build and sign the
APK; the keystore stays in GitHub secrets and is never committed.

## D6 — “Multi-agent plan” executed as staged workstreams
Literal parallel agents each editing a 1,379-file app would collide in the same
monolith. Roles were run as ordered workstreams (architect → logic → UI audit →
QA → release) with one read-only audit agent running alongside implementation.
This keeps merges testable and avoids half-merged branches overnight.

## D7 — Pure module is strict about bad input
`GameRules` treats non-finite quality/scores/weights as neutral defaults instead
of propagating `NaN` (the old inline clamp could return `NaN` for corrupt legacy
saves). Normal films produce identical numbers; corrupt saves now degrade safely.
Covered by unit tests.

## D8 — Keep the portrait Parallax UI
No visual direction change. The mobile work is defect-fixing and safe-area/spacing
verification at 360, 390 and 412 px, not a redesign that could regress the
v47.3–v47.7 pass.

## D9 — Offline cache bump
Adding `logic/game-rules.js` required a new precache entry. Cache name bumped
`bow-v136-cache` → `bow-v137-cache` so installed PWAs pick up the new shell.
For the v48.0 release the cache is bumped again to `bow-v138-cache` because the
versioned asset URLs and `index.html` changed.

## D10 — Fix desk dead ends in code, not in the guard
The desk-action guard found `mentor-pool` rendering only stat rows when no
mentee/mentor pairing was available. Rather than widening the guard, the desk
now renders a real "Advance a week" action in that state, so the player always
has a next step. The guard contract stays strict (every desk must be
interactive, declared read-only, or explain a gated state).

## D11 — Stale UI assertion corrected against the shipped UI
`test/ui-test.mjs` still expected the pre-v47.3 Industry heading copy
("Every desk. One industry."), which no longer exists in the app. The assertion
now checks the current subtitle ("One control room for production…"), keeping
the same 24-system and ESG-install checks. Confirmed the phrase was removed in
`d909818` (v47.3 Parallax release), not by this work.
