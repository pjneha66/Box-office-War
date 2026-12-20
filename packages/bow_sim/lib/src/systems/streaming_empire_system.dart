/// Box Office War v70.0.0 — Streaming Empire System (v63–v70).
///
/// Unified, deterministic, offline, ledger-backed simulation engine powering:
/// - v63: Per-platform P&L (cash flow vs accounting profit), amortization,
///        runway, break-even subs, 12-month forecast & 6-tier lifecycle stages
/// - v64: Normalized non-double-counted title-level attribution & charts
/// - v65: 12-format streaming content studio & profitability-based series renewal
/// - v66: Global Streaming Wars monthly leaderboard & insolvent rival closures
/// - v67: Dynamic 8-segment customer-choice subscription plan economy & TVOD/EST
/// - v68: Ad inventory, fill rate, CPM & Sponsorship contracts
/// - v69: Assistant 3.0 3-alternative strategic comparison & natural directives
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/markets_data.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/v62_models.dart';
import '../models/v70_models.dart';
import '../models/world_state.dart';
import 'assistant_intelligence.dart';
import 'assistant_system.dart';
import 'rights_system.dart';

class SeriesRenewalEvaluation {
  const SeriesRenewalEvaluation({
    required this.shouldRenew,
    required this.score,
    required this.expectedSeasonCostM,
    required this.expectedSubValueM,
    required this.retention,
    required this.talentAvailable,
    required this.reason,
  });

  final bool shouldRenew;
  final double score; // 0..100
  final double expectedSeasonCostM;
  final double expectedSubValueM;
  final double retention;
  final bool talentAvailable;
  final String reason;
}

class StreamingEmpireSystem {
  StreamingEmpireSystem._();

  /// Unified 12-format streaming catalog options for the v65 Content Studio.
  static const List<({String id, String label, String kind, String seriesFormatId, String genreId})>
      allContentFormats = [
    (id: 'original_movie', label: 'Original Movie', kind: 'movie', seriesFormatId: '', genreId: 'thriller'),
    (id: 'limited_series', label: 'Limited Series', kind: 'series', seriesFormatId: 'limited', genreId: 'drama'),
    (id: 'multi_season', label: 'Multi-Season Series', kind: 'series', seriesFormatId: 'multi_season', genreId: 'drama'),
    (id: 'anthology', label: 'Anthology Series', kind: 'series', seriesFormatId: 'anthology', genreId: 'scifi'),
    (id: 'documentary', label: 'Documentary Film', kind: 'movie', seriesFormatId: '', genreId: 'documentary'),
    (id: 'docuseries', label: 'Docuseries', kind: 'series', seriesFormatId: 'docuseries', genreId: 'documentary'),
    (id: 'reality', label: 'Reality Show', kind: 'series', seriesFormatId: 'reality', genreId: 'comedy'),
    (id: 'animated_series', label: 'Animated Series', kind: 'series', seriesFormatId: 'animation', genreId: 'animation'),
    (id: 'children', label: "Children's Programming", kind: 'series', seriesFormatId: 'animation', genreId: 'family'),
    (id: 'standup', label: 'Stand-Up Special', kind: 'movie', seriesFormatId: '', genreId: 'comedy'),
    (id: 'regional', label: 'Regional Production', kind: 'movie', seriesFormatId: '', genreId: 'action'),
    (id: 'live_ent', label: 'Live Entertainment', kind: 'live', seriesFormatId: '', genreId: 'music'),
  ];

  // ── V63: Lifecycle Stage, Amortization & Per-Platform Accounting ─────────

  static OttLifecycleStage computeLifecycleStage(
    OttPlatform p, {
    required double monthlyRevM,
    required double monthlyProfitM,
  }) {
    final subs = p.totalPaidSubscribersM;
    final markets = p.territories.values.where((t) => t.launched).length;
    if (subs >= 120.0 && monthlyRevM >= 900.0 && monthlyProfitM > 0 && markets >= 8) {
      return OttLifecycleStage.entertainmentGiant;
    }
    if (subs >= 50.0 && monthlyRevM >= 350.0 && markets >= 5) {
      return OttLifecycleStage.globalLeader;
    }
    if (subs >= 18.0 && markets >= 3) {
      return OttLifecycleStage.establishedPlatform;
    }
    if (subs >= 6.0 && markets >= 2) {
      return OttLifecycleStage.emergingPlatform;
    }
    if (subs >= 1.5 || markets >= 2) {
      return OttLifecycleStage.regionalChallenger;
    }
    return OttLifecycleStage.startup;
  }

