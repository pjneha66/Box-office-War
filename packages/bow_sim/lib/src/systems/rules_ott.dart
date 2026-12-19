/// Pure OTT streaming economics & finite-market cohort simulation math.
///
/// Zero free automatic growth: platforms compete inside each territory's finite
/// addressable households. Growth depends strictly on catalog appeal, originals,
/// pricing vs affordability, marketing, reliability, satisfaction, and rivals.
library;

import '../core/math_utils.dart';

class OttMarketTickInput {
  const OttMarketTickInput({
    required this.addressableHouseholdsM,
    required this.currentPaidSubsM,
    required this.currentFreeUsersM,
    required this.totalRivalPaidSubsM,
    required this.totalRivalFreeUsersM,
    required this.catalogAppeal, // 0..100
    required this.originalsStrength, // 0..100
    required this.catalogFreshness, // 0..1
    required this.effectivePriceUsd,
    required this.affordabilityIndex, // 0.15..1.25
    required this.hasFreeAdTier,
    required this.hasAdSupportedPaidTier,
    required this.avgAdLoadMinPerHr,
    required this.adCpmUsd,
    required this.marketingBudgetM,
    required this.localizationScore, // 0..1
    required this.satisfaction, // 0..1
    required this.reliability, // 0.5..0.999
    required this.techLevel, // 1..10
    required this.rivalAvgAppeal, // 0..100
    required this.rivalAvgPriceUsd,
    required this.crackdownActive,
    required this.householdSharingRate,
    required this.eventSubBoostM,
  });

  final double addressableHouseholdsM;
  final double currentPaidSubsM;
  final double currentFreeUsersM;
  final double totalRivalPaidSubsM;
  final double totalRivalFreeUsersM;
  final double catalogAppeal;
  final double originalsStrength;
  final double catalogFreshness;
  final double effectivePriceUsd;
  final double affordabilityIndex;
  final bool hasFreeAdTier;
  final bool hasAdSupportedPaidTier;
  final double avgAdLoadMinPerHr;
  final double adCpmUsd;
  final double marketingBudgetM;
  final double localizationScore;
  final double satisfaction;
  final double reliability;
  final int techLevel;
  final double rivalAvgAppeal;
  final double rivalAvgPriceUsd;
  final bool crackdownActive;
  final double householdSharingRate;
  final double eventSubBoostM;
}

class OttMarketTickResult {
  const OttMarketTickResult({
    required this.nextPaidSubsM,
    required this.nextFreeUsersM,
    required this.grossAddsM,
    required this.returningAddsM,
    required this.churnedM,
    required this.upgradesM,
    required this.downgradesM,
    required this.churnRateMonthly,
    required this.subRevenueM,
    required this.adRevenueM,
    required this.adImpressionsM,
    required this.watchHoursM,
    required this.completionRate,
    required this.marketShare,
    required this.drivers,
  });

  final double nextPaidSubsM;
  final double nextFreeUsersM;
  final double grossAddsM;
  final double returningAddsM;
  final double churnedM;
  final double upgradesM;
  final double downgradesM;
  final double churnRateMonthly;
  final double subRevenueM;
  final double adRevenueM;
  final double adImpressionsM;
  final double watchHoursM;
  final double completionRate;
  final double marketShare;
  final List<String> drivers;
}

class OttRules {
  OttRules._();

  /// Fair local monthly price benchmark given market purchasing power.
  static double fairMonthlyPriceUsd(double affordabilityIndex) =>
      SimMath.round2(SimMath.clamp(affordabilityIndex, 0.15, 1.3) * 11.5);

