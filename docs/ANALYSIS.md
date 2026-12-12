# ANALYSIS — Box Office War (overnight rebuild)

## What this repo is
Box Office War is a browser-based Hollywood-studio tycoon game. The player runs a
studio across in-game years: signs talent, develops and greenlights scripts, sets
budgets/marketing/release dates, releases films, reads weekly box-office results,
and expands into TV, streaming, games, sports, theme parks and M&A. Money is in
$millions. One week = one tick; 52 weeks = one year.

The shipped product is a portrait-first web app wrapped in a Capacitor 8 Android
shell (`com.pjneha66.boxofficewar`, portrait locked). It is fully offline: a service
worker precaches the app shell, and saves live in `localStorage`/IndexedDB with
slot exports.

## Stack (verified, not assumed)
- **No framework, no build step**: plain HTML + CSS + ES5-style JS loaded by
  `index.html` (~45 `<script>` tags sharing one global scope).
- **Android**: Capacitor 8 → Gradle, signed release via GitHub Actions with the
  keystore stored in repo secrets. Version is triple-checked across
  `apk/android/app/build.gradle`, `version.json`, and the `app-version` meta tag.
- **Tests**: Node scripts (`test/*.mjs`, `test/*.cjs`) plus Puppeteer/Playwright
  browser harnesses. `npm test` is the fast gate; `test:lot`, `test:management`,
  `test:regression` and `test:e2e` cover deeper systems.
- **Deleted tree**: `game/` — the old landscape rewrite — has been removed
  along with the legacy harnesses that loaded it. There is one app: the root
  app, which the APK packages via `apk/build-www.js`.

## Main files
| File | Role |
|---|---|
| `index.html` | App shell, start screen, script loading, version meta |
| `engine.js` (~10k lines) | Simulation: state, saves, box office, weekly tick, economy |
| `data.js` | Static tables (genres, scales, ratings, rivals, scenarios…) |
| `ui.js` (~13k lines) | Rendering, tabs/subtabs, dialogs, management desks |
| `system/vertical.css` | Portrait Parallax skin (loaded last) |
| `welcome.css` | Start screen (origin / scenario / difficulty / save slots) |
| `studio-lot-2d.js` | Studio Lot canvas game, rooms, people |
| `studio-actors.js` | Cast/people portraits and roster art |
| `sw.js` | Offline precache (cache `bow-v137-cache`) |
| `apk/build-www.js` | Copies root app into `apk/www` for Capacitor |
| `logic/game-rules.js` | **New**: pure rules module (no DOM/storage) |
| `.github/workflows/release-apk.yml` | Signed APK release pipeline |

## How a week works
`advanceWeek()` → increments week, initializes `G.weekTx` **before any income is
booked**, then runs finance/overheads, project development, release dates, the
theatrical tick, rival AI, events, and the ledger. The ledger sums categories and
excludes `financing` (balance-sheet movement, not operating income).

## Core box-office model (now in `logic/game-rules.js`)
- Opening = scale base × genre mass/boost × inflation × star factor × marketing
  factor × season × franchise/fatigue/trend × reputation × competition × format
  bonuses, with noise, clamped to $1.2M–$320M.
- Weekly gross decays geometrically: `opening × decay^weeksOut`, `decay = 1 − 1/legs`.
- Legs = quality + genre/holiday/audience/piracy/format/campaign/embargo/ability
  modifiers, clamped 1.45–4.4.
- Studio keeps 53% of domestic gross (× exhibition split); breakeven uses ~48% of
  worldwide gross. Marketing has log-diminishing returns above $45M.
- Runtime/state effects stay in `engine.js`; the pure module owns the math.

## Bugs, crashes, dead features and bad UX found
1. **Broken CSS selector from a half-finished token migration** — one
   `#modalRoot` rule had lost its `#`, so the People modal reskin silently never
   applied. Fixed in `lot-gameplay.css`.
2. **Game math scattered through a 10k-line engine** — no single testable rules
   module; formulas could drift between screens. Fixed by extracting
   `logic/game-rules.js` and delegating from the engine.
3. **Scroll hang on Android (v47.3)** — start screen was `overflow: clip` and body
   had fixed-attachment backgrounds; hidden Studio Lot kept rendering every frame.
   Fixed in v47.4 (real 100dvh scroll container, no fixed backgrounds, throttled
   hidden-lot rendering). Verified by touch-swipe on an emulator.
4. **Offline packaging gaps** — service worker did not precache several assets
   (landscape-phone.css, system CSS/JS, soundstage art); installs could open with
   missing styles. Fixed and covered by `test:packaging`.
5. **Weekly ledger misorders** — festival/holiday income could land before
   `weekTx` existed, producing wrong weekly nets. Fixed by initializing `weekTx`
   at the top of the tick.
6. **Blank People portraits** — CSS hid the background atlas; switched to `<img>`
   with `object-position` and preloaded atlases.
7. **Save toast swallowing taps** — `#saveIndicator` covered tables; now
   `pointer-events:none`.
8. **Clipped subtabs at 320–390px** — horizontal rails cut off Empire/Library/
   Game Studio/Treasury. Replaced with wrapping grids.
9. **Cramped dialog stat cards** (Comic-Con, Capital House) — long values
   overflowed. Fixed with a 2-column `.stat-hero` grid and `overflow-wrap`.
10. **Version drift risk** — three version files plus tag; the release workflow now
    hard-fails unless all three match the tag.

## Known remaining weaknesses
- `engine.js` and `ui.js` are still monoliths; further extraction is incremental.
- Some legacy test harnesses exercise `game/engine.js`, not the shipped root
  engine; `test/smoke.js` and the browser suites cover the shipped app.
- No pixel-diff visual regression yet; mobile layout is verified by scripted
  overflow/overlap assertions and screenshots.
- Emoji/CSS coverage varies by desk; new desks should reuse `sectionEmoji()`.