  /// Tracks genuine per-platform content amortization (24-month straight-line
  /// over owned/licensed catalog titles) and records cash flow vs accounting profit.
  static V70PlatformAccounting recordPlatformAccounting(
    WorldState state,
    OttPlatform p, {
    required String monthLabel,
    required double subRevM,
    required double adRevM,
    required double transactionalRevM,
    required double sponsorshipRevM,
    required double liveEventRevM,
    required double bandwidthM,
    required double techM,
    required double marketingM,
    required double operationsM,
    required double effectiveFillRate,
    required double avgAdCpmUsd,
  }) {
    final catalog = RightsSystem.activeCatalogForPlatform(state, p.id);
    // Straight-line amortization: 1/24 of active catalog production/acq cost per month.
    var amortizedM = 0.0;
    for (final t in catalog) {
      final base = t.productionOrAcqCostM > 0 ? t.productionOrAcqCostM : t.catalogValueM * 0.45;
      final monthly = SimMath.round4(base / 24.0);
      amortizedM += monthly;
      t.amortizedCostM = SimMath.round2(t.amortizedCostM + monthly);
    }
    amortizedM = SimMath.round2(amortizedM);

    // Real cash spent on this platform's licensed/commissioned content this month.
    final key = '${p.id}';
    final cashContentOutM = SimMath.round2(state.v70.monthlyContentCashOutByPlatform[key] ?? 0.0);
    state.v70.monthlyContentCashOutByPlatform[key] = 0.0;

    final totalRevM = SimMath.round2(
        subRevM + adRevM + transactionalRevM + sponsorshipRevM + liveEventRevM);
    final opexExContentM = SimMath.round2(bandwidthM + techM + marketingM + operationsM);
    final cashFlowM = SimMath.round2(totalRevM - opexExContentM - cashContentOutM);
    final accountingProfitM = SimMath.round2(totalRevM - opexExContentM - amortizedM);

    final prev = state.v70.accountingFor(p.id);
    final unprofMonths = accountingProfitM < 0 ? (prev?.unprofitableMonths ?? 0) + 1 : 0;

    final owner = state.companyById(p.ownerCompanyId);
    final ownerCash = owner?.cashM ?? 0.0;
    final runway = cashFlowM >= 0
        ? 99.0
        : SimMath.round1(SimMath.clamp(ownerCash / cashFlowM.abs(), 0.0, 99.0));

    final arpu = p.totalPaidSubscribersM > 0.01
        ? (totalRevM / p.totalPaidSubscribersM)
        : (p.weightedAvgPaidPriceUsd > 0 ? p.weightedAvgPaidPriceUsd : 9.99);
    final fixedCostsM = opexExContentM + amortizedM;
    final breakEvenSubsM = arpu > 0.25 ? SimMath.round2(fixedCostsM / arpu) : 0.0;

    // 12-month forward cash-flow projection from current run-rate & churn trend.
    final forecast12 = <double>[];
    var projRev = totalRevM;
    final growthBias = SimMath.clamp(0.03 - (p.currentChurnRateMonthly - 0.05) * 0.4, -0.05, 0.05);
    for (var m = 0; m < 12; m++) {
      projRev = projRev * (1.0 + growthBias);
      forecast12.add(SimMath.round2(projRev - opexExContentM - amortizedM * 0.85));
    }

    final stage = computeLifecycleStage(
      p,
      monthlyRevM: totalRevM,
      monthlyProfitM: accountingProfitM,
    );

    final acc = V70PlatformAccounting(
      platformId: p.id,
      monthLabel: monthLabel,
      subRevM: SimMath.round2(subRevM),
      adRevM: SimMath.round2(adRevM),
      transactionalRevM: SimMath.round2(transactionalRevM),
      sponsorshipRevM: SimMath.round2(sponsorshipRevM),
      liveEventRevM: SimMath.round2(liveEventRevM),
      cashContentOutM: cashContentOutM,
      amortizedContentM: amortizedM,
      bandwidthM: SimMath.round2(bandwidthM),
      techM: SimMath.round2(techM),
      marketingM: SimMath.round2(marketingM),
      operationsM: SimMath.round2(operationsM),
      cashFlowM: cashFlowM,
      accountingProfitM: accountingProfitM,
      runwayMonths: runway,
      breakEvenSubsM: breakEvenSubsM,
      lifecycleStage: stage.id,
      unprofitableMonths: unprofMonths,
      effectiveFillRate: SimMath.round2(effectiveFillRate),
      avgAdCpmUsd: SimMath.round2(avgAdCpmUsd),
      forecastCashflow12M: forecast12,
    );
    state.v70.accountingByPlatform[key] = acc;
    return acc;
  }

