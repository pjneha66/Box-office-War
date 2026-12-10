/* BOX OFFICE WAR — pure rules module.
   All money is in $millions. No DOM, no storage, no globals besides the single
   GameRules export, so every formula can be unit-tested in Node or the browser.
   engine.js delegates to these functions when this file is loaded; the inline
   copies remain as a fallback for tooling that loads engine.js alone. */
(function (root, factory) {
  "use strict";
  var api = factory();
  if (typeof module === "object" && module && module.exports) module.exports = api;
  if (root) root.GameRules = api;
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
  "use strict";

  var DOMESTIC_SHARE = 0.53;
  var WORLDWIDE_SHARE = 0.48;
  var OPENING_MIN = 1.2;
  var OPENING_MAX = 320;
  var LEGS_MIN = 1.45;
  var LEGS_MAX = 4.4;

  function clamp(n, lo, hi) {
    return Math.min(hi, Math.max(lo, n));
  }

  function round1(n) {
    return Math.round(n * 10) / 10;
  }

  /* Studio rental on a dollar of gross. splitMult is the exhibition split
     multiplier (1 = the standard deal). */
  function rentals(gross, splitMult) {
    var g = Number(gross);
    if (!isFinite(g)) return 0;
    var m = Number(splitMult);
    if (!isFinite(m) || m <= 0) m = 1;
    return round1(g * DOMESTIC_SHARE * m);
  }

  /* Weekly theatrical gross under geometric decay. weeksOut starts at 1 for
     the opening week itself, matching engine.tickTheatrical. */
  function weeklyGross(opening, decay, weeksOut) {
    var o = Number(opening);
    var d = Number(decay);
    var w = Number(weeksOut);
    if (!isFinite(o) || !isFinite(d) || !isFinite(w)) return 0;
    return o * Math.pow(clamp(d, 0, 1), w);
  }

  function decayOf(legs) {
    var l = clamp(Number(legs) || LEGS_MIN, LEGS_MIN, LEGS_MAX);
    return 1 - 1 / l;
  }

  /* Total/opening multiplier. Every modifier is opt-in so a plain film with
     neutral inputs lands on the drama profile. */
  function legs(o) {
    o = o || {};
    var q = Number(o.qualityOverall);
    if (!isFinite(q)) q = 50;
    var l = 1.6 + (q - 30) * 0.028 + (Number(o.genreLegsAdj) || 0);
    if (o.holiday) l += 0.12;
    var aud = Number(o.audienceScore);
    if (isFinite(aud)) {
      if (aud >= 85) l += 0.08;
      if (aud <= 40) l -= 0.10;
    }
    if (o.piracyPenalty) l -= Number(o.piracyPenalty) * 8;
    l += Number(o.patternLegs) || 0;
    l += Number(o.rolloutLegs) || 0;
    if (o.premium) l += 0.05;
    if (o.animationTech) l += 0.1;
    l += Number(o.animationBonus) || 0;
    l += Number(o.campaignLegs) || 0;
    if (o.embargoActive) l += (Number(o.embargoCritic) >= 55) ? 0.05 : -0.10;
    l += Number(o.abilityLegs) || 0;
    l += Number(o.collectionLegs) || 0;
    l += Number(o.warRoomLegs) || 0;
    return clamp(l, LEGS_MIN, LEGS_MAX);
  }

  /* Diminishing returns above $45M of marketing: each further dollar still
     buys reach, but on a log curve instead of linearly. */
  function saturateMarketing(marketing) {
    var m = Number(marketing) || 0;
    if (m > 45) m = 45 + Math.log10(1 + (m - 45)) * 16;
    return m;
  }

  /* Marketing multiplier vs the studio's recommended spend. */
  function marketingEffect(o) {
    o = o || {};
    var spent = saturateMarketing(o.marketing);
    var rec = Number(o.recommended);
    if (!isFinite(rec) || rec <= 0) rec = 1;
    var f = clamp(Math.pow(Math.max(spent, 1) / rec, 0.45), 0.5, 1.55);
    if (o.upgradeMarketing) f *= 1.10;
    if (o.ownsDistribution) f *= 1.05;
    var cmo = Number(o.cmoLevelMult) || 0;
    if (cmo > 0) f *= 1 + 0.12 * cmo;
    return f;
  }

  /* Star power: each point of NA drawing power adds 7.5% up to six points;
     scandals and unrehabbed toxicity erode the opening. */
  function starFactor(o) {
    o = o || {};
    var powers = o.castPowers || [];
    var sum = 0;
    for (var i = 0; i < powers.length; i++) {
      var p = Number(powers[i]);
      if (isFinite(p)) sum += p;
    }
    var f = 1 + 0.075 * Math.min(sum, 6);
    var scandalous = Math.max(0, Number(o.scandalCount) || 0);
    if (scandalous) f *= Math.max(0.82, 1 - 0.06 * scandalous);
    if (o.toxic) f *= 0.93;
    return f;
  }

  /* Scale base x genre mass x genre opening boost x inflation. */
  function openingBase(o) {
    o = o || {};
    var scale = Number(o.scaleOpenBase);
    if (!isFinite(scale)) scale = 0;
    var mass = Number(o.genreMass);
    if (!isFinite(mass)) mass = 1;
    var boost = Number(o.genreOpenBoost);
    if (!isFinite(boost)) boost = 1;
    var infl = Number(o.inflation);
    if (!isFinite(infl) || infl <= 0) infl = 1;
    return scale * mass * boost * infl;
  }

  function openingClamp(gross) {
    var g = Number(gross);
    if (!isFinite(g)) return OPENING_MIN;
    return clamp(g, OPENING_MIN, OPENING_MAX);
  }

  function holidayGross(gross, holiday, lift) {
    var g = Number(gross) || 0;
    if (!holiday) return g;
    var l = (lift == null) ? 0.18 : Number(lift);
    return g * (1 + (isFinite(l) ? l : 0.18));
  }

  function piracyGross(gross, piracy, maxDamage) {
    var g = Number(gross) || 0;
    var p = clamp(Number(piracy) || 0, 0, 100) / 100;
    var d = Number(maxDamage);
    if (!isFinite(d)) d = 0;
    return g * (1 - p * d);
  }

  /* World-wide gross needed for the studio to break even. */
  function breakeven(budget, marketing, share) {
    var b = Number(budget) || 0;
    var m = Number(marketing) || 0;
    var s = Number(share);
    if (!isFinite(s) || s <= 0) s = WORLDWIDE_SHARE;
    return (b + m) / s;
  }

  /* Weekly ledger net. Financing is deliberately excluded because it is a
     balance-sheet movement, not operating income. */
  function netLedger(tx, exclude) {
    var skip = {};
    var list = exclude || ["financing"];
    for (var i = 0; i < list.length; i++) skip[list[i]] = true;
    var n = 0;
    for (var k in tx) {
      if (!Object.prototype.hasOwnProperty.call(tx, k)) continue;
      if (skip[k]) continue;
      var v = Number(tx[k]);
      if (isFinite(v)) n += v;
    }
    return round1(n);
  }

  /* Competition: share of the weekend against rival/openers, smoothed. */
  function competitionFactor(selfWeight, rivalWeights) {
    var list = rivalWeights || [];
    if (!list.length) return 1;
    var wSelf = Math.pow(Math.max(Number(selfWeight) || 1, 1), 0.8);
    var sum = wSelf;
    for (var i = 0; i < list.length; i++) {
      var w = Math.max(Number(list[i]) || 0, 0.1);
      sum += Math.pow(w, 0.8);
    }
    var share = sum > 0 ? wSelf / sum : 1;
    var crowd = list.length === 1 ? 1.08 : list.length === 2 ? 1.0 : 0.9;
    return clamp(Math.pow(share, 0.55) * crowd, 0.15, 1.08);
  }

  return {
    DOMESTIC_SHARE: DOMESTIC_SHARE,
    WORLDWIDE_SHARE: WORLDWIDE_SHARE,
    OPENING_MIN: OPENING_MIN,
    OPENING_MAX: OPENING_MAX,
    LEGS_MIN: LEGS_MIN,
    LEGS_MAX: LEGS_MAX,
    clamp: clamp,
    round1: round1,
    rentals: rentals,
    weeklyGross: weeklyGross,
    decayOf: decayOf,
    legs: legs,
    saturateMarketing: saturateMarketing,
    marketingEffect: marketingEffect,
    starFactor: starFactor,
    openingBase: openingBase,
    openingClamp: openingClamp,
    holidayGross: holidayGross,
    piracyGross: piracyGross,
    breakeven: breakeven,
    netLedger: netLedger,
    competitionFactor: competitionFactor
  };
});
