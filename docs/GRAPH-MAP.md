# GRAPH MAP — the whole game, mapped by graphify

The repository is mapped into a queryable graph at `graphify-out/` (graph.json,
GRAPH_REPORT.md, graph.html). Read this page before searching the tree by hand:
it is the map; the graph is the index.

- **Built from:** `10f804e` (v48.3.1), `graphify extract . --code-only --no-gitignore`
- **Size:** 3,770 nodes · 9,156 edges · 176 communities · 0 import cycles
- **Composition:** 3,729 nodes carry a `source_file` — 2,440 in the root modules,
  771 in `test/`, 131 in `scripts/`, 83 in `pkg/` (wasm bindings), 75 in `.github/`,
  50 in `apk/`, 26 in `tools/`, 21 in `system/`, 17 in `logic/`
- **Skip list:** `.graphifyignore` (node_modules, `apk/www|android|dist`, `crates/target`,
  `test-results/`, generated art, lockfiles)

## Keeping it fresh

```bash
graphify update .          # re-extract code after edits (no LLM, ~seconds)
graphify update . --force  # after deleting files / big refactors
graphify extract . --code-only --no-gitignore   # full rebuild from scratch
```

`graphify-out/` is generated and .gitignore'd: rebuild it, never edit it by hand.
Community names are symbol-derived while no LLM key is set; `graphify label .`
re-names the 176 communities with an API key (or the `claude` CLI).

## Asking the map questions

```bash
graphify query "how does a release earn money each week"
graphify explain "advanceWeek"          # a node and its neighbours
graphify callers "earn"                 # call sites + rg cross-check
graphify callees "advanceWeek"
graphify def "tickFinance"              # file:line, lists all if ambiguous
graphify chain "releaseFilm" "earn"      # shortest call path
graphify affected "weekTx"              # reverse impact of a symbol
graphify god-nodes --top 25              # the core abstractions
graphify outline engine.js               # symbols of one file with line numbers
```

Then read only the `file:line` locations the graph returns.

## 1. Shape of the code

One app, no framework, no build step. 68 plain `<script>` files share a single
global scope and are loaded in a fixed order by `index.html`:

- **engine.js (10,029 lines, 631 top-level functions)** — the simulation: state,
  the weekly tick, money, saves.
- **ui.js (13,058 lines, 566 functions)** — every desk: rendering, bindings,
  modals, desks and sub-tabs.
- **logic/game-rules.js (219 lines, 16 functions)** — the pure box-office math,
  no DOM and no storage, so it is unit-testable directly.
- **58 feature modules** — each owns one system (theatre chains, the share
  market, the Studio Lot, games, merch…) and publishes a named object.
- **1,238 top-level functions, all unique** — the count
  `test/duplicate-globals.mjs` reports; a redeclared name would silently shadow
  the earlier implementation.
- **104 `typeof x === "function"` hooks in engine.js**, every one proven defined
  by some module by `test/no-phantom-hooks.mjs` (a phantom hook is a silently
  dead feature — that is how the Collection levers once shipped broken).

The graph confirms this architecture: **no circular imports**, and only two
call sites are visible to the AST at all — `studio-lot-engine.js →
studio-agent-life.js` (8 calls into the agent class) and `ui.js → engine.js`
(4 indirect calls from `empireModal()`). Everything else talks through the
shared global scope, which is exactly why the guards in §7 exist.

## 2. Boot path

`index.html` is the entry point: markup, the stylesheets, one inline script in
`<head>` that sets the portrait layout flag before first paint, then the 68
modules in dependency order (lines 201–268), then three inline scripts — the
update bar, the service-worker registration and the APK update check.

Load order (the enforced boot sequence — insert a new module inside its layer,
never before the layer it depends on):