  /// Tracks direct cash outlay attributable to a specific platform (fixes multi-platform mixup).
  static void recordPlatformContentCashOut(WorldState state, int platformId, double amountM) {
    if (amountM <= 0 || platformId <= 0) return;
    final k = '$platformId';
    state.v70.monthlyContentCashOutByPlatform[k] =
        SimMath.round2((state.v70.monthlyContentCashOutByPlatform[k] ?? 0.0) + amountM);
  }

  // ── V64: Non-Double-Counted Title Attribution & Charts ───────────────────

  /// Distributes actual monthly gross subscriber additions & retained subscribers
  /// proportionally across active catalog titles so sum(title) <= actual platform total.
  static void reconcileMonthlyTitleAttribution(
    WorldState state,
    OttPlatform p, {
    required double actualGrossAddsM,
    required double actualRetainedSubsM,
  }) {
    final catalog = RightsSystem.activeCatalogForPlatform(state, p.id);
    if (catalog.isEmpty) return;
    final weights = catalog.map((t) {
      final recency = (state.calendar.dayIndex - (t.premiereDayActual > 0 ? t.premiereDayActual : t.releaseDay)).clamp(0, 730);
      final boost = recency < 30 ? 2.4 : (recency < 90 ? 1.4 : 0.75);
      return (t.monthlyViewsM * 0.6 + t.audienceDemand * 0.04 + (t.isOriginal ? 1.2 : 0.4)) * boost;
    }).toList();
    final sumW = weights.fold(0.0, (s, w) => s + w);
    if (sumW <= 0.0001) return;
    for (var i = 0; i < catalog.length; i++) {
      final share = weights[i] / sumW;
      catalog[i].estimatedSubsAcquiredM =
          SimMath.round4(catalog[i].estimatedSubsAcquiredM + actualGrossAddsM * share);
      catalog[i].estimatedSubsRetainedM =
          SimMath.round4(catalog[i].estimatedSubsRetainedM + actualRetainedSubsM * share);
    }
  }

  static bool isSeriesTitle(ContentTitle t) =>
      t.contentType == ContentType.webSeries ||
      t.contentType == ContentType.tvShow ||
      t.contentType == ContentType.reality ||
      t.contentType == ContentType.animation ||
      t.contentType == ContentType.anime;

  static double titleProfitM(ContentTitle t) => SimMath.round2(
      t.estimatedSubRevAttributionM + t.estimatedAdContributionM + t.licensingIncomeM - t.productionOrAcqCostM - t.marketingSpendM);

  static List<ContentTitle> dailyTop10Movies(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId)
          .where((t) => !isSeriesTitle(t))
          .toList()
        ..sort((a, b) => b.dailyViewsM.compareTo(a.dailyViewsM));

  static List<ContentTitle> dailyTop10Series(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId)
          .where(isSeriesTitle)
          .toList()
        ..sort((a, b) => b.dailyViewsM.compareTo(a.dailyViewsM));

  static List<ContentTitle> weeklyChart(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId).toList()
        ..sort((a, b) => b.weeklyViewsM.compareTo(a.weeklyViewsM));

  static List<ContentTitle> allTimeMostWatched(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId).toList()
        ..sort((a, b) => b.totalWatchHoursM.compareTo(a.totalWatchHoursM));

  static List<ContentTitle> topOriginals(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId)
          .where((t) => t.isOriginal)
          .toList()
        ..sort((a, b) => b.totalViewsM.compareTo(a.totalViewsM));

  static List<ContentTitle> mostProfitableLicensed(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId)
          .where((t) => !t.isOriginal)
          .toList()
        ..sort((a, b) => titleProfitM(b).compareTo(titleProfitM(a)));

  static List<ContentTitle> underperformingTitles(WorldState state, int platformId) =>
      RightsSystem.activeCatalogForPlatform(state, platformId)
          .where((t) => t.productionOrAcqCostM > 1.0 && titleProfitM(t) < -t.productionOrAcqCostM * 0.25)
          .toList()
        ..sort((a, b) => titleProfitM(a).compareTo(titleProfitM(b)));

  // ── V65: Profitability-Driven Series Renewal Evaluator ───────────────────

