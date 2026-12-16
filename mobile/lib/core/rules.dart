/// Pure box-office and ledger rules for Box Office War.
/// No Flutter imports, no storage and no global state: every formula is
/// deterministic and directly unit-testable. All money values are in $millions.
library;

import 'dart:math' as math;

class LegsInput {
  const LegsInput({
    this.qualityOverall = 50,
    this.genreLegsAdj = 0,
    this.holiday = false,
    this.audienceScore = 50,
    this.piracyPenalty = 0,
    this.patternLegs = 0,
    this.rolloutLegs = 0,
    this.premium = false,
    this.animationTech = false,
    this.animationBonus = 0,
    this.campaignLegs = 0,
    this.embargoActive = false,
    this.embargoCritic = 50,
    this.abilityLegs = 0,
    this.collectionLegs = 0,
    this.warRoomLegs = 0,
  });

  final double qualityOverall;
  final double genreLegsAdj;
  final bool holiday;
  final double audienceScore;
  final double piracyPenalty;
  final double patternLegs;
  final double rolloutLegs;
  final bool premium;
  final bool animationTech;
  final double animationBonus;
  final double campaignLegs;
  final bool embargoActive;
  final double embargoCritic;
  final double abilityLegs;
  final double collectionLegs;
  final double warRoomLegs;
}

class MarketingInput {
  const MarketingInput({
    this.marketing = 0,
    this.recommended = 1,
    this.upgradeMarketing = false,
    this.ownsDistribution = false,
    this.cmoLevelMult = 0,
  });

  final double marketing;
  final double recommended;
  final bool upgradeMarketing;
  final bool ownsDistribution;
  final double cmoLevelMult;
}

class GameRules {
  GameRules._();

  static const double domesticShare = 0.53;
  static const double worldwideShare = 0.48;
  static const double openingMin = 1.2;
  static const double openingMax = 320.0;
  static const double legsMin = 1.45;
  static const double legsMax = 4.4;

  static double clamp(double n, double lo, double hi) => n < lo ? lo : (n > hi ? hi : n);

  static double round1(double n) => (n * 10).round() / 10;

  static double _pow(double x, num e) => math.pow(x, e).toDouble();

  /// Studio rental on a dollar of gross. [splitMult] is the exhibition deal.
  static double rentals(double gross, [double splitMult = 1]) {
    if (!gross.isFinite) return 0;
    final m = (!splitMult.isFinite || splitMult <= 0) ? 1.0 : splitMult;
    return round1(gross * domesticShare * m);
  }

  /// Weekly theatrical gross under geometric decay. Week 1 is the opening.
  static double weeklyGross(double opening, double decay, int weeksOut) {
    if (!opening.isFinite || !decay.isFinite) return 0;
    return opening * _pow(clamp(decay, 0, 1), weeksOut);
  }

  /// Total / opening multiplier, clamped to the healthy 1.45x..4.4x band.
  static double legs(LegsInput o) {
    var q = o.qualityOverall;
    if (!q.isFinite) q = 50;
    var l = 1.6 + (q - 30) * 0.028 + o.genreLegsAdj;
    if (o.holiday) l += 0.12;
    if (o.audienceScore.isFinite) {
      if (o.audienceScore >= 85) l += 0.08;
      if (o.audienceScore <= 40) l -= 0.10;
    }
    l -= o.piracyPenalty * 8;
    l += o.patternLegs + o.rolloutLegs;
    if (o.premium) l += 0.05;
    if (o.animationTech) l += 0.10;
    l += o.animationBonus + o.campaignLegs + o.abilityLegs + o.collectionLegs + o.warRoomLegs;
    if (o.embargoActive) l += o.embargoCritic >= 55 ? 0.05 : -0.10;
    return clamp(l, legsMin, legsMax);
  }

  static double decayOf(double legs) {
    final l = clamp(legs.isFinite && legs > 0 ? legs : legsMin, legsMin, legsMax);
    return 1 - 1 / l;
  }

