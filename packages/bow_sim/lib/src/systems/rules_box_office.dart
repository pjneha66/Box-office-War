/// Pure capacity-constrained box-office mathematics.
///
/// Replaces the legacy `opening * decay^weeksOut` black box with real seat
/// capacity, shows/screen, ticket price, occupancy, advance bookings, WOM,
/// competition, regional preferences, PLF demand, release window effects, and
/// dynamic screen expansion / contraction.
library;

import '../core/math_utils.dart';
import '../models/enums.dart';

class DailyMarketDemandInput {
  const DailyMarketDemandInput({
    required this.screens,
    required this.plfScreens,
    required this.showsPerScreen,
    required this.seatsPerShow,
    required this.ticketPriceUsd,
    required this.plfPremiumMult,
    required this.dayOfWeekWeight,
    required this.seasonIndex,
    required this.holidayBoost,
    required this.genreMarketWeight,
    required this.genreTrend,
    required this.languageFit, // 1.0 native, 0.78 dubbed, 0.50 subtitled
    required this.starPowerSum,
    required this.marketingAwareness, // 0..1
    required this.audienceInterest, // 0..1
    required this.socialSentiment, // 0..1
    required this.advanceBookingsBoost, // 0..0.4
    required this.criticScore, // 0..100
    required this.audienceScore, // 0..100
    required this.wordOfMouth, // 0..1
    required this.daysOut,
    required this.competitionFactor, // 0.25..1.05
    required this.macroDemandMult, // 0.55..1.25
    required this.piracyLevel, // 0..60
    required this.franchiseMult, // 0.62..1.65
    required this.releaseStrategy,
    required this.theatricalWindowDays,
    required this.noise, // ~0.92..1.08
    required this.ratingOpenMult,
    required this.studioShare,
    this.cameraPlfAppeal = 1.0,
    this.marketDailySeatCap = 0.0,
  });

  final int screens;
  final int plfScreens;
  final int showsPerScreen;
  final int seatsPerShow;
  final double ticketPriceUsd;
  final double plfPremiumMult;
  final double dayOfWeekWeight;
  final double seasonIndex;
  final double holidayBoost;
  final double genreMarketWeight;
  final double genreTrend;
  final double languageFit;
  final double starPowerSum;
  final double marketingAwareness;
  final double audienceInterest;
  final double socialSentiment;
  final double advanceBookingsBoost;
  final double criticScore;
  final double audienceScore;
  final double wordOfMouth;
  final int daysOut;
  final double competitionFactor;
  final double macroDemandMult;
  final double piracyLevel;
  final double franchiseMult;
  final ReleaseStrategy releaseStrategy;
  final int theatricalWindowDays;
  final double noise;
  final double ratingOpenMult;
  final double studioShare;
  final double cameraPlfAppeal;
  final double marketDailySeatCap;
}

class DailyBoxOfficeResult {
  const DailyBoxOfficeResult({
    required this.grossM,
    required this.ticketsSoldM,
    required this.occupancy,
    required this.studioRentalM,
    required this.exhibitionIncomeM,
    required this.plfShareOfGross,
  });

  final double grossM;
  final double ticketsSoldM;
  final double occupancy; // 0..0.98
  final double studioRentalM;
  final double exhibitionIncomeM;
  final double plfShareOfGross;
}

class BoxOfficeRules {
  BoxOfficeRules._();

