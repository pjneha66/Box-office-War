/// Phase 2: Realistic Regional Audience Cohort, Dynamic Market, Attention
/// Budget, and Multi-Decision Engine (`bow_sim` v52).
///
/// Replaces homogeneous single-number demand with aggregate cohorts across all
/// 12 global entertainment markets and all 9 Indian regional language segments.
library;

import '../core/math_utils.dart';
import '../data/markets_data.dart';
import '../models/enums.dart';
import '../models/ott.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';

class AudienceCohortSystem {
  AudienceCohortSystem._();

  static final Map<String, List<AudienceCohort>> _cache = {};

  /// Returns deterministic aggregate audience cohorts for a market (including
  /// India's 9 regional language industries: Hindi, Telugu, Tamil, Malayalam,
  /// Kannada, Marathi, Bengali, Punjabi, Gujarati).
  static List<AudienceCohort> cohortsForMarket(String marketId) {
    final hit = _cache[marketId];
    if (hit != null) return hit;

    final mDef = MarketsData.byId(marketId);
    final cohorts = <AudienceCohort>[];

    if (marketId == 'india') {
      for (final lang in MarketsData.indiaLanguages) {
        cohorts.add(AudienceCohort(
          id: 'ind_${lang.id}_youth',
          marketId: marketId,
          language: lang.name,
          ageGroup: 'under25',
          incomeLevel: 'mid',
          favoriteGenres: lang.preferredGenres,
          cinemaFrequency: 4.8,
          streamingPreference: SimMath.clamp(lang.ottAffinity * 0.85, 0.35, 0.95),
          priceSensitivity: 1.35,
          attentionHoursPerMonth: 42.0,
          franchiseLoyalty: 0.68,
          celebrityAffinity: 0.82,
          subscriptionBudgetUsd: 3.4,
          reviewSensitivity: 0.56,
          populationShare: lang.shareOfMarket * 0.52,
        ));
        cohorts.add(AudienceCohort(
          id: 'ind_${lang.id}_family',
          marketId: marketId,
          language: lang.name,
          ageGroup: 'family',
          incomeLevel: 'mid',
          favoriteGenres: [...lang.preferredGenres, 'family'],
          cinemaFrequency: 2.9,
          streamingPreference: SimMath.clamp(lang.ottAffinity * 0.72, 0.30, 0.90),
          priceSensitivity: 1.48,
          attentionHoursPerMonth: 30.0,
          franchiseLoyalty: 0.54,
          celebrityAffinity: 0.65,
          subscriptionBudgetUsd: 4.2,
          reviewSensitivity: 0.64,
          populationShare: lang.shareOfMarket * 0.48,
        ));
      }
    } else {
      final primaryLang = mDef.languages.isEmpty ? 'English' : mDef.languages.first;
      final topGenres = mDef.genreWeights.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final fav = topGenres.take(4).map((e) => e.key).toList();
      final budgetBase = SimMath.clamp(mDef.affordabilityIndex * 28.0, 3.2, 42.0);
      final sensBase = SimMath.clamp(1.65 - mDef.affordabilityIndex * 0.85, 0.55, 1.65);

      cohorts.addAll([
        AudienceCohort(
          id: '${marketId}_youth',
          marketId: marketId,
          language: primaryLang,
          ageGroup: 'under25',
          incomeLevel: 'low',
          favoriteGenres: fav.isEmpty ? const ['action', 'horror', 'scifi'] : fav,
          cinemaFrequency: 4.4,
          streamingPreference: SimMath.clamp(mDef.streamingAdoption + 0.12, 0.2, 0.95),
          priceSensitivity: sensBase * 1.15,
          attentionHoursPerMonth: 48.0,
          franchiseLoyalty: 0.72,
          celebrityAffinity: 0.74,
          subscriptionBudgetUsd: budgetBase * 0.65,
          reviewSensitivity: 0.52,
          populationShare: 0.26,
        ),
        AudienceCohort(
          id: '${marketId}_core',
          marketId: marketId,
          language: primaryLang,
          ageGroup: '25_44',
          incomeLevel: 'mid',
          favoriteGenres: fav.isEmpty ? const ['action', 'thriller', 'drama'] : fav,
          cinemaFrequency: 3.4,
          streamingPreference: mDef.streamingAdoption,
          priceSensitivity: sensBase,
          attentionHoursPerMonth: 38.0,
          franchiseLoyalty: 0.60,
          celebrityAffinity: 0.58,
          subscriptionBudgetUsd: budgetBase,
          reviewSensitivity: 0.68,
          populationShare: 0.34,
        ),
        AudienceCohort(
          id: '${marketId}_family',
          marketId: marketId,
          language: primaryLang,
          ageGroup: 'family',
          incomeLevel: 'mid',
          favoriteGenres: const ['animation', 'family', 'comedy', 'fantasy'],
          cinemaFrequency: 2.6,
          streamingPreference: SimMath.clamp(mDef.streamingAdoption + 0.05, 0.2, 0.95),
          priceSensitivity: sensBase * 1.05,
          attentionHoursPerMonth: 34.0,
          franchiseLoyalty: 0.64,
          celebrityAffinity: 0.44,
          subscriptionBudgetUsd: budgetBase * 1.15,
          reviewSensitivity: 0.58,
          populationShare: 0.22,
        ),
        AudienceCohort(
          id: '${marketId}_mature',
          marketId: marketId,
          language: primaryLang,
          ageGroup: '45_plus',
          incomeLevel: 'high',
          favoriteGenres: const ['drama', 'war', 'documentary', 'thriller'],
          cinemaFrequency: 2.1,
          streamingPreference: SimMath.clamp(mDef.streamingAdoption - 0.10, 0.15, 0.85),
          priceSensitivity: sensBase * 0.72,
          attentionHoursPerMonth: 28.0,
          franchiseLoyalty: 0.38,
          celebrityAffinity: 0.48,
          subscriptionBudgetUsd: budgetBase * 1.25,
          reviewSensitivity: 0.86,
          populationShare: 0.18,
        ),
      ]);
    }

    _cache[marketId] = cohorts;
    return cohorts;
  }