| # | layer | modules |
| ---: | --- | --- |
| 1 | rules | `logic/game-rules.js` |
| 2 | data + engine | `data.js`, `engine.js` |
| 3 | suites | `industry-expansion-suite.js`, `studio-nextwave-suite.js`, `i18n.js` |
| 4 | desks (early) | `finance-desk.js`, `cast-catalog.js`, `ui.js`, `settings-studio.js`, `finance-tools.js`, `v31-features.js`, `challenge-leaderboard.js` |
| 5 | systems 1 | `theater-chains.js` … `territory-licensing.js` |
| 6 | sandbox + tax + ops | `custom-sandbox.js`, `film-locations-tax.js`, `studio-operations-suite.js`, `gamedev-console-hardware.js`, `live-ops-coproduction.js`, `hollywood-crises-pr.js`, `demographics-audiences.js`, `production-creativity-suite.js`, `exhibition-plf-concessions.js`, `marketing-blitz-engine.js` |
| 7 | Studio Lot | `studio-agent-life.js`, `studio-lot-engine.js`, `studio-actors.js`, `studio-departments.js`, `studio-lot-2d.js`, `lot-life.js`, `lot-feel.js`, `bow-motion.js` |
| 8 | games + cast | `box-office-sim-2-cast.js`, `gamestudio-gdd-engine.js`, `gamestudio-desk.js`, `system/game-ui.js` |
| 9 | surfaces 2 | `social-viral-network.js`, `sports-stadium-deals.js`, `stage-division.js`, `kairo-theme-suite.js` |
| 10 | collection + war | `box-office-collection-engine.js`, `war-room.js`, `event-cinema.js`, `format-rights.js`, `physical-media.js` |

`audioCtx()`/`beep()` come from `ui.js`, so anything that plays a sting must
load after it; the Studio Lot canvas renders *behind* every desk, so the lot
modules load before the collection and war-room layers that repaint over it.

## 3. One week = one tick

`advanceWeek()` — `engine.js:6229`. Order matters; every arrow is a real call in
source order.

1. **Reset the ledger first** — `G.week++`, clear `G.flash`/`G.sfx`,
   `G.weekTx = {}`. Nothing may book income before this line, or the week's
   ledger misorders (the festival-income bug).
2. **`tickFinance()`** (`engine.js:4980`) — overheads, loan interest, upkeep.
3. **Suites** — `IndustryExpansion.tick`, `NextWaveSuite.tick`.
4. **People & pipeline** — trends, careers, contracts, research, fatigue,
   public image, projects, campaign drops, promos, advances, board approval,
   exec careers, espionage, legal disputes, the music label.
5. **Games** — `tickGameStudio`, `tickGameSales`, `GameStudioGdd.tickGddEngine`,
   `GameStudioDesk.tick`, `SportsStadiumDeals.tickStadiumEngine`.
6. **Drama** — fan mail, Hollywood crises, economy cycle, geo events, podcasts,
   animated pipeline, guild strikes, casting scandal, war meter, chaos events,
   rival AI, prototype RPG systems.
7. **Box office** — `tickTheatrical()` runs the dated films' theatrical arcs;
   `BoxOfficeCollection.tick` (`box-office-collection-engine.js`) pays the
   collection levers and merch windows.
8. **Screens** — series, rivals, rival strategies, buzz, empire, streamer,
   sports auctions, live broadcasting, live events, pay-1 windows, OTT offers.
9. **Systems with their own weekly hook** (see §6) — facilities, syndication,
   bonds, board targets, fan conventions, merch, stage division, film-location
   tax, studio operations, game hardware, war room, share market, live-ops.
10. **Churn** — expire offers, `refreshIdeas()`, `refreshIpMarket()`.
11. **Roster** — seed custom people, split humans/animals in `G.talent`,
    poaching, contract renegotiation, festivals, events, achievements, endgame,
    licensed-out titles, piracy, union, precursors, M&A (slate rentals, vault).
12. **Snapshot the week** — push `snap` onto `G.txHistory`, accumulate
    `G.quarterNet`, roll the quarter, age talent at week 1 of the year,
    push `G.repHistory`/`G.boardHistory`.
13. **Post-tick** — scenario progress wins, then
    `StudioLotBridge.syncWithGameState` mirrors the week into the 2D lot.

Weeks fast-forward with `+4W` and auto-play; a save is written every week.

## 4. The state model — one mutable `G`

`newGame()` (`engine.js:20`) builds the entire save from `DATA` (archetypes,
scenarios, difficulties). One object, no classes, no normalisation. Key groups:

| group | keys |
| --- | --- |
| identity & run | `v`, `seed`, `slot`, `week`, `scenario`, `difficulty`, `sandbox`, `prototype`, `tut`, `over`, `pendingReport` |
| studio | `studio{ name, cash, debt, rep, overhead, archId, flopPenalty, devBonus }` |
| content | `projects`, `films`, `series`, `ideas`, `franchises`, `offers`, `pendingAuction`, `pendingSale`, `watchlist` |
| ledger | `weekTx`, `txHistory`, `quarterNet`, `investorDebt`, `investorPaid`, `ipo`, `mezz` |
| market | `infl`, `piracy`, `trends`, `trendHist`, `trendShiftAt`, `ipMarket`, `extraPlatforms` |
| rivals & industry | `rivals`, `chains`, `theaterCap`, `exhibitor`, `exhibRel`, `streamWar`, `streamer`, `sportsPower`, `mySports` |
| people | `talent`, `execs`, `lastClass`, `unionMeter`, `unionStats`, `wageInfl`, `retired` |
| finance & deals | `agencyDeals`, `agencyExcl`, `outputDeal`, `wrapDeal`, `maOffers`, `maDeals`, `maLibraries`, `board` |
| narrative | `news`, `flash`, `stats`, `achv`, `ach`, `festWins`, `sfx`, `scenarioProgress`, `label`, `intel` |

Every feature module hangs its own slice off `G` (the Studio Lot, games, war
room, share market, format rights, physical media…) — a subsystem's state is
still one field on `G`, which is why saves migrate by version, not by module.

## 5. Money: every dollar goes through the ledger

- `earn(cat, amt)` — `engine.js:115`, `spend(cat, amt)` — `engine.js:121`.
  Both mutate `G.studio.cash` **and** `G.weekTx[cat]`. There is no other way to
  move cash; a module that touches `G.studio.cash` directly breaks the books.
- `G.weekTx` is reset at the top of the tick and snapshotted into
  `G.txHistory` at the end — one row per week, per category.
- **The weekly net excludes `financing`**: it is a balance-sheet movement
  (loans, equity), not operating income.
- The **12-week cashflow projection** is `cashflowForecast()` —
  `engine.js:6553`. It lives in the engine, not the UI (pre-v46.1 it was in
  `ui.js`, so headless runs had no forecast), and it aggregates every module's
  income hook — fourteen modules had dead forecast hooks and the streamer
  subscription income never appeared.
- `logic/game-rules.js` owns the formulas: opening weekend (clamped
  $1.2M–$320M), star factor, marketing with log-diminishing returns, legs,
  geometric weekly decay, the 53% domestic share, breakeven and the weekend
  competitive share. Engine delegates to `GameRules` and keeps inline fallbacks
  so tooling can load `engine.js` alone.

## 6. Module inventory (68 modules)

`lines` = physical lines; `globals` = functions + function-valued globals
declared at the top level; `published object` = the named API the module hangs
on the global scope (headless suites also export it as `global.X`); `weekly
hook` = the entry point `advanceWeek()` calls.

### Core simulation & rules

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `engine.js` | 10029 | 631 | `BOW_RULES` | owns the tick (`advanceWeek`) |
| `logic/game-rules.js` | 219 | 16 | `GameRules` (pure) | — (called by the tick) |
| `data.js` | 2099 | 9 | `DATA` (archs, scenarios, rivals, genres) | — |
| `i18n.js` | 222 | 17 | `I18N`, `LANG` | — |

### Shell, UI & themes

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `ui.js` | 13058 | 566 | desk registry: `TAB`, `MORE_TABS`, `INBOX`, `SCHEDULE`, `THEME`, `HAPTICS` | `render()` L1312 |
| `system/game-ui.js` | 256 | 12 | game-system UI helpers | — |
| `v31-features.js` | 410 | 12 | nav/tab metadata (`TAB_META`, `NAV_GROUPS`) | — |
| `settings-studio.js` | 818 | 45 | `SettingsStudio`, `PREFS` | — |
| `kairo-theme-suite.js` | 755 | 16 | `KairoTheme` | — |
| `bow-motion.js` | 259 | 13 | motion helpers (reduced-motion aware) | — |

### Studio Lot (canvas, people, life)

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `studio-lot-2d.js` | 995 | 29 | `StudioLot2D`, `ASSET_PATHS`, `TILE_W/H` | `render(time)` L229 |
| `studio-lot-engine.js` | 717 | 0 | `StudioLotBridge`, `AgentLife` | — |
| `studio-agent-life.js` | 130 | 0 | agents on the lot | — |
| `studio-actors.js` | 51 | 7 | lot actor sprites | — |
| `studio-departments.js` | 203 | 14 | department rooms | — |
| `studio-facilities.js` | 338 | 9 | `FacilitiesModule`, `FACILITY_TYPES` | `tickFacilitiesWeekly` |
| `lot-life.js` | 851 | 38 | `ROOM_META`, `PHASES`, `LIGHT_MAP` | — |
| `lot-feel.js` | 361 | 22 | `CFG`, `TIERS` (lot feel/mood) | — |