  /// Computes pure daily occupancy and revenue constrained by physical seats.
  static DailyBoxOfficeResult computeDaily(DailyMarketDemandInput i) {
    if (i.screens <= 0 || i.showsPerScreen <= 0 || i.seatsPerShow <= 0) {
      return const DailyBoxOfficeResult(
        grossM: 0,
        ticketsSoldM: 0,
        occupancy: 0,
        studioRentalM: 0,
        exhibitionIncomeM: 0,
        plfShareOfGross: 0,
      );
    }

    // Effective physical seat supply for this day.
    final stdScreens = (i.screens - i.plfScreens).clamp(0, i.screens);
    final plf = i.plfScreens.clamp(0, i.screens);
    var seatCapacity = i.screens.toDouble() * i.showsPerScreen * i.seatsPerShow;
    if (i.marketDailySeatCap > 0 && seatCapacity > i.marketDailySeatCap) {
      seatCapacity = i.marketDailySeatCap;
    }

    // Star power with smooth saturation (preserves GameRules spirit).
    final starMult = 1.0 + 0.065 * SimMath.saturate(i.starPowerSum, 6.0, 5.0);

    // Awareness + interest + advance booking drive opening occupancy.
    final buzzBase = 0.22 +
        SimMath.clamp(i.marketingAwareness, 0, 1) * 0.44 +
        SimMath.clamp(i.audienceInterest, 0, 1) * 0.30 +
        (SimMath.clamp(i.socialSentiment, 0, 1) - 0.5) * 0.24;

    // Word-of-mouth governs holdover decay rate per week.
    final criticNorm = SimMath.clamp(i.criticScore, 0, 100) / 100.0;
    final audNorm = SimMath.clamp(i.audienceScore, 0, 100) / 100.0;
    final womEffective = SimMath.clamp(
      i.wordOfMouth * 0.5 + audNorm * 0.35 + criticNorm * 0.15,
      0.10,
      0.98,
    );

    final weeksOut = i.daysOut / 7.0;
    // Better WOM keeps decay gentle; weak WOM causes brutal 60-70% drops.
    // Tuned for realistic 2.4x–3.6x Hollywood theatrical legs on crowd-pleasers.
    final weeklyRetention = SimMath.clamp(0.36 + womEffective * 0.44, 0.28, 0.84);
    final decayMult = SimMath.powSafe(weeklyRetention, weeksOut);

    // Release window consequence: Day-and-date & short window depress theatrical legs.
    var windowPenalty = 1.0;
    if (i.releaseStrategy == ReleaseStrategy.dayAndDate) {
      windowPenalty = weeksOut < 1 ? 0.86 : 0.68;
    } else if (i.theatricalWindowDays < 30 && weeksOut > 2) {
      windowPenalty = 0.76;
    } else if (i.theatricalWindowDays >= 60 && weeksOut >= 1) {
      windowPenalty = 1.04;
    }

    // Opening-day front-loading from advance ticket sales.
    final advanceLift =
        i.daysOut <= 2 ? 1.0 + SimMath.clamp(i.advanceBookingsBoost, 0, 0.45) : 1.0;

    // Piracy bites harder as the run drags on and during short windows.
    final piracyDrag = 1.0 -
        SimMath.clamp(i.piracyLevel, 0, 60) / 100.0 *
            (i.releaseStrategy == ReleaseStrategy.dayAndDate ? 0.28 : 0.14);

    // Normalize daily weight around an average day (1/7 ≈ 0.143 -> 1.0).
    final dayNorm = SimMath.clamp(i.dayOfWeekWeight / 0.143, 0.45, 2.0);

    final rawOccupancy = 0.28 *
        buzzBase *
        starMult *
        SimMath.clamp(i.genreMarketWeight, 0.4, 1.7) *
        SimMath.clamp(i.genreTrend, 0.65, 1.45) *
        SimMath.clamp(i.languageFit, 0.35, 1.15) *
        SimMath.clamp(i.seasonIndex, 0.65, 1.50) *
        SimMath.clamp(i.holidayBoost, 0.9, 1.5) *
        SimMath.clamp(i.competitionFactor, 0.22, 1.08) *
        SimMath.clamp(i.macroDemandMult, 0.5, 1.3) *
        SimMath.clamp(i.franchiseMult, 0.6, 1.7) *
        SimMath.clamp(i.ratingOpenMult, 0.4, 1.15) *
        dayNorm *
        decayMult *
        windowPenalty *
        advanceLift *
        piracyDrag *
        SimMath.clamp(i.noise, 0.80, 1.22);

    // Hard physical constraint: occupancy cannot exceed 98% of seats.
    final occupancy = SimMath.clamp(rawOccupancy, 0.0, 0.98);
    final ticketsSold = seatCapacity * occupancy;

    // PLF screens attract slightly higher fill & premium ticket price.
    final plfRatio = i.screens > 0 ? plf / i.screens : 0.0;
    final plfAppealBoost = SimMath.clamp(i.cameraPlfAppeal, 0.9, 1.6);
    final effectivePlfPrice =
        i.ticketPriceUsd * SimMath.clamp(i.plfPremiumMult, 1.0, 2.1);
    final weightedTicket = i.ticketPriceUsd * (1.0 - plfRatio) +
        effectivePlfPrice * plfRatio * (0.9 + 0.15 * plfAppealBoost);

    final grossDollars = ticketsSold * weightedTicket;
    final grossM = SimMath.round4(grossDollars / 1000000.0);

    final share = SimMath.clamp(i.studioShare, 0.15, 0.72);
    // Sliding scale: blockbuster opening weeks retain slightly higher share.
    final weekShareAdj = weeksOut < 1 ? 0.04 : (weeksOut >= 4 ? -0.04 : 0.0);
    final effShare = SimMath.clamp(share + weekShareAdj, 0.18, 0.72);
    final studioRentalM = SimMath.round4(grossM * effShare);
    final exhibitionM = SimMath.round4(grossM - studioRentalM);

    final stdGross = stdScreens * i.showsPerScreen * i.seatsPerShow * occupancy * i.ticketPriceUsd;
    final plfGross = plf * i.showsPerScreen * i.seatsPerShow * occupancy * effectivePlfPrice;
    final plfShare = (stdGross + plfGross) > 0 ? plfGross / (stdGross + plfGross) : 0.0;

    return DailyBoxOfficeResult(
      grossM: grossM,
      ticketsSoldM: SimMath.round4(ticketsSold / 1000000.0),
      occupancy: SimMath.round4(occupancy),
      studioRentalM: studioRentalM,
      exhibitionIncomeM: exhibitionM,
      plfShareOfGross: SimMath.round4(plfShare),
    );
  }