  static SeriesRenewalEvaluation evaluateSeriesRenewal(WorldState state, int seriesId) {
    final s = state.seriesById(seriesId);
    if (s == null || s.currentSeason == null) {
      return const SeriesRenewalEvaluation(
        shouldRenew: false,
        score: 0,
        expectedSeasonCostM: 0,
        expectedSubValueM: 0,
        retention: 0,
        talentAvailable: false,
        reason: 'Series or season record missing.',
      );
    }
    final sn = s.currentSeason!;
    final estCost = SimMath.round2(sn.totalBudgetM * 1.08);
    final plat = state.platformById(s.targetPlatformId);
    final arpu = (plat?.currentArpuUsd ?? 9.5).clamp(2.0, 28.0);
    // Estimate realistic incremental retention value from season completion & audience.
    final ret = sn.seasonRetention.clamp(0.1, 1.0);
    final effViewsM = sn.totalViewsM > 0
        ? sn.totalViewsM
        : sn.episodes.fold(0.0, (a, e) => a + e.viewsM);
    final retainedSubsM = (effViewsM / (sn.episodeCount > 0 ? sn.episodeCount : 6)) * 0.35 * ret;
    final expectedSubValueM = SimMath.round2(retainedSubsM * arpu * 10.0);
    final showrunner = sn.showrunnerId > 0 ? state.talentById(sn.showrunnerId) : null;
    final talentOk = showrunner == null || (!showrunner.retired && showrunner.injuryDaysLeft <= 0);
    final roiRatio = estCost > 0.1 ? expectedSubValueM / estCost : 0.0;
    final score = SimMath.round1(SimMath.clamp(
      ret * 38.0 + SimMath.clamp(roiRatio, 0.0, 2.0) * 24.0 + (sn.quality / 100.0) * 18.0 + (talentOk ? 10.0 : -18.0),
      0.0,
      100.0,
    ));
    final shouldRenew = talentOk && ret >= 0.48 && expectedSubValueM >= estCost * 0.72 && score >= 52.0;
    final reason = !talentOk
        ? 'Key showrunner unavailable.'
        : (ret < 0.48
            ? 'Season retention too weak (${(ret * 100).round()}%).'
            : (expectedSubValueM < estCost * 0.72
                ? 'Projected sub value (${SimMath.formatMoney(expectedSubValueM)}) does not cover renewal cost (${SimMath.formatMoney(estCost)}).'
                : 'Positive retention (${(ret * 100).round()}%) and expected value ${SimMath.formatMoney(expectedSubValueM)} vs cost ${SimMath.formatMoney(estCost)}.'));
    return SeriesRenewalEvaluation(
      shouldRenew: shouldRenew,
      score: score,
      expectedSeasonCostM: estCost,
      expectedSubValueM: expectedSubValueM,
      retention: ret,
      talentAvailable: talentOk,
      reason: reason,
    );
  }

  // ── V66: Global Streaming Wars Leaderboard & Insolvent Rival Closures ────

  static List<V70LeaderboardEntry> refreshLeaderboard(WorldState state) {
    final entries = <V70LeaderboardEntry>[];
    final active = state.platforms.where((p) => p.active).toList();
    final totalSubs = active.fold(0.0, (s, p) => s + p.totalPaidSubscribersM);
    for (final p in active) {
      final acc = state.v70.accountingFor(p.id);
      final origCount = RightsSystem.activeCatalogForPlatform(state, p.id).where((t) => t.isOriginal).length;
      final share = totalSubs > 0.01 ? SimMath.round4(p.totalPaidSubscribersM / totalSubs) : 0.0;
      entries.add(V70LeaderboardEntry(
        platformId: p.id,
        name: p.name,
        ownerCompanyId: p.ownerCompanyId,
        isPlayer: p.ownerCompanyId == state.playerCompanyId,
        rank: 1,
        paidSubsM: p.totalPaidSubscribersM,
        monthlyRevM: acc?.totalRevenueM ?? SimMath.round2(p.currentSubRevenueMonthlyM + p.currentAdRevenueMonthlyM),
        monthlyProfitM: acc?.accountingProfitM ?? p.currentOperatingProfitMonthlyM,
        marketShare: share,
        originalsCount: origCount,
        lifecycleStage: acc?.lifecycleStage ?? computeLifecycleStage(
          p,
          monthlyRevM: p.currentSubRevenueMonthlyM + p.currentAdRevenueMonthlyM,
          monthlyProfitM: p.currentOperatingProfitMonthlyM,
        ).id,
      ));

      // Insolvent rival streaming service closure (never closes player platform automatically!).
      if (p.ownerCompanyId != state.playerCompanyId && acc != null && acc.unprofitableMonths >= 10) {
        final owner = state.companyById(p.ownerCompanyId);
        if (owner != null && owner.cashM < -25.0 && p.totalPaidSubscribersM < 2.0) {
          p.active = false;
          state.emitNews(
            category: NewsCategory.bankruptcy,
            headline: 'Streaming service ${p.name} shuts down after prolonged losses',
            detail: '${owner.name} closed ${p.name} following ${acc.unprofitableMonths} consecutive loss months.',
            sourceEntityType: 'ott',
            sourceEntityId: '${p.id}',
            priority: 'important',
          );
        }
      }
    }
    entries.sort((a, b) => b.paidSubsM.compareTo(a.paidSubsM));
    final ranked = [
      for (var i = 0; i < entries.length; i++)
        V70LeaderboardEntry(
          platformId: entries[i].platformId,
          name: entries[i].name,
          ownerCompanyId: entries[i].ownerCompanyId,
          isPlayer: entries[i].isPlayer,
          rank: i + 1,
          paidSubsM: entries[i].paidSubsM,
          monthlyRevM: entries[i].monthlyRevM,
          monthlyProfitM: entries[i].monthlyProfitM,
          marketShare: entries[i].marketShare,
          originalsCount: entries[i].originalsCount,
          lifecycleStage: entries[i].lifecycleStage,
        ),
    ];
    state.v70.leaderboard = ranked;
    return ranked;
  }

