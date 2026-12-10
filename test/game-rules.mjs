/* Pure rules unit tests. No DOM, no engine: every assertion pins one formula
   or edge case from logic/game-rules.js. Run: node test/game-rules.mjs */
import { createRequire } from "module";
import assert from "assert";

const require = createRequire(import.meta.url);
const R = require("../logic/game-rules.js");

let passed = 0;
function eq(name, actual, expected, tol = 1e-9) {
  const ok = (typeof actual === "number" && typeof expected === "number")
    ? Math.abs(actual - expected) <= tol
    : Object.is(actual, expected) || actual === expected;
  assert.ok(ok, `${name}: expected ${expected}, got ${actual}`);
  console.log("PASS  " + name);
  passed++;
}
function close(name, actual, expected, tol = 1e-9) {
  assert.ok(Math.abs(actual - expected) <= tol, `${name}: expected ${expected}, got ${actual}`);
  console.log("PASS  " + name);
  passed++;
}

/* rentals: standard 53% domestic split, 1-decimal money */
eq("rentals 100 -> 53", R.rentals(100), 53);
eq("rentals 33.3 -> 17.6", R.rentals(33.3), 17.6);
eq("rentals split 1.1 -> 58.3", R.rentals(100, 1.1), 58.3);
eq("rentals split 0 ignored", R.rentals(100, 0), 53);
eq("rentals NaN -> 0", R.rentals("nope"), 0);

/* weekly gross: geometric decay from the opening week */
eq("weeklyGross 50 @0.5 wk1 -> 25", R.weeklyGross(50, 0.5, 1), 25);
eq("weeklyGross 50 @0.5 wk0 -> 50", R.weeklyGross(50, 0.5, 0), 50);
close("weeklyGross 100 @0.8 wk3 -> 51.2", R.weeklyGross(100, 0.8, 3), 51.2);
eq("weeklyGross clamps decay <0 to 0", R.weeklyGross(100, -1, 2), 0);
eq("weeklyGross NaN -> 0", R.weeklyGross(NaN, 0.5, 1), 0);

/* legs / decay */
close("decayOf 2 -> 0.5", R.decayOf(2), 0.5);
close("decayOf clamps low legs", R.decayOf(0.1), 1 - 1 / R.LEGS_MIN);
eq("legs neutral quality 50 -> 2.16", R.legs({ qualityOverall: 50 }), 2.16);
eq("legs max clamp", R.legs({ qualityOverall: 200 }), R.LEGS_MAX);
eq("legs min clamp", R.legs({ qualityOverall: -100 }), R.LEGS_MIN);
eq("legs holiday +0.12", R.legs({ qualityOverall: 50, holiday: true }), 2.28);
eq("legs audience >=85 +0.08", R.legs({ qualityOverall: 50, audienceScore: 85 }), 2.24);
eq("legs audience <=40 -0.10", R.legs({ qualityOverall: 50, audienceScore: 40 }), 2.06);
close("legs piracy 0.005 -> -0.04", R.legs({ qualityOverall: 50, piracyPenalty: 0.005 }), 2.12);
eq("legs premium +0.05", R.legs({ qualityOverall: 50, premium: true }), 2.21);
eq("legs embargo good critics +0.05", R.legs({ qualityOverall: 50, embargoActive: true, embargoCritic: 70 }), 2.21);
eq("legs embargo bad critics -0.10", R.legs({ qualityOverall: 50, embargoActive: true, embargoCritic: 20 }), 2.06);
eq("legs ability/collection/warroom stack", R.legs({ qualityOverall: 50, abilityLegs: 0.1, collectionLegs: 0.1, warRoomLegs: 0.1 }), 2.46);
eq("legs undefined quality defaults 50", R.legs({}), 2.16);
eq("legs NaN quality defaults 50", R.legs({ qualityOverall: "x" }), 2.16);