  /// Ensures dynamic market state exists for all 12 markets on [state].
  static DynamicMarketState marketState(WorldState state, String marketId) {
    final existing = state.dynamicMarkets[marketId];
    if (existing != null) return existing;
    final def = MarketsData.byId(marketId);
    final created = DynamicMarketState(
      marketId: marketId,
      streamingAdoption: def.streamingAdoption,
      maxMonthlyAttentionHoursM: SimMath.round2(def.populationMillions * 14.0),
    );
    state.dynamicMarkets[marketId] = created;
    return created;
  }

  /// Evolves population, ticket pricing, income, streaming adoption, and resets
  /// finite monthly entertainment attention budgets across all 12 markets.
  static void tickMonthly(WorldState state) {
    final eco = state.economy;
    for (final def in MarketsData.markets) {
      final dm = marketState(state, def.id);
      final mRate = def.growthRateAnnual / 12.0;
      dm.populationMult = SimMath.round4(SimMath.clamp(dm.populationMult * (1.0 + mRate * 0.18), 0.85, 1.85));
      dm.incomeMult = SimMath.round4(SimMath.clamp(dm.incomeMult * (1.0 + eco.gdpGrowth / 12.0), 0.72, 2.2));
      dm.ticketPriceMult = SimMath.round4(SimMath.clamp(eco.inflationIndex, 0.9, 2.4));
      dm.streamingAdoption = SimMath.round4(
        SimMath.clamp(dm.streamingAdoption + (0.90 - dm.streamingAdoption) * (mRate * 0.35), 0.18, 0.92),
      );
      dm.maxMonthlyAttentionHoursM = SimMath.round2(
        def.populationMillions * dm.populationMult * 14.0,
      );
      dm.monthlyAttentionUsedHoursM = 0.0;
    }
  }

