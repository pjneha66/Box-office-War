# GAME LOGIC — the current, single Box Office War

Written after the legacy `game/` tree was deleted. This is the study of the one
app that ships: the root `index.html`, packaged to Android by
`apk/build-www.js`.

## Shape of the code

- **No framework, no build step.** ~68 plain ES5-style `<script>` files share
  one global scope, loaded in a fixed order by `index.html`.
- **1235 top-level functions, zero duplicate names** — enforced by
  `test/duplicate-globals.mjs` (a redeclared name would silently shadow the
  earlier implementation).
- **104 `typeof-guarded hooks`** in `engine.js`, every one proven defined by
  some module — enforced by `test/no-phantom-hooks.mjs` (a phantom hook is a
  silently dead feature; this is how the Collection levers once shipped dead).
- The 2D Studio Lot (`studio-lot-2d.js`, `studio-lot-engine.js`, `lot-life.js`)
  is a canvas layer that renders behind every desk.

## One week = one tick

`advanceWeek()` in `engine.js`:

1. Initializes `G.weekTx` **before any income is booked** (the ledger used to
   misorder when festival income landed before `weekTx` existed).
2. Finance: overheads, loan interest, upkeep.
3. Development: scripts advance through their pipeline stages.
4. Releases: dated films open; the theatrical tick runs.
5. Rival AI: rival studios release, react to your dominance, poach talent.
6. Events: festivals, holidays, crises, award seasons.
7. The ledger: every module books into `weekTx`; the weekly net excludes
   `financing` (balance-sheet movement, not operating income).

Weeks fast-forward with +4W and Auto-play; a save is written each week
(localStorage, with slot exports in Settings).

## The box-office math lives in one pure module

`logic/game-rules.js` — no DOM, no storage, one export (`GameRules`), fully
unit-tested by `test/game-rules.mjs` (84 checks). `engine.js` delegates to it;
inline fallbacks remain for tooling that loads the engine alone.

- **Opening** = scale base × genre mass × genre opening boost × inflation ×
  star factor × marketing effect × season × franchise/fatigue/trend ×
  reputation × competition × format bonuses, with noise, clamped to
  $1.2M–$320M.
- **Star factor**: 7.5% per point of drawing power, capped at six points;
  scandals (−6% each, floor ×0.82) and toxicity (×0.93) erode it.
- **Marketing**: log-diminishing returns above $45M
  (`45 + log10(1 + spend−45) × 16`), then `(saturated/recommended)^0.45`
  clamped ×0.5–×1.55, plus upgrade/distribution/CMO bonuses.
- **Legs** (total/opening multiplier) = 1.6 + (quality−30)×0.028 + genre,
  holiday (+0.12), audience (≥85: +0.08; ≤40: −0.10), piracy, premium
  (+0.05), animation, campaign, embargo, collection and war-room modifiers,
  clamped 1.45–4.4.
- **Weekly gross** decays geometrically: `opening × decay^weeksOut` where
  `decay = 1 − 1/legs`.
- **Money**: the studio keeps 53% of domestic gross (× exhibition split);
  breakeven = (budget + marketing) / 48% of worldwide gross.
- **Competition**: weekend share against rival openers, `share^0.55 × crowd`
  (crowd 1.08 with one rival, 1.0 with two, 0.9 with three+), clamped 0.15–1.08.

## How the ~106 desks are organized

Tabs (desktop) / five bottom groups (phone: Home, Studio, Create, Market,
More). `ui.js` renders every desk; each feature module owns its systems and
publishes weekly hooks plus income/forecast hooks the engine aggregates (the
engine owns the 12-week cashflow projection itself, after the v46.1 fix where
14 modules had dead forecast hooks and the streamer income never reached it).
Achievements are an open registry: modules publish their own trophies.

## Feature map (root modules)

| Area | Modules |
|---|---|
| Core sim | `engine.js`, `data.js`, `logic/game-rules.js`, `ui.js`, `i18n.js` |
| Theatrical | `theater-chains.js`, `box-office-collection-engine.js`, `clash-analytics.js`, `bo-charts.js`, `event-cinema.js`, `format-rights.js`, `physical-media.js`, `exhibition-plf-concessions.js`, `test-screenings.js` |
| People | `cast-catalog.js`, `talent-agency.js`, `talent-contracts.js`, `studio-actors.js`, `studio-departments.js`, `studio-agent-life.js`, `dynamic-soundtrack.js` |
| Production | `industry-expansion-suite.js`, `studio-nextwave-suite.js`, `studio-operations-suite.js`, `production-creativity-suite.js`, `production-insurance.js`, `film-locations-tax.js`, `location-scouting.js`, `film-restoration.js`, `stage-division.js` |
| Strategy | `war-room.js`, `cinematic-universe.js`, `dynasty-legacy.js`, `bond-market.js`, `share-market.js`, `merch-licensing.js`, `territory-licensing.js`, `studio-espionage.js`, `board-targets.js` |
| PR & audiences | `festival-pr.js`, `awards-campaign.js`, `hollywood-crises-pr.js`, `social-viral-network.js`, `fan-conventions.js`, `demographics-audiences.js`, `marketing-blitz-engine.js` |
| Other businesses | `finance-desk.js`, `finance-tools.js`, `gamestudio-desk.js`, `gamestudio-gdd-engine.js`, `gamedev-console-hardware.js`, `sports-stadium-deals.js`, `live-ops-coproduction.js`, `syndication-tv.js`, `v31-features.js` |
| Sandbox/meta | `custom-sandbox.js`, `settings-studio.js`, `challenge-leaderboard.js`, `kairo-theme-suite.js` |
| Lot layer | `studio-lot-engine.js`, `studio-lot-2d.js`, `lot-life.js`, `lot-feel.js`, `bow-motion.js` |

## Testing map (what guards what)

| Suite | Guards |
|---|---|
| `npm test` | rules formulas + wiring, full jsdom boot & play-through, engine smoke, balance, scenarios, sandbox, stage division |
| `test:guards` | duplicate globals, phantom hooks, bundle/SW precache integrity |
| `test:regression` | collection multiplier, save quota, XSS/escapes, save guards, deepfake timer, lot-life gate |
| `test:management` | one harness per major desk (finance, library, empire, live, OTT, games, box office…) |
| `test:lot` / `test:lot:*` | the Studio Lot engine and its browser flows |
| `test:e2e` | 13 Playwright phone flows (320–390 px) against the root app |
| `test:packaging` | `apk/www` parity with the web app, art and offline manifest |

The legacy `game/` tree (the old v47.7 landscape rewrite) and the 50+
harnesses that tested it were deleted: they asserted hooks of code that never
shipped. Feature parity with the root app was already complete (v46.0+).