  // ── V67: Dynamic 8-Segment Customer-Choice Plan Distribution & TVOD/EST ──

  /// Replaces hardcoded static plan weights with real customer choice across
  /// 8 audience segments scoring price, ad fatigue, originals, sports & quality.
  static Map<String, double> distributePlansByChoice(
    WorldState state,
    OttPlatform p,
    double totalPaidSubsM,
  ) {
    final activePaid = p.plans
        .where((pl) => pl.active && !pl.type.isFree && !pl.type.isTransactional)
        .toList();
    if (activePaid.isEmpty) return const {};

    final avgAff = p.territories.values.where((t) => t.launched).isEmpty
        ? 0.85
        : p.territories.values
                .where((t) => t.launched)
                .fold(0.0, (s, t) => s + MarketsData.byId(t.marketId).affordabilityIndex) /
            p.territories.values.where((t) => t.launched).length;
    final hasLiveSports = state.broadcastRights
        .any((b) => b.platformId == p.id && b.eventDay >= state.calendar.dayIndex - 45);
    final catalog = RightsSystem.activeCatalogForPlatform(state, p.id);
    final movieShare = catalog.isEmpty ? 0.5 : catalog.where((t) => !isSeriesTitle(t)).length / catalog.length;
    final origRatio = catalog.isEmpty ? 0.2 : catalog.where((t) => t.isOriginal).length / catalog.length;

    // 8 realistic segments: id -> (share, priceSens, adTolerance, prefersPremium, prefersMobile)
    const segments = [
      (id: 'budget', share: 0.16, priceSens: 1.8, adTol: 0.9, prefPrem: 0.1, prefMob: 0.8),
      (id: 'premium', share: 0.12, priceSens: 0.4, adTol: 0.1, prefPrem: 1.4, prefMob: 0.1),
      (id: 'movie_lovers', share: 0.15, priceSens: 0.9, adTol: 0.4, prefPrem: 0.9, prefMob: 0.2),
      (id: 'binge', share: 0.16, priceSens: 0.8, adTol: 0.35, prefPrem: 1.0, prefMob: 0.3),
      (id: 'families', share: 0.13, priceSens: 1.0, adTol: 0.45, prefPrem: 0.85, prefMob: 0.15),
      (id: 'sports', share: 0.08, priceSens: 0.7, adTol: 0.65, prefPrem: 1.1, prefMob: 0.35),
      (id: 'regional', share: 0.10, priceSens: 1.5, adTol: 0.8, prefPrem: 0.2, prefMob: 1.0),
      (id: 'casual', share: 0.10, priceSens: 1.3, adTol: 0.75, prefPrem: 0.2, prefMob: 0.65),
    ];

    final planTotals = List<double>.filled(activePaid.length, 0.0);
    final segMix = <String, double>{};
    for (final seg in segments) {
      segMix[seg.id] = seg.share;
      final scores = <double>[];
      for (final pl in activePaid) {
        final fair = (avgAff * 11.5).clamp(2.5, 22.0);
        final priceRatio = pl.effectiveMonthlyPrice / fair;
        var utility = 1.6 - (priceRatio - 0.85) * seg.priceSens * 0.65;
        utility -= pl.adLoadMinutesPerHour * (1.0 - seg.adTol) * 0.09;
        if (pl.type == SubscriptionPlanType.premium || pl.type == SubscriptionPlanType.family) {
          utility += seg.prefPrem * (0.45 + origRatio * 0.5);
        }
        if (pl.type == SubscriptionPlanType.mobileOnly) {
          utility += seg.prefMob * (1.2 - avgAff * 0.6);
        }
        if (pl.type == SubscriptionPlanType.annual) {
          utility += p.satisfaction * 0.55;
        }
        if (seg.id == 'sports' && hasLiveSports) utility += 0.45;
        if (seg.id == 'movie_lovers') utility += movieShare * 0.35;
        scores.add(utility.clamp(0.08, 4.0));
      }
      final sumS = scores.fold(0.0, (s, x) => s + x);
      final segSubs = totalPaidSubsM * seg.share;
      for (var i = 0; i < activePaid.length; i++) {
        planTotals[i] += segSubs * (scores[i] / sumS);
      }
    }

    for (var i = 0; i < activePaid.length; i++) {
      activePaid[i].subscribersM = SimMath.round4(planTotals[i]);
    }
    state.v70.segmentMixByPlatform['${p.id}'] = segMix;
    return segMix;
  }

