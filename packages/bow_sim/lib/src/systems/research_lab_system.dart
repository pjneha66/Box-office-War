/// v61 Content Research Lab (Business Intelligence).
///
/// Helps players and assistants evaluate prospective movies, series, and games
/// using ONLY publicly observable market data, comps, clash density, cast pull,
/// and live social trends — strictly NO hidden future RNG or rivals' secrets.
library;

import '../core/math_utils.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../models/enums.dart';
import '../models/world_state.dart';
import 'box_office_system.dart';
import 'social_trends_system.dart';

class ResearchReport {
  const ResearchReport({
    required this.title,
    required this.genreId,
    required this.marketId,
    required this.regionalDemandIndex,
    required this.genreTrendIndex,
    required this.clashCount,
    required this.benchmarkBudgetM,
    required this.castPullScore,
    required this.socialHeatLift,
    required this.estimatedReachM,
    required this.baseRevenueM,
    required this.downsideRevenueM,
    required this.upsideRevenueM,
    required this.breakEvenGrossM,
    required this.comparableTitles,
    required this.verdict,
  });

  final String title;
  final String genreId;
  final String marketId;
  final double regionalDemandIndex;
  final double genreTrendIndex;
  final int clashCount;
  final double benchmarkBudgetM;
  final double castPullScore;
  final double socialHeatLift;
  final double estimatedReachM;
  final double baseRevenueM;
  final double downsideRevenueM;
  final double upsideRevenueM;
  final double breakEvenGrossM;
  final List<String> comparableTitles;
  final String verdict;
}

class ResearchLabSystem {
  ResearchLabSystem._();

  static ResearchReport analyzeMovieConcept(
    WorldState state, {
    required String title,
    required String genreId,
    required String marketId,
    required MovieScale scale,
    required double budgetM,
    List<int> castIds = const [],
    int plannedReleaseDay = 0,
    int movieIdForTrend = 0,
  }) {
    final mDef = MarketsData.byId(marketId);
    final sDef = ContentData.scaleDef(scale);
    final demand = SimMath.round2(mDef.genreWeights[genreId] ?? 1.0);
    final trend = SimMath.round2(state.economy.genreTrends[genreId] ?? 1.0);
    final releaseDay = plannedReleaseDay > 0 ? plannedReleaseDay : state.calendar.dayIndex + 90;
    final clashes = BoxOfficeSystem.analyzeReleaseClashes(
      state,
      releaseDay: releaseDay,
      targetMarkets: [marketId],
    );
    var castPull = 0.0;
    for (final tid in castIds) {
      final t = state.talentById(tid);
      if (t != null) castPull += t.starPower;
    }
    castPull = SimMath.round1(SimMath.clamp(castPull, 0, 180));
    final socialLift = movieIdForTrend > 0
        ? SocialTrendsSystem.awarenessLiftForEntity(state, 'movie', movieIdForTrend)
        : 0.0;

    final comps = state.movies
        .where((m) => m.phase == ProductionPhase.released && m.genreId == genreId && m.worldwideGrossM > 0.5)
        .toList()
      ..sort((a, b) => b.worldwideGrossM.compareTo(a.worldwideGrossM));
    final compAvg = comps.isEmpty
        ? sDef.defaultBudget * 2.1
        : comps.take(5).fold(0.0, (s, m) => s + m.worldwideGrossM) / comps.take(5).length;

    final clashPenalty = SimMath.clamp(1.0 - clashes.length * 0.07, 0.65, 1.0);
    final mult = demand * trend * clashPenalty * (0.85 + castPull / 220.0) * (1.0 + socialLift);
    final baseRev = SimMath.round2((compAvg * 0.45 + budgetM * 2.0 * 0.55) * mult);
    final downside = SimMath.round2(baseRev * 0.52);
    final upside = SimMath.round2(baseRev * 1.65);
    final breakEven = SimMath.round2(budgetM * 2.45);
    final reachM = SimMath.round2(baseRev / SimMath.max(4.0, mDef.avgTicketUsd));

    final verdict = downside >= breakEven
        ? 'High-confidence greenlight'
        : (baseRev >= breakEven * 1.15
            ? 'Viable with disciplined marketing'
            : (baseRev >= breakEven * 0.85 ? 'Tight margin — watch release clashes' : 'High downside risk'));

    return ResearchReport(
      title: title,
      genreId: genreId,
      marketId: marketId,
      regionalDemandIndex: demand,
      genreTrendIndex: trend,
      clashCount: clashes.length,
      benchmarkBudgetM: SimMath.round2(sDef.defaultBudget),
      castPullScore: castPull,
      socialHeatLift: socialLift,
      estimatedReachM: reachM,
      baseRevenueM: baseRev,
      downsideRevenueM: downside,
      upsideRevenueM: upside,
      breakEvenGrossM: breakEven,
      comparableTitles: comps.take(4).map((m) => '${m.title} (${SimMath.formatMoney(m.worldwideGrossM)})').toList(),
      verdict: verdict,
    );
  }
}