  /// Evaluates regional cohort choice across Theater vs Wait-for-OTT vs PVOD vs
  /// Subscribe vs Switch vs Multi-Home vs Cancel vs Skip.
  static AudienceDecisionResult evaluateMovieDecision(
    WorldState state, {
    required String marketId,
    required String genreId,
    required String language,
    required double qualityScore,
    required double criticScore,
    required double ticketPriceUsd,
    required double starPowerSum,
    required double awareness,
    required double franchiseMult,
    required ReleaseStrategy strategy,
    required int theatricalWindowDays,
    List<String> dubbingLanguages = const [],
    double competingMoviesCount = 0.0,
  }) {
    final mDef = MarketsData.byId(marketId);
    final dm = marketState(state, marketId);
    final cohorts = cohortsForMarket(marketId);

    var theaterW = 0.0;
    var waitW = 0.0;
    var pvodW = 0.0;
    var subW = 0.0;
    var skipW = 0.0;
    var totalPop = 0.0;

    final fairTicket = mDef.avgTicketUsd * dm.incomeMult;
    final priceRatio = SimMath.safeDiv(ticketPriceUsd, fairTicket, 1.0);
    final isStreamingFast = strategy == ReleaseStrategy.directToOtt ||
        strategy == ReleaseStrategy.dayAndDate ||
        theatricalWindowDays <= 21;

    for (final co in cohorts) {
      final share = co.populationShare;
      totalPop += share;

      final genreMatch = co.favoriteGenres.contains(genreId) ? 1.24 : 0.86;
      final langMatch = (co.language.toLowerCase() == language.toLowerCase() || mDef.languages.contains(language))
          ? 1.0
          : (dubbingLanguages.any((d) => d.toLowerCase() == co.language.toLowerCase()) ? 0.86 : 0.56);
      final celebPull = 1.0 + (starPowerSum.clamp(0, 12) / 12.0) * co.celebrityAffinity * 0.35;
      final franPull = 1.0 + (franchiseMult - 1.0) * co.franchiseLoyalty;
      final revScore = (criticScore * co.reviewSensitivity + qualityScore * (1.0 - co.reviewSensitivity * 0.5)) / 100.0;
      final afford = SimMath.clamp(1.25 - (priceRatio - 1.0) * co.priceSensitivity * 0.55, 0.25, 1.35);

      final appeal = genreMatch * langMatch * celebPull * franPull * (0.45 + awareness * 0.85) * (0.45 + revScore * 0.90);
      final theaterBase = appeal * afford * (co.cinemaFrequency / 3.8) * (isStreamingFast ? 0.62 : 1.0);
      final waitBase = appeal * co.streamingPreference * (isStreamingFast ? 1.35 : 0.72) * (priceRatio > 1.1 ? 1.25 : 0.95);
      final pvodBase = appeal * 0.14 * (priceRatio <= 1.2 ? 1.0 : 0.65);
      final subBase = appeal * 0.12 * co.streamingPreference * (isStreamingFast ? 1.45 : 0.65);
      final skipBase = (1.15 - appeal).clamp(0.18, 2.2) + competingMoviesCount * 0.08;

      theaterW += theaterBase * share;
      waitW += waitBase * share;
      pvodW += pvodBase * share;
      subW += subBase * share;
      skipW += skipBase * share;
    }

    final sum = (theaterW + waitW + pvodW + subW + skipW).clamp(0.001, 1000.0);
    final tPct = SimMath.round4(theaterW / sum);
    final wPct = SimMath.round4(waitW / sum);
    final pPct = SimMath.round4(pvodW / sum);
    final sPct = SimMath.round4(subW / sum);
    final skPct = SimMath.round4(skipW / sum);

    final mult = SimMath.round4(SimMath.clamp(0.68 + (theaterW / (totalPop == 0 ? 1 : totalPop)) * 0.42, 0.52, 1.45));
    final drivers = <String>[
      if (isStreamingFast) 'Short/day-and-date window shifted viewers toward streaming.',
      if (priceRatio > 1.18) 'High ticket price vs local income increased wait-for-OTT share.',
      if (criticScore >= 80) 'Strong critical acclaim lifted review-sensitive mature cohorts.',
      if (franchiseMult >= 1.15) 'Franchise loyalty boosted repeat theatrical turnout.',
    ];

    return AudienceDecisionResult(
      watchTheaterPct: tPct,
      waitStreamingPct: wPct,
      buyPvodPct: pPct,
      subscribeOttPct: sPct,
      switchProviderPct: SimMath.round4(sPct * 0.35),
      multiHomePct: SimMath.round4(sPct * 0.28),
      cancelPct: SimMath.round4(skPct * 0.12),
      skipPct: skPct,
      theaterAffinityMult: mult,
      drivers: drivers,
    );
  }