  /// Calculates realistic monthly transactional TVOD rentals / digital purchases (EST).
  static double settleTransactionalRevenue(WorldState state, OttPlatform p, String monthKey) {
    final hasTvod = p.plans.any((pl) => pl.active && pl.type == SubscriptionPlanType.tvod);
    if (!hasTvod) return 0.0;
    final catalog = RightsSystem.activeCatalogForPlatform(state, p.id);
    final freshMovies = catalog
        .where((t) => !isSeriesTitle(t) && (state.calendar.dayIndex - t.releaseDay).clamp(0, 365) <= 120)
        .length;
    if (freshMovies == 0 && p.totalPaidSubscribersM < 0.2) return 0.0;
    final activeBaseM = p.totalPaidSubscribersM + p.totalFreeUsersM * 0.25;
    final tvodRevM = SimMath.round2((activeBaseM * 0.032 * (1.0 + freshMovies * 0.12) * 4.5).clamp(0.0, 250.0));
    if (tvodRevM > 0.01) {
      final owner = state.companyById(p.ownerCompanyId);
      owner?.ledger.earn(TxCategory.ottSubscriptions, tvodRevM, idempotencyKey: 'ott_tvod_$monthKey');
    }
    state.v70.lastTransactionalRevByPlatform['${p.id}'] = tvodRevM;
    return tvodRevM;
  }

  // ── V68: Advertising Sponsorships & Brand Partnerships ───────────────────

  static SimResult<AdSponsorshipContract> signSponsorship(
    WorldState state, {
    required int platformId,
    required String sponsorName,
    required String category,
    required double monthlyFeeM,
    required int durationMonths,
    double adLoadPenalty = 0.6,
  }) {
    final p = state.platformById(platformId);
    if (p == null || !p.active) return const SimResult.failure('Platform unavailable.');
    final clean = sponsorName.trim();
    if (clean.length < 2) return const SimResult.failure('Enter sponsor name.');
    final fee = SimMath.round2(SimMath.clamp(monthlyFeeM, 0.2, 60.0));
    final durDays = durationMonths.clamp(3, 36) * 30;
    final c = AdSponsorshipContract(
      id: state.ids.next(),
      platformId: platformId,
      sponsorName: clean,
      category: category,
      monthlyFeeM: fee,
      adLoadPenalty: SimMath.clamp(adLoadPenalty, 0.0, 2.5),
      startDay: state.calendar.dayIndex,
      endDay: state.calendar.dayIndex + durDays,
      active: true,
    );
    state.v70.sponsorships.add(c);
    // Heavy sponsor ad frequency modestly erodes satisfaction.
    if (adLoadPenalty > 0.9) {
      p.satisfaction = SimMath.clamp(p.satisfaction - adLoadPenalty * 0.018, 0.2, 0.98);
    }
    return SimResult.success(c, 'Signed sponsorship with "$clean" (${SimMath.formatMoney(fee)}/mo).');
  }

