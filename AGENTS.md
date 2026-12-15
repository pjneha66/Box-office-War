# AGENTS.md — Box Office War

A phone-first Hollywood studio tycoon that runs in any browser: **pure HTML/CSS/JS,
no framework, no build step, no server.** Android ships the same web tree through
Capacitor.

## Read the map first

`graphify-out/` holds a queryable map of the whole game (built with
`graphify extract . --code-only`). It is generated and .gitignore'd — regenerate
with `graphify update .` (seconds, no LLM) and use it before searching by hand:

```bash
graphify query "how does a release earn money each week"
graphify def "tickFinance"                 # file:line
graphify callers "earn"                     # call sites
graphify affected "weekTx"                  # what a change touches
```

[`docs/GRAPH-MAP.md`](docs/GRAPH-MAP.md) is the human map: load order, the
weekly tick, the `G` state, the 68-module inventory, the hook surface, saves,
the Android path and which test guards what.

## Entry points

- `index.html` — the app: markup + 68 `<script>` modules in dependency order
  (lines 201–268) + the PWA/APK update bootstrap. Insert a module inside its
  layer, never before the layer it depends on.
- `engine.js` — the simulation: `newGame()` L20, `saveGame()` L292,
  `loadGame()` L809, ledger `earn()` L115 / `spend()` L121, `tickFinance()`
  L4980, `advanceWeek()` L6229, `cashflowForecast()` L6553.
- `ui.js` — every desk: `render()` L1312, `openModal()` L540, `bindView()` L7519.
- `logic/game-rules.js` — the pure box-office math (`GameRules`), no DOM, no
  storage; `engine.js` delegates and keeps inline fallbacks.
- `apk/build-www.js` — stages the web tree into `apk/www` for Capacitor;
  `crates/box_office_core` → `pkg/` is the wasm Studio Lot engine.

## Invariants — do not break these

1. **No duplicate top-level names.** 68 files share one global scope; a
   redeclared name silently shadows the earlier implementation.
   Guarded by `test/duplicate-globals.mjs`.
2. **No phantom hooks.** `engine.js` calls ~104 optional functions behind
   `typeof x === "function"`; a name no module defines is a feature that is
   dead forever and fails silently. Guarded by `test/no-phantom-hooks.mjs`.
3. **Money only through the ledger.** `earn()` / `spend()` are the only writers
   of `G.studio.cash`; they also book `G.weekTx[cat]`. Writing cash directly
   breaks the weekly books. The weekly net excludes `financing`.
4. **Reset the ledger before booking.** `advanceWeek()` clears `G.weekTx`
   before any income lands; nothing may book earlier.
5. **Weekly hooks run in `advanceWeek()` order.** A hook that reads another
   subsystem's week state must run after it.
6. **`logic/game-rules.js` stays pure** — no DOM, no storage, no globals; that
   is what makes the formulas unit-testable.
7. **`index.html`, `version.json` and `?v=` must agree.** Guarded by
   `test/bundle-integrity.mjs`.
8. **Phone first.** 360/390/412 px, 44 px touch targets, one rail per desk,
   back peels one layer. Guarded by `test/mobile-audit.cjs` and the Playwright
   flows.
9. **No build step for the web app.** Keep it openable from `index.html`; the
   APK re-stages the same files.

## Checks

```bash
npm test                  # fast gate: rules, wiring, guards, desks, lot, balance
npm run test:all          # + the lot engine and arcs
npm run test:e2e          # Playwright against the real app in Chrome
```

Read `docs/GAME-LOGIC.md` for the simulation's rules and the box-office math,
`docs/DECISIONS.md` for why the stack is what it is.