### Money, ledgers & markets

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `finance-desk.js` | 710 | 22 | `LEDGER_RANGES`, `BUCKETS`, `SECTIONS` | — |
| `finance-tools.js` | 763 | 21 | `DCF`, `COMP_UNIVERSE`, `INTL_CURRENCIES` | — |
| `bond-market.js` | 281 | 7 | `BondMarketModule`, `CREDIT_TIERS` | `tickBondsWeekly` |
| `share-market.js` | 498 | 0 | `ShareMarket` | `tickWeekly` (engine:6316) |
| `box-office-collection-engine.js` | 718 | 43 | `BoxOfficeCollection`, `TACTICS` | `BoxOfficeCollection.tick` |
| `bo-charts.js` | 141 | 7 | charts/records | — |

### Release craft & box office

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `box-office-sim-2-cast.js` | 241 | 1 | `BOS2` (cast showcase) | — |
| `stage-division.js` | 1012 | 60 | `StageDivision`, `VENUES`, `ORIGINAL_TITLES` | `StageDivision.tick` |
| `theater-chains.js` | 251 | 0 | `BOW_THEATERS` | `tickWeekly` (engine:5005) |
| `clash-analytics.js` | 162 | 3 | `ClashAnalyticsModule` | — |

### Rights, windows & library

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `format-rights.js` | 281 | 0 | `FormatRights` | `tickWeekly` (engine:5012) |
| `physical-media.js` | 340 | 1 | `PhysicalMedia` | `tickWeekly` (engine:5013) |
| `syndication-tv.js` | 266 | 6 | `SyndicationModule` | `tickSyndicationWeekly` |
| `territory-licensing.js` | 325 | 4 | `BOW_TERRITORIES` | `tickWeeklyRoyalties` (engine:3125) |
| `cinematic-universe.js` | 277 | 10 | `UniverseModule` | — |

### Talent

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `cast-catalog.js` | 74 | 6 | `CATALOG_SIZE`, `SEED` | — |
| `talent-agency.js` | 445 | 5 | `BOW_AGENCY` | `tickWeekly` + `tickWeeklyCommissions` (engine:5008) |
| `talent-contracts.js` | 233 | 7 | `TalentContractsModule` | — |

### Marketing, PR & audiences

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `marketing-blitz-engine.js` | 290 | 9 | `MarketingBlitzAPI`, `MARKETING_TIERS` | — |
| `festival-pr.js` | 317 | 0 | `BOW_FESTIVAL_PR` | `tickWeeklyCrisis` (engine:5010) |
| `hollywood-crises-pr.js` | 458 | 13 | `HollywoodCrises`, `CRISIS_CATALOG` | `processWeeklyCrises` |
| `social-viral-network.js` | 302 | 6 | `SocialViralNetwork`, `CREATOR_ROSTER` | — |
| `fan-conventions.js` | 302 | 10 | `FanConventions`, `CONVENTION_SCALES` | `advanceFanClubWeek` |
| `awards-campaign.js` | 278 | 9 | `AwardsCampaignAPI`, `AWARD_CATEGORIES` | — |
| `demographics-audiences.js` | 356 | 11 | `DemographicsAPI`, `AUDIENCE_QUADRANTS` | — |

### Streamer, shorts & live

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `bow-shorts.js` | 237 | 0 | `BOW_SHORTS` | `tickWeekly` (engine:5007) |
| `dynamic-soundtrack.js` | 259 | 0 | `BOW_SOUNDTRACK` | `tickWeekly` (engine:5006) |
| `event-cinema.js` | 329 | 0 | `EventCinema` | `tickWeekly` (engine:5011) |

### Games & Game Studio

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `gamestudio-desk.js` | 1310 | 66 | `GameStudioDesk`, `GENRES`, `PLATFORMS` | `tick` / `tickGameStudio` |
| `gamestudio-gdd-engine.js` | 526 | 10 | `GameStudioGdd`, `ENGINE_TECH_MODULES` | `tickGddEngine` |