  static double settleSponsorships(WorldState state, OttPlatform p, String monthKey) {
    var total = 0.0;
    final today = state.calendar.dayIndex;
    for (final s in state.v70.sponsorships) {
      if (!s.active || s.platformId != p.id) continue;
      if (today > s.endDay) {
        s.active = false;
        continue;
      }
      total += s.monthlyFeeM;
      // Ongoing slight satisfaction drag when sponsorship pushes excessive ad load.
      if (s.adLoadPenalty >= 1.2) {
        p.satisfaction = SimMath.clamp(p.satisfaction - 0.008, 0.2, 0.98);
      }
    }
    total = SimMath.round2(total);
    if (total > 0.01) {
      final owner = state.companyById(p.ownerCompanyId);
      owner?.ledger.earn(TxCategory.ottAds, total, idempotencyKey: 'ott_spon_$monthKey');
    }
    return total;
  }

  // ── V69: Assistant 3.0 — 3-Alternative Comparison & Natural Directives ───

  static V70AlternativeEval compareOttAlternatives(WorldState state, int platformId) {
    final p = state.platformById(platformId);
    final today = state.calendar.dayIndex;
    if (p == null) {
      return V70AlternativeEval(
        day: today,
        platformId: platformId,
        problem: 'Platform not found',
        chosenLabel: 'Do nothing',
        doNothingScore: 0.0,
        rationale: 'No valid platform record.',
      );
    }
    final churn = p.currentChurnRateMonthly;
    final problem = churn > 0.065
        ? 'High monthly churn (${(churn * 100).toStringAsFixed(1)}%)'
        : (p.catalogFreshness < 0.55
            ? 'Catalog freshness dip (${(p.catalogFreshness * 100).round()}%)'
            : 'Maintain competitive slate & profitable growth');
    final licensedIds = state.contracts
        .where((c) => c.licenseePlatformId == p.id && c.active)
        .map((c) => c.titleId)
        .toSet();
    final licCand = state.titles
        .where((t) => !licensedIds.contains(t.id) && t.ownerCompanyId != p.ownerCompanyId && t.isDelivered && t.quality >= 55)
        .toList()
      ..sort((a, b) => b.audienceDemand.compareTo(a.audienceDemand));

    final licCost = licCand.isEmpty ? 6.0 : SimMath.round2(1.2 + licCand.first.quality * 0.055);
    final licScore = licCand.isEmpty ? -1.0 : SimMath.round1((licCand.first.quality * 0.9 + licCand.first.audienceDemand * 0.5) / (licCost + 2.0) * 4.2);
    const origMovieCost = 24.0;
    final origMovieScore = SimMath.round1((p.catalogFreshness < 0.55 ? 62.0 : 44.0) - origMovieCost * 0.65);
    const origSeriesCost = 17.6;
    final origSeriesScore = SimMath.round1((churn > 0.055 ? 68.0 : 50.0) - origSeriesCost * 0.55);
    const doNothingScore = 22.0;

    final ranked = [
      (label: licCand.isEmpty ? 'License title (none available)' : 'License "${licCand.first.title}" (\$${licCost.toStringAsFixed(1)}M)', score: licScore),
      (label: 'Original Movie (\$${origMovieCost.toStringAsFixed(0)}M)', score: origMovieScore),
      (label: 'Original 8-ep Series (\$${origSeriesCost.toStringAsFixed(1)}M)', score: origSeriesScore),
      (label: 'Do nothing (preserve cash)', score: doNothingScore),
    ]..sort((a, b) => b.score.compareTo(a.score));

    final eval = V70AlternativeEval(
      day: today,
      platformId: platformId,
      problem: problem,
      chosenLabel: ranked.first.label,
      doNothingScore: doNothingScore,
      rationale: 'Selected highest risk-adjusted score (${ranked.first.score}) vs Do Nothing ($doNothingScore).',
      options: ranked.map((r) => '${r.label} [score ${r.score}]').toList(),
    );
    state.v70.alternativeEvals.removeWhere((e) => e.platformId == platformId);
    state.v70.alternativeEvals.insert(0, eval);
    if (state.v70.alternativeEvals.length > 24) {
      state.v70.alternativeEvals.removeRange(24, state.v70.alternativeEvals.length);
    }
    return eval;
  }