  /// Computes one month of finite-market subscriber, revenue, and ad dynamics.
  static OttMarketTickResult computeMonthlyMarket(OttMarketTickInput i) {
    final drivers = <String>[];
    final capHH = i.addressableHouseholdsM.clamp(0.1, 1000.0);

    // 1. Value-for-money score (catalog + originals + localization + UX + reliability).
    final contentScore = SimMath.clamp(
      i.catalogAppeal * 0.45 +
          i.originalsStrength * 0.35 +
          i.catalogFreshness * 20.0,
      0.0,
      100.0,
    );
    final uxMult = 0.80 + (i.techLevel.clamp(1, 10) * 0.025) +
        (SimMath.clamp(i.reliability, 0.5, 0.999) - 0.88) * 1.4;
    final localMult = 0.58 + SimMath.clamp(i.localizationScore, 0.0, 1.0) * 0.52;
    final qualityAppeal = (contentScore / 100.0) * uxMult * localMult;

    // 2. Price sensitivity relative to market affordability and rivals.
    final fairPrice = fairMonthlyPriceUsd(i.affordabilityIndex);
    final priceRatio = SimMath.safeDiv(i.effectivePriceUsd, fairPrice, 1.0);
    // Realistic steep elasticity above 1.25x local norm (closes $99.99 pricing exploit!)
    final priceElasticity = priceRatio > 1.25
        ? SimMath.clamp(1.20 - (priceRatio - 1.25) * 0.85, 0.05, 1.75)
        : SimMath.clamp(1.38 - (priceRatio - 1.0) * 0.72, 0.25, 1.75);
    if (priceRatio > 1.30) {
      drivers.add('High pricing (${priceRatio.toStringAsFixed(1)}× local norm) slowed adds & lifted churn.');
    } else if (priceRatio < 0.78) {
      drivers.add('Aggressive local pricing attracted price-sensitive households.');
    }

    // 3. Marketing reach with log saturation.
    final mktSat = SimMath.saturate(i.marketingBudgetM, 4.0, 3.8);
    final mktLift = 0.35 + SimMath.clamp(mktSat * 0.14, 0.0, 1.25);

    // 4. Competitive share against rival platforms inside finite HH pool.
    final myPower = (qualityAppeal * priceElasticity * mktLift).clamp(0.02, 5.0);
    final rivalFairRatio = SimMath.safeDiv(i.rivalAvgPriceUsd, fairPrice, 1.0);
    final rivalPower = ((SimMath.clamp(i.rivalAvgAppeal, 10, 100) / 100.0) *
            SimMath.clamp(1.35 - (rivalFairRatio - 1.0) * 0.65, 0.35, 1.6))
        .clamp(0.05, 4.0);
    final competitiveShare = SimMath.clamp(myPower / (myPower + rivalPower * 2.2), 0.02, 0.68);

    // Unclaimed finite pool (no artificial positive floor once saturated!).
    final maxStackedSlots = capHH * 1.65;
    final usedSlots = i.currentPaidSubsM + i.totalRivalPaidSubsM;
    final headroom = (maxStackedSlots - usedSlots).clamp(0.0, maxStackedSlots);
    final platformMaxByPool = (maxStackedSlots - i.totalRivalPaidSubsM).clamp(0.0, capHH * 0.85);

    // Natural target share prevents unbounded explosive growth.
    final targetPaidSubs = (capHH * competitiveShare * 0.85).clamp(0.0, platformMaxByPool);
    final pullGap = (targetPaidSubs - i.currentPaidSubsM);
    var grossAdds = 0.0;
    if (pullGap > 0) {
      grossAdds = pullGap * (0.045 + 0.025 * mktLift).clamp(0.02, 0.11);
    } else {
      // Even mature/over-indexed services acquire a modest inflow of new triers.
      grossAdds = (headroom * 0.004 * competitiveShare * mktLift).clamp(0.0, capHH * 0.02);
    }

    // Add blockbuster / premiere spike, capped by finite addressable headroom.
    final eventAdds = i.eventSubBoostM.clamp(0.0, headroom * 0.35);
    if (eventAdds > 0.02) {
      grossAdds += eventAdds;
      drivers.add('New premiere/theatrical hit drove +${SimMath.formatMillions(eventAdds)} signups.');
    }

    // Password-sharing crackdown converts a slice of borrowers (but annoys users).
    var crackdownConverts = 0.0;
    if (i.crackdownActive && i.householdSharingRate > 0.06) {
      crackdownConverts = i.currentPaidSubsM * (i.householdSharingRate * 0.14);
      grossAdds += crackdownConverts;
      drivers.add('Sharing crackdown converted borrowers but elevated short-term churn.');
    }

    // Returning ex-subscribers driven by catalog freshness.
    final returning = i.currentPaidSubsM *
        (0.006 + i.catalogFreshness * 0.012) *
        (i.originalsStrength / 75.0).clamp(0.2, 1.5);

    // 5. Churn rate (never zero — real industry is 2.5% to 12% monthly).
    var churnRate = 0.052;
    churnRate += priceRatio > 1.35
        ? (priceRatio - 1.0) * 0.068
        : (priceRatio - 1.0) * 0.024;
    churnRate -= (i.satisfaction - 0.60) * 0.055;
    churnRate -= (i.catalogFreshness - 0.55) * 0.028;
    churnRate += (0.96 - SimMath.clamp(i.reliability, 0.5, 0.999)) * 0.30;
    churnRate += i.avgAdLoadMinPerHr * 0.0018;
    if (i.crackdownActive) churnRate += 0.022;
    if (i.reliability < 0.92) {
      drivers.add('Buffering/outages (${(i.reliability * 100).toStringAsFixed(1)}% uptime) pushed cancellations.');
    }
    if (i.catalogFreshness < 0.35) {
      drivers.add('Stale catalog caused subscriber fatigue and higher churn.');
    }
    churnRate = SimMath.clamp(churnRate, 0.022, 0.42);

    final churned = (i.currentPaidSubsM * churnRate).clamp(0.0, i.currentPaidSubsM);
    final nextPaid = (i.currentPaidSubsM + grossAdds + returning - churned)
        .clamp(0.0, platformMaxByPool);

    // 6. Free ad-supported users (FAST) — scales strongly in price-sensitive markets.
    var nextFree = i.currentFreeUsersM;
    if (i.hasFreeAdTier) {
      final freeTarget = (capHH * (1.15 - i.affordabilityIndex * 0.55) * competitiveShare * 0.9)
          .clamp(0.0, capHH * 0.65);
      nextFree = (i.currentFreeUsersM + (freeTarget - i.currentFreeUsersM) * 0.09)
          .clamp(0.0, capHH * 0.70);
    } else {
      nextFree = (i.currentFreeUsersM * 0.6).clamp(0.0, capHH * 0.70);
    }

    // 7. Tier upgrades & downgrades inside paid base.
    final upgrades = i.currentPaidSubsM *
        ((i.originalsStrength / 100.0) * 0.018 * (i.satisfaction > 0.7 ? 1.25 : 0.75));
    final downgrades = i.currentPaidSubsM *
        (i.hasAdSupportedPaidTier ? (0.012 + (priceRatio > 1.1 ? 0.016 : 0.0)) : 0.004);

    // 8. Watch hours, completion rate, ad impressions, and revenues.
    // Tuned to realistic streaming consumption (14–28 hrs/mo) & 50% ad fill rate.
    final avgMonthlyHoursPerSub = 14.0 +
        (contentScore / 100.0) * 14.0 +
        (i.techLevel * 0.5);
    final totalActiveUsersM = nextPaid + nextFree * 0.65;
    final watchHoursM = SimMath.round4(totalActiveUsersM * avgMonthlyHoursPerSub);

    final completionRate = SimMath.clamp(
      0.46 + (contentScore / 100.0) * 0.34 - (i.avgAdLoadMinPerHr * 0.012),
      0.28,
      0.92,
    );

    // Subscription revenue in $M (= millions of paid subs × USD price).
    final subRevenueM = SimMath.round4(nextPaid * i.effectivePriceUsd);

    // Ad revenue: realistic ~50% sell-through fill rate & ~1.2 ad slots/min.
    var adHoursM = nextFree * 0.65 * (avgMonthlyHoursPerSub * 0.55);
    if (i.hasAdSupportedPaidTier) {
      adHoursM += nextPaid * 0.32 * avgMonthlyHoursPerSub;
    }
    final adsPerHour = (i.avgAdLoadMinPerHr * 1.2 * 0.50).clamp(0.0, 10.0);
    final adImpressionsM = SimMath.round4(adHoursM * adsPerHour);
    final adRevenueM = SimMath.round4(adImpressionsM * i.adCpmUsd / 1000.0);

    final share = SimMath.clamp(
      SimMath.safeDiv(nextPaid, capHH, 0.0),
      0.0,
      1.0,
    );

    if (drivers.isEmpty) {
      drivers.add(nextPaid >= i.currentPaidSubsM
          ? 'Balanced catalog appeal and stable retention supported steady growth.'
          : 'Competitive pressure trimmed net additions this month.');
    }

    return OttMarketTickResult(
      nextPaidSubsM: SimMath.round4(nextPaid),
      nextFreeUsersM: SimMath.round4(nextFree),
      grossAddsM: SimMath.round4(grossAdds),
      returningAddsM: SimMath.round4(returning),
      churnedM: SimMath.round4(churned),
      upgradesM: SimMath.round4(upgrades),
      downgradesM: SimMath.round4(downgrades),
      churnRateMonthly: SimMath.round4(churnRate),
      subRevenueM: subRevenueM,
      adRevenueM: adRevenueM,
      adImpressionsM: adImpressionsM,
      watchHoursM: watchHoursM,
      completionRate: SimMath.round4(completionRate),
      marketShare: SimMath.round4(share),
      drivers: drivers,
    );
  }