  /// Dynamic screen allocation after each week: hits expand, flops contract!
  static int adjustScreens({
    required int currentScreens,
    required int marketMaxScreens,
    required double avgOccupancy,
    required int daysOut,
    required ReleaseStrategy strategy,
  }) {
    if (currentScreens <= 0) return 0;
    final cap = (marketMaxScreens * 0.15).round().clamp(1, marketMaxScreens);
    var next = currentScreens.toDouble();

    if (daysOut <= 10 && strategy != ReleaseStrategy.limited) {
      // Honor real exhibitors' minimum 2-week booking commitment before slashing screens!
      if (avgOccupancy >= 0.38) {
        return (currentScreens * 1.08).round().clamp(currentScreens, cap);
      }
      return currentScreens;
    }
    if (strategy == ReleaseStrategy.platformRollout && daysOut <= 28) {
      if (avgOccupancy >= 0.30) {
        next *= 1.65;
      } else if (avgOccupancy >= 0.18) {
        next *= 1.25;
      } else {
        next *= 0.80;
      }
    } else if (avgOccupancy >= 0.42 && daysOut <= 35) {
      next *= 1.12; // Demand pulls extra auditoriums!
    } else if (avgOccupancy >= 0.28) {
      next *= 1.00; // Hold flat
    } else if (avgOccupancy >= 0.15) {
      next *= 0.82;
    } else if (avgOccupancy >= 0.07) {
      next *= 0.62;
    } else {
      next *= 0.38; // Theatre chains pull underperformers fast
    }

    final result = next.round().clamp(0, cap);
    return result < 8 ? 0 : result;
  }

  /// Smooth diminishing-returns curve for marketing spend in $M.
  static double marketingEfficiency(double spendM, double budgetM) {
    final s = SimMath.saturate(spendM, 42.0, 18.0);
    final rec = (budgetM * 0.65).clamp(2.0, 160.0);
    return SimMath.clamp(SimMath.powSafe((s < 0.5 ? 0.5 : s) / rec, 0.42), 0.35, 1.55);
  }

  /// Competition share against rival films currently active in the SAME market.
  static double competitionFactor(double selfWeight, List<double> rivalWeights) {
    if (rivalWeights.isEmpty) return 1.04;
    final wSelf = SimMath.powSafe(selfWeight < 1.0 ? 1.0 : selfWeight, 0.72);
    var sum = wSelf;
    for (final r in rivalWeights) {
      if (r <= 0.1) continue;
      sum += SimMath.powSafe(r, 0.72);
    }
    final share = SimMath.safeDiv(wSelf, sum, 1.0);
    final crowd = rivalWeights.length <= 2
        ? 1.02
        : (rivalWeights.length <= 5 ? 0.94 : 0.88);
    // Floor at 0.50: a strong tentpole still draws its core audience in a busy market.
    return SimMath.clamp(SimMath.powSafe(share, 0.28) * crowd, 0.50, 1.05);
  }

  /// Weekend drop percentage between previous and current weekend.
  static double weekendDropPct(double prevWeekendM, double currWeekendM) {
    if (prevWeekendM <= 0.01) return 0.0;
    return SimMath.round1(((prevWeekendM - currWeekendM) / prevWeekendM) * 100.0);
  }

  /// Worldwide breakeven heuristic given average studio blended share.
  static double breakevenWorldwideM(double totalCostM, {double blendedShare = 0.45}) {
    final s = SimMath.clamp(blendedShare, 0.22, 0.65);
    return SimMath.round2(totalCostM / s);
  }
}