### Meta-run: legacy, challenges, sandbox

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `dynasty-legacy.js` | 242 | 0 | `BOW_DYNASTY` | — |
| `challenge-leaderboard.js` | 286 | 0 | `BOW_CHALLENGE` | — |
| `custom-sandbox.js` | 403 | 3 | `BOW_SANDBOX` | — |

### Growth suites & deal desks

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `industry-expansion-suite.js` | 420 | 34 | `IndustryExpansion`, `IMPRINTS`, `SYSTEMS` | `IndustryExpansion.tick` |
| `studio-nextwave-suite.js` | 581 | 75 | `NextWaveSuite`, `ARCS`, `FOCUSES`, `INCIDENTS` | `tick` + `tickRivalStrategies` |
| `studio-operations-suite.js` | 499 | 17 | `StudioOperationsSuite` (`StudioOperationsAPI`) | `tickWeekly` (engine:6313) |
| `production-creativity-suite.js` | 371 | 12 | `ProductionCreativityAPI` | — |
| `exhibition-plf-concessions.js` | 393 | 12 | `ExhibitionPLFAPI`, `PLF_FORMATS` | — |
| `live-ops-coproduction.js` | 479 | 17 | `LiveOpsCoPro` (`LiveOpsCoProAPI`) | `tickWeekly` (engine:6317) |
| `gamedev-console-hardware.js` | 400 | 15 | `GameDevHardware` (`GameDevHardwareAPI`) | `tickWeekly` (engine:6314) |
| `sports-stadium-deals.js` | 462 | 9 | `SportsStadiumDeals`, `STADIUM_UPGRADES` | `tickStadiumEngine` |
| `board-targets.js` | 249 | 10 | `BoardTargets`, `BoardTargetsAPI` | `advanceBoardWeek` |

### Risk, place & restoration

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `production-insurance.js` | 183 | 5 | `InsuranceModule`, `INSURANCE_TIERS` | — |
| `location-scouting.js` | 170 | 5 | `LocationScoutingModule` | — |
| `film-locations-tax.js` | 544 | 16 | `FilmLocationsTax`, `DESTINATIONS` | `tickWeekly` (engine:6312) |
| `film-restoration.js` | 246 | 0 | `BOW_RESTORATION` | `tickWeekly` (engine:5009) |
| `studio-espionage.js` | 220 | 6 | `StudioEspionageAPI`, `ESPIONAGE_MISSIONS` | `tickEspionage` |

### Merch, screenings & war room

| module | lines | globals | published object / API | weekly hook |
| --- | ---: | ---: | --- | --- |
| `merch-licensing.js` | 302 | 9 | `MerchLicensing`, `MerchLicensingAPI` | `advanceMerchandiseWeek` |
| `test-screenings.js` | 257 | 6 | `TestScreeningsAPI` | — |
| `war-room.js` | 448 | 0 | `WarRoom` | `tickWeekly` (engine:6315) |

## 7. The publishing surface (how modules talk)

There is no import system. A module makes itself available by declaring a
top-level name; the engine calls it only behind a guard:

```js
if (typeof BOW_THEATERS !== "undefined" && typeof BOW_THEATERS.tickWeekly === "function")
  BOW_THEATERS.tickWeekly(G);
```

Rules that follow from this:

- **A guarded name that no file defines is a silently dead feature.** 104 hooks
  are guarded in `engine.js`; `test/no-phantom-hooks.mjs` asserts every one is
  defined by a module.
- **A duplicated top-level name silently wins by load order.**
  `test/duplicate-globals.mjs` asserts zero duplicates across the 68 modules.
- Headless suites (`jsdom`-based tests) get the API because each suite ends with
  `global.X = XAPI` guarded by a `typeof window/global` check.
- Weekly hooks are called in the order of §3 step 9 — a hook that depends on
  another module's week state must run after it.

## 8. Persistence

- `saveGame()` — `engine.js:292`; `loadGame()` — `engine.js:809`.
- `SAVE_KEY`, `BACKUP_PREFIX`, `CHECKPOINT_PREFIX`, `SLOT_META_PREFIX`,
  `SAVE_SLOT_COUNT`, `SAVE_MIGRATIONS` live in `engine.js`; `G.v` is the save
  version and `SAVE_MIGRATIONS` upgrades an old save field by field.