  /// Parses structured natural-language player directives into real validated
  /// governance rules, permissions, budgets & `AssistantTask`s. Clearly rejects
  /// unsupported instructions instead of pretending to understand them!
  static SimResult<String> applyNaturalDirective(
    WorldState state, {
    required int platformId,
    required String directiveText,
  }) {
    final p = state.platformById(platformId);
    if (p == null) return const SimResult.failure('Platform not found.');
    final raw = directiveText.trim();
    if (raw.length < 5) return const SimResult.failure('Enter a clear streaming directive.');
    final lower = raw.toLowerCase();
    final entKey = 'ott:${p.id}';
    final applied = <String>[];

    // Directive 1: "Manage my OTT platform while I focus on theatrical movies"
    if (lower.contains('focus on') && (lower.contains('movie') || lower.contains('theatrical'))) {
      AssistantGovernance.applyPreset(
        state,
        role: AssistantRole.ott,
        preset: AssistantStrategyPreset.movieStudioPriority,
        entityKey: entKey,
        entityLabel: p.name,
        mode: AssistantMode.autonomous,
      );
      AssistantGovernance.setEntityMode(state, entityKey: entKey, label: p.name, mode: 'autonomous');
      applied.add('Movie Studio Priority + autonomous OTT');
    }

    // Directive 2: "Do not produce original movies. Only acquire content and create profitable series."
    if ((lower.contains('no original movie') || lower.contains('do not produce original movie') || lower.contains('don\'t produce original movie'))) {
      AssistantGovernance.setPermission(state, entityKey: entKey, permissionKey: AssistantPermission.createOriginalMovies, allowed: false);
      applied.add('Blocked original movies');
      if (lower.contains('acquire') || lower.contains('license')) {
        AssistantGovernance.setPermission(state, entityKey: entKey, permissionKey: AssistantPermission.licenseMovies, allowed: true);
        AssistantGovernance.setPermission(state, entityKey: entKey, permissionKey: AssistantPermission.licenseSeries, allowed: true);
        applied.add('Enabled catalog licensing');
      }
      if (lower.contains('series')) {
        AssistantGovernance.setPermission(state, entityKey: entKey, permissionKey: AssistantPermission.createSeries, allowed: true);
        applied.add('Enabled original series');
      }
    }

    // Directive 3: "Grow to X million subscribers in Y years without spending more than $Z million annually"
    final subM = RegExp(r'(\d+(?:\.\d+)?)\s*(?:m|million)\s*subscribers?').firstMatch(lower);
    if (subM != null) {
      final targetSubs = double.tryParse(subM.group(1)!) ?? 0.0;
      final yrMatch = RegExp(r'(\d+)\s*year').firstMatch(lower);
      final years = yrMatch != null ? (int.tryParse(yrMatch.group(1)!) ?? 2) : 2;
      if (targetSubs > 0) {
        AssistantSystem.addTask(
          state,
          AssistantRole.ott,
          name: '${p.name}: Reach ${targetSubs.toStringAsFixed(1)}M subs',
          metricId: 'subscribers_m',
          targetValue: targetSubs,
          deadlineDays: (years.clamp(1, 10) * 365),
          targetEntityKey: entKey,
        );
        applied.add('Target ${targetSubs.toStringAsFixed(1)}M subs in ${years}y');
      }
    }
    final capM = RegExp(r'\$?\s*(\d+(?:\.\d+)?)\s*(?:m|million)\s*(?:annually|per year|/yr|annual)').firstMatch(lower);
    if (capM != null) {
      final cap = double.tryParse(capM.group(1)!) ?? 0.0;
      if (cap >= 5.0) {
        final prof = state.empire.assistant(AssistantRole.ott);
        AssistantSystem.updateLimits(state, AssistantRole.ott, AssistantLimits(
          dailyLimitM: prof.limits.dailyLimitM,
          weeklyLimitM: prof.limits.weeklyLimitM,
          monthlyLimitM: SimMath.round1(cap / 10.0),
          annualLimitM: cap,
          maxTransactionM: prof.limits.maxTransactionM,
          maxProjectBudgetM: prof.limits.maxProjectBudgetM,
          minCashReserveM: prof.limits.minCashReserveM,
        ));
        applied.add('Annual cap ${SimMath.formatMoney(cap)}');
      }
    }

    if (applied.isEmpty) {
      return const SimResult.failure(
        'Directive not recognized. Try e.g. "Grow to 10M subscribers in 2 years under \$100M annually", '
        '"Manage my OTT platform while I focus on theatrical movies", or '
        '"Do not produce original movies. Only acquire content and create series."',
      );
    }
    state.v70.activeDirectivesByPlatform[entKey] = raw;
    return SimResult.success(applied.join(' · '), 'Applied: ${applied.join(' · ')}');
  }
}
