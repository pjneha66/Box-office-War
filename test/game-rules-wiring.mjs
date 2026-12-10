/* Wiring test: proves engine.js delegates its core math to logic/game-rules.js
   instead of silently running the inline fallback. Loads data + rules + engine
   in a VM (same scope model as the browser), swaps module functions for
   sentinels, and checks the engine returns the sentinel values. */
import fs from "fs";
import path from "path";
import vm from "vm";
import assert from "assert";
import { fileURLToPath } from "url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const read = (f) => fs.readFileSync(path.join(ROOT, f), "utf8").replace(/"use strict";/g, "");

const mem = {};
const sandbox = {
  console, Math, JSON, Date, isFinite, isNaN, parseInt, parseFloat,
  Number, String, Object, Array, Boolean, Error, Map, Set, Promise,
  setTimeout, clearTimeout, queueMicrotask,
  localStorage: {
    getItem: (k) => (k in mem ? mem[k] : null),
    setItem: (k, v) => { mem[k] = String(v); },
    removeItem: (k) => { delete mem[k]; }
  }
};
sandbox.window = sandbox;
sandbox.global = sandbox;
vm.createContext(sandbox);
vm.runInContext(read("logic/game-rules.js"), sandbox, { filename: "logic/game-rules.js" });
vm.runInContext(read("data.js"), sandbox, { filename: "data.js" });
vm.runInContext(read("engine.js"), sandbox, { filename: "engine.js" });

const R = sandbox.GameRules;
assert.ok(R && typeof R.legs === "function", "GameRules must be visible to engine.js");
console.log("PASS  engine sees GameRules");

let passed = 1;
function check(name, ok) {
  assert.ok(ok, name);
  console.log("PASS  " + name);
  passed++;
}

/* weekNet must call netLedger */
const realNetLedger = R.netLedger;
R.netLedger = () => 42.5;
check("weekNet delegates to GameRules.netLedger", sandbox.weekNet({ theatrical: 1, financing: 999 }) === 42.5);
R.netLedger = realNetLedger;

/* breakevenWW must call breakeven (pass marketing so recMarketing is skipped) */
const realBreakeven = R.breakeven;
let breakevenArgs = null;
R.breakeven = (b, m, s) => { breakevenArgs = [b, m, s]; return 77; };
check("breakevenWW delegates to GameRules.breakeven", sandbox.breakevenWW({ budget: 10, marketing: 5 }) === 77);
check("breakevenWW forwards budget, marketing and share",
  breakevenArgs[0] === 10 && breakevenArgs[1] === 5 && breakevenArgs[2] === R.WORLDWIDE_SHARE);
R.breakeven = realBreakeven;

/* legsOf must call legs with the derived film modifiers */
const realLegs = R.legs;
let legsArgs = null;
R.legs = (o) => { legsArgs = o; return 3.33; };
vm.runInContext("G = { upgrades: {}, week: 1, studio: { rep: 60 }, infl: 1, rivals: [], projects: [], films: [], tech: { done: {} }, execs: {}, exhibRel: 50, exhibitor: 50 };", sandbox);
const film = {
  genre: "drama", quality: { overall: 61, aud: 70, critic: 60 },
  releaseWeek: 1, pattern: "wide", rollout: "day", cast: [], campaignLegs: 0.2
};
check("legsOf delegates to GameRules.legs", sandbox.legsOf(film) === 3.33);
check("legsOf forwards quality/holiday/audience/campaign",
  legsArgs.qualityOverall === 61 && legsArgs.campaignLegs === 0.2 && legsArgs.audienceScore === 70);
R.legs = realLegs;

/* Legacy fallback still works when the module is absent */
const noRules = Object.assign({}, sandbox);
delete noRules.GameRules;
const ctx2 = vm.createContext({
  console, Math, JSON, Date, isFinite, isNaN, parseInt, parseFloat,
  Number, String, Object, Array, Boolean, Error, Map, Set, Promise,
  setTimeout, clearTimeout, queueMicrotask, localStorage: sandbox.localStorage
});
ctx2.window = ctx2;
vm.runInContext(read("data.js"), ctx2, { filename: "data.js" });
vm.runInContext(read("engine.js"), ctx2, { filename: "engine.js" });
check("engine loads without the module (fallback path)", typeof ctx2.weekNet === "function");
check("fallback ledger still excludes financing", ctx2.weekNet({ theatrical: 10, financing: 500 }) === 10);

/* expectedOpening uses the module helpers. Build a minimal game and project. */
sandbox.newGame("indie", "Wiring Test", { scenario: "standard", difficulty: "normal", slot: 1 });
const G = vm.runInContext("G", sandbox);
const S = sandbox.DATA.SCALES.mid;
const project = {
  id: "t1", title: "Wiring Test Film", genre: "drama", scale: "mid",
  budget: S.budget, marketing: 20, rating: "PG-13", cast: [],
  pattern: "wide", rollout: "day", releaseWeek: G.week
};
const spyBase = R.openingBase, spyStar = R.starFactor, spyMkt = R.marketingEffect;
let usedBase = false, usedStar = false, usedMkt = false;
R.openingBase = (o) => { usedBase = true; return 11; };
R.starFactor = (o) => { usedStar = true; return 1.21; };
R.marketingEffect = (o) => { usedMkt = true; return 1.1; };
const opening = sandbox.expectedOpening(project, G.week);
check("expectedOpening uses GameRules.openingBase", usedBase);
check("expectedOpening uses GameRules.starFactor", usedStar);
check("expectedOpening uses GameRules.marketingEffect", usedMkt);
check("expectedOpening returns a finite positive value", isFinite(opening) && opening > 0);
R.openingBase = spyBase; R.starFactor = spyStar; R.marketingEffect = spyMkt;

/* tickTheatrical uses weeklyGross/rentals/decayOf and books the ledger. */
const film2 = {
  id: "f2", title: "Legs Test", genre: "drama", scale: "mid", budget: 30, marketing: 10,
  quality: { overall: 60, crit: 60, aud: 70, critic: 60 }, director: null, writer: null, producer: null,
  cast: [], review: [], weekly: [], opening: 40, dom: 40, intl: 0, ww: 40, legs: 0, decay: 0,
  weeksOut: 1, inTheaters: true, releaseWeek: 1, pattern: "wide", rollout: "day", presales: 0
};
G.films = [film2];
G.weekTx = { theatrical: 0 };
const spyWeekly = R.weeklyGross, spyRentals = R.rentals, spyDecay = R.decayOf;
let usedWeekly = false, usedRentals = false, usedDecay = false;
R.weeklyGross = () => { usedWeekly = true; return 12; };
R.rentals = () => { usedRentals = true; return 6.4; };
R.decayOf = () => { usedDecay = true; return 0.5; };
sandbox.tickTheatrical();
check("tickTheatrical uses GameRules.decayOf", usedDecay);
check("tickTheatrical uses GameRules.weeklyGross", usedWeekly);
check("tickTheatrical uses GameRules.rentals", usedRentals);
check("tickTheatrical books the rental into weekTx", Math.abs(G.weekTx.theatrical - 6.4) < 1e-9);
R.weeklyGross = spyWeekly; R.rentals = spyRentals; R.decayOf = spyDecay;

console.log(`\n${passed} checks passed`);