  /// Diminishing returns above $45M of marketing (log curve).
  static double saturateMarketing(double marketing) {
    var m = marketing.isFinite ? marketing : 0.0;
    if (m > 45) m = 45 + (math.log(1 + (m - 45)) / math.ln10) * 16;
    return m;
  }

  static double marketingEffect(MarketingInput o) {
    final spent = saturateMarketing(o.marketing);
    final rec = (!o.recommended.isFinite || o.recommended <= 0) ? 1.0 : o.recommended;
    var f = clamp(_pow((spent < 1 ? 1 : spent) / rec, 0.45), 0.5, 1.55);
    if (o.upgradeMarketing) f *= 1.10;
    if (o.ownsDistribution) f *= 1.05;
    if (o.cmoLevelMult > 0) f *= 1 + 0.12 * o.cmoLevelMult;
    return f;
  }

  /// Each point of drawing power adds 7.5% up to six points. Scandals and
  /// unrehabbed toxicity erode the opening.
  static double starFactor(List<double> castPowers, {int scandalCount = 0, bool toxic = false}) {
    var sum = 0.0;
    for (final p in castPowers) {
      if (p.isFinite) sum += p;
    }
    var f = 1 + 0.075 * (sum > 6 ? 6 : sum);
    if (scandalCount > 0) {
      final s = 1 - 0.06 * scandalCount;
      f *= s < 0.82 ? 0.82 : s;
    }
    if (toxic) f *= 0.93;
    return f;
  }

  static double openingBase({
    required double scaleOpenBase,
    double genreMass = 1,
    double genreOpenBoost = 1,
    double inflation = 1,
  }) {
    if (!scaleOpenBase.isFinite) scaleOpenBase = 0;
    if (!genreMass.isFinite) genreMass = 1;
    if (!genreOpenBoost.isFinite) genreOpenBoost = 1;
    final infl = (!inflation.isFinite || inflation <= 0) ? 1.0 : inflation;
    return scaleOpenBase * genreMass * genreOpenBoost * infl;
  }

  static double openingClamp(double gross) => gross.isFinite ? clamp(gross, openingMin, openingMax) : openingMin;

  static double holidayGross(double gross, bool holiday, [double lift = 0.18]) => holiday ? gross * (1 + lift) : gross;

  static double piracyGross(double gross, double piracy, double maxDamage) => gross * (1 - clamp(piracy, 0, 100) / 100 * maxDamage);

  /// Worldwide gross needed to break even.
  static double breakeven(double budget, double marketing, [double share = worldwideShare]) {
    final s = (!share.isFinite || share <= 0) ? worldwideShare : share;
    return (budget + marketing) / s;
  }

  /// Weekly operating net. Financing is a balance-sheet movement and excluded.
  static double netLedger(Map<String, double> tx, {Set<String> exclude = const {'financing'}}) {
    var n = 0.0;
    tx.forEach((k, v) {
      if (exclude.contains(k) || !v.isFinite) return;
      n += v;
    });
    return round1(n);
  }

  /// Weekend share against rival releases, smoothed and crowd-adjusted.
  static double competitionFactor(double selfWeight, List<double> rivalWeights) {
    if (rivalWeights.isEmpty) return 1;
    final wSelf = _pow(selfWeight < 1 ? 1 : selfWeight, 0.8);
    var sum = wSelf;
    for (final r in rivalWeights) {
      final w = r < 0.1 ? 0.1 : r;
      sum += _pow(w, 0.8);
    }
    final share = sum > 0 ? wSelf / sum : 1.0;
    final crowd = rivalWeights.length == 1 ? 1.08 : (rivalWeights.length == 2 ? 1.0 : 0.9);
    return clamp(_pow(share, 0.55) * crowd, 0.15, 1.08);
  }

  /// Total/opening multiplier from box-office performance: a film that opens
  /// far above its tracking gets longer legs, a flop loses them.
  static double performanceLegs(double opening, double expected) {
    if (expected <= 0) return 0;
    return clamp((opening / expected - 1) * 0.35, -0.35, 0.35);
  }
}