- Autosave writes once per week; slots export/import from Settings.
- Guards: `test/save-quota.mjs`, `test/save-guards.mjs` (quota and corrupt-save
  behaviour must not regress).

## 9. Web, PWA and Android

- `index.html` also bootstraps the PWA: `sw.js` registers on https/localhost and
  shows the update bar on `controllerchange`; the APK path queries
  `Capacitor.Plugins.App.getInfo()`. `manifest.webmanifest` carries the icons.
- `apk/build-www.js` stages the web tree into `apk/www` for Capacitor
  (`test/lot-packaging.cjs` verifies the nested `logic/` directory survives);
  `apk/README.md` and `apk/RELEASE-PIPELINE.md` hold the release flow.
- `crates/box_office_core` is a Rust crate compiled by wasm-bindgen into `pkg/`
  (`StudioLotEngine` — place/upgrade/demolish buildings, spawn and move agents,
  tick the lot). `studio-lot-engine.js` wraps it and falls back to
  `JSLotEngineFallback` when the wasm is absent; the wasm symbols are the
  **23 isolated graph nodes** in the Knowledge Gaps section (the JS side calls
  them dynamically, so no static edge exists).
- `.github/workflows/ci.yml` runs the test matrix; `release-apk.yml` builds the
  signed APK; `release.sh` is the local release path; `version.json` +
  `?v=48.3.1` in `index.html` are the cache-busting pair
  (`test/bundle-integrity.mjs` checks they agree).

## 10. Tests — which guard protects what

| suite | guards |
| --- | --- |
| `test/game-rules.mjs` (84 checks) | the pure formulas in `logic/game-rules.js` |
| `test/game-rules-wiring.mjs` | `engine.js` really delegates to `GameRules` |
| `test/duplicate-globals.mjs` | 1,238 top-level functions, all unique |
| `test/no-phantom-hooks.mjs` | 104 guarded hooks are all defined |
| `test/bundle-integrity.mjs` | `index.html` ⇄ `version.json` ⇄ module list agree |
| `test/smoke.js` + `test/smoke-body.js` | the engine boots and the first weeks run headless |
| `test/scenario-playthrough.mjs`, `test/balance.js` | a full scenario stays winnable and balanced |
| `test/collection-engine.mjs`, `collection-multiplier.mjs` | the Collection levers pay |
| `test/save-quota.mjs`, `save-guards.mjs`, `esc-attr.mjs`, `xss-holiday.mjs` | persistence and escaping |
| `test/lot-*.cjs/.mjs`, `*-browser.cjs` | the 2D Studio Lot (jsdom + real Chromium) |
| `test/*-desk.mjs`, `command-deck.mjs`, `header-settings-guide.mjs` | every desk renders and binds |
| `test/mobile-audit.cjs`, `test/e2e-smoke.spec.js` | 360/390/412 px layout, 44 px targets, back-peels-a-layer |
| `scripts/*.cjs` | art atlases and screenshots (not tests) |

`npm test` is the fast gate; `npm run test:all` adds the lot and arcs;
`npm run test:e2e` drives the real app in Chrome via Playwright.

## 11. What the graph says about the structure

- **God nodes** (degree): `esc()` 223, `log()` 222, `saveGame()` 162,
  `fmtM()` 112, `spend()` 98, `advanceWeek()` 78, `openModal()` 74,
  `beep()` 73, `toast()` 60, `earn()` 59.
  Read it as: escaping, logging, saving, money and modal plumbing are touched by
  nearly every feature — they are the true cross-cutting concerns.
- **Low cohesion, by design**: `engine.js`'s community (143 nodes) scores 0.02
  and `ui.js`'s (151 nodes) 0.02. These are not modules in a graph sense, they
  are the whole simulation and the whole UI. Splitting them is a real
  architectural option, not a nudge to rename things.
- **One bridge worth knowing**: `empireModal()` in `ui.js` reaches
  `brandCollab()`, `buildResort()`, `dtvSequel()` and `launchPublishing()` in
  `engine.js` indirectly — the empire desk is the UI's deepest hook into the sim.
- **No cycles** at file level: the global-scope design avoids import cycles
  entirely, at the cost of load-order coupling (§2).
- **Isolated nodes** (23): the wasm-bindgen exports in `pkg/` — expected, they
  are called dynamically from `studio-lot-engine.js`.