/* marketing saturation and effect */
eq("saturate 45 unchanged", R.saturateMarketing(45), 45);
close("saturate 55 log curve", R.saturateMarketing(55), 45 + Math.log10(11) * 16);
eq("saturate 0 -> 0", R.saturateMarketing(0), 0);
close("marketingEffect at recommendation -> 1", R.marketingEffect({ marketing: 20, recommended: 20 }), 1);
close("marketingEffect 2x -> 2^0.45", R.marketingEffect({ marketing: 40, recommended: 20 }), Math.pow(2, 0.45));
eq("marketingEffect caps at 1.55", R.marketingEffect({ marketing: 10000, recommended: 1 }), 1.55);
eq("marketingEffect floor at 0.5", R.marketingEffect({ marketing: 0, recommended: 1000 }), 0.5);
close("marketingEffect upgrade x1.10", R.marketingEffect({ marketing: 20, recommended: 20, upgradeMarketing: true }), 1.1);
close("marketingEffect distribution x1.05", R.marketingEffect({ marketing: 20, recommended: 20, ownsDistribution: true }), 1.05);
close("marketingEffect CMO level 2 -> x1.24", R.marketingEffect({ marketing: 20, recommended: 20, cmoLevelMult: 2 }), 1.24);
close("marketingEffect stacks", R.marketingEffect({ marketing: 20, recommended: 20, upgradeMarketing: true, ownsDistribution: true, cmoLevelMult: 1 }), 1.1 * 1.05 * 1.12);
eq("marketingEffect zero rec avoids divide-by-zero", R.marketingEffect({ marketing: 10, recommended: 0 }), 1.55);

/* stars */
close("starFactor one 6-power star -> 1.45", R.starFactor({ castPowers: [6] }), 1.45);
close("starFactor caps at six points", R.starFactor({ castPowers: [4, 6] }), 1.45);
close("starFactor two scandals x0.88", R.starFactor({ castPowers: [1], scandalCount: 2 }), 1.075 * 0.88);
close("starFactor scandal floor 0.82", R.starFactor({ castPowers: [1], scandalCount: 99 }), 1.075 * 0.82);
close("starFactor toxic x0.93", R.starFactor({ castPowers: [1], toxic: true }), 1.075 * 0.93);
close("starFactor no cast -> 1", R.starFactor({}), 1);
close("starFactor ignores NaN powers", R.starFactor({ castPowers: [NaN, 2] }), 1.15);

/* opening base / clamp */
close("openingBase multiplies all four inputs", R.openingBase({ scaleOpenBase: 10, genreMass: 1.2, genreOpenBoost: 1.1, inflation: 1.05 }), 10 * 1.2 * 1.1 * 1.05);
close("openingBase defaults", R.openingBase({ scaleOpenBase: 10 }), 10);
eq("openingClamp floor", R.openingClamp(0.1), R.OPENING_MIN);
eq("openingClamp cap", R.openingClamp(999), R.OPENING_MAX);
eq("openingClamp NaN -> floor", R.openingClamp(NaN), R.OPENING_MIN);

/* multiplier helpers */
eq("holidayGross 100 -> 118", R.holidayGross(100, true), 118);
eq("holidayGross non-holiday unchanged", R.holidayGross(100, false), 100);
eq("holidayGross custom lift +10%", R.holidayGross(100, true, 0.1), 110);
close("piracyGross 50% x 0.3 damage -> 85", R.piracyGross(100, 50, 0.3), 85);
close("piracyGross clamps meter", R.piracyGross(100, 500, 0.3), 70);

/* breakeven */
close("breakeven 100+25 @0.48", R.breakeven(100, 25), 125 / 0.48);
close("breakeven custom share", R.breakeven(100, 25, 0.5), 250);
close("breakeven zero budget/marketing", R.breakeven(0, 0), 0);

/* ledger */
eq("netLedger excludes financing", R.netLedger({ theatrical: 10.04, overhead: -2.04, financing: 500 }), 8);
eq("netLedger rounds one decimal", R.netLedger({ a: 0.04, b: 0.05 }), 0.1);
eq("netLedger empty -> 0", R.netLedger({}), 0);
eq("netLedger custom exclusions", R.netLedger({ a: 5, b: 3 }, ["b"]), 5);
eq("netLedger ignores non-numeric rows", R.netLedger({ a: 5, note: "x" }), 5);

/* competition */
eq("competition no rivals -> 1", R.competitionFactor(10, []), 1);
close("competition one equal rival", R.competitionFactor(10, [10]), Math.pow(0.5, 0.55) * 1.08);
close("competition three rivals crowd 0.9", R.competitionFactor(10, [10, 10, 10]), Math.pow(0.25, 0.55) * 0.9);
eq("competition floor", R.competitionFactor(0.0001, [1000]), 0.15);
close("competition near-monopoly", R.competitionFactor(1000, [0.1]), Math.pow((Math.pow(1000, 0.8) / (Math.pow(1000, 0.8) + Math.pow(0.1, 0.8))), 0.55) * 1.08);
eq("competition cap", R.competitionFactor(1e12, [0.001]), 1.08);

console.log(`\n${passed} checks passed`);