  /// Customer acquisition cost in USD given monthly marketing ($M) and gross adds (M).
  static double cacUsd(double marketingSpendM, double grossAddsM) {
    if (grossAddsM <= 0.001) return marketingSpendM > 0 ? 999.0 : 0.0;
    return SimMath.round2(SimMath.clamp(marketingSpendM / grossAddsM, 0.0, 999.0));
  }

  /// Customer lifetime value in USD using realistic streaming margin (~42% default).
  static double ltvUsd(double arpuUsd, double monthlyChurnRate, {double grossMargin = 0.42}) {
    final ch = SimMath.clamp(monthlyChurnRate, 0.015, 0.40);
    return SimMath.round2(SimMath.clamp((arpuUsd * grossMargin) / ch, 0.0, 5000.0));
  }

  /// Episode-by-episode retention curve given quality, writers' room, and release strategy.
  static double episodeRetentionRatio({
    required int episodeIndex, // 0-based
    required double seasonQuality,
    required double writersRoomSkill,
    required bool isBinge,
  }) {
    if (episodeIndex <= 0) return 1.0;
    final dropPerEp = SimMath.clamp(
      0.11 - (seasonQuality / 100.0) * 0.055 - (writersRoomSkill / 100.0) * 0.025 + (isBinge ? 0.015 : 0.0),
      0.018,
      0.14,
    );
    return SimMath.clamp(SimMath.powSafe(1.0 - dropPerEp, episodeIndex), 0.18, 1.0);
  }
}