  /// Records finite entertainment attention consumed inside [marketId] and
  /// returns the clamped hours actually permitted by remaining budget.
  static double consumeAttentionHours(WorldState state, String marketId, double requestedHoursM) {
    final dm = marketState(state, marketId);
    final remaining = (dm.maxMonthlyAttentionHoursM - dm.monthlyAttentionUsedHoursM)
        .clamp(0.0, dm.maxMonthlyAttentionHoursM);
    final allowed = requestedHoursM.clamp(0.0, remaining);
    dm.monthlyAttentionUsedHoursM = SimMath.round2(dm.monthlyAttentionUsedHoursM + allowed);
    return allowed;
  }

  /// Recomputes distinct OTT subscriber cohorts & multi-homing household bounds!
  static void updateOttCohorts(
    WorldState state,
    OttPlatform plat, {
    required double grossAddsM,
    required double churnedM,
    required String primaryJoinReason,
    required String primaryChurnReason,
  }) {
    final paid = plat.totalPaidSubscribersM;
    final free = plat.totalFreeUsersM;
    final activeCatalog = state.titles
        .where((t) => state.contracts.any((c) => c.active && c.licenseePlatformId == plat.id && c.titleId == t.id))
        .toList();
    final hasSports = activeCatalog.any((t) => t.contentType == ContentType.sportsBroadcast);
    final hasFamily = activeCatalog.any((t) => t.genreId == 'animation' || t.genreId == 'family');
    final hasRegional = activeCatalog.any((t) => t.language != 'English');
    final hasFranchise = state.movies.any((m) => m.franchiseId > 0 && m.directOttPlatformId == plat.id);

    // Multi-homing household constraint: compute share of household entertainment budget
    final avgPrice = plat.weightedAvgPaidPriceUsd <= 0 ? 9.99 : plat.weightedAvgPaidPriceUsd;
    final launched = plat.territories.values.where((t) => t.launched).toList();
    final avgBudget = launched.isEmpty
        ? 24.0
        : launched.fold(0.0, (s, t) => s + SimMath.clamp(MarketsData.byId(t.marketId).affordabilityIndex * 28.0, 3.2, 42.0)) / launched.length;
    final maxSlotsPerHh = SimMath.clamp(avgBudget / avgPrice, 0.5, 3.5);
    final multiHomeShare = SimMath.clamp((maxSlotsPerHh - 1.0) * 0.25, 0.05, 0.65);

    final c = plat.subscriberCohorts;
    c.newSubsM = SimMath.round4(grossAddsM.clamp(0.0, paid));
    final remain = (paid - c.newSubsM).clamp(0.0, paid);
    c.franchiseFansM = SimMath.round4(remain * (hasFranchise ? 0.16 : 0.06));
    c.familySubsM = SimMath.round4(remain * (hasFamily ? 0.18 : 0.08));
    c.sportsViewersM = SimMath.round4(remain * (hasSports ? 0.14 : 0.04));
    c.regionalViewersM = SimMath.round4(remain * (hasRegional ? 0.17 : 0.06));
    c.priceSensitiveM = SimMath.round4(remain * (avgPrice <= 9.5 ? 0.22 : 0.10));
    final allocated = c.franchiseFansM + c.familySubsM + c.sportsViewersM + c.regionalViewersM + c.priceSensitiveM;
    final rest = (remain - allocated).clamp(0.0, remain);
    c.longTermSubsM = SimMath.round4(rest * (1.0 - plat.currentChurnRateMonthly * 4).clamp(0.35, 0.85));
    c.casualViewersM = SimMath.round4((rest - c.longTermSubsM).clamp(0.0, rest));
    c.adSupportedUsersM = SimMath.round4(free + c.priceSensitiveM * 0.6);
    c.multiHomeHouseholdsM = SimMath.round4(paid * multiHomeShare);
    c.joinedReason = primaryJoinReason;
    c.stayedReason = plat.satisfaction >= 0.7 ? 'Strong satisfaction & delivered originals' : 'Price/value balance retained core cohort';
    c.churnReason = churnedM > grossAddsM ? primaryChurnReason : 'Normal seasonal rotation';
  }
}
