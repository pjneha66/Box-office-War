/// Unified v51.1 Content Lifecycle, Commissioning, Audience Evaluation,
/// Freshness, Premiere Marketing, Broadcast Rights, and Title Performance.
///
/// Reuses existing `MovieSystem`, `SeriesSystem`, and `RightsSystem` engines —
/// zero duplicate production pipelines, zero fake content creation shortcuts.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../models/company.dart';
import '../models/content_lifecycle_models.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/series.dart';
import '../models/v51_models.dart';
import '../models/world_state.dart';
import 'movie_system.dart';
import 'rights_system.dart';
import 'series_system.dart';

class ContentLifecycleSystem {
  ContentLifecycleSystem._();

  static ContentLifecycleStage stageForMovie(WorldState state, MovieEntity m, {int platformId = 0}) {
    final today = state.calendar.dayIndex;
    if (m.phase == ProductionPhase.cancelled) return ContentLifecycleStage.expired;
    if (m.phase == ProductionPhase.development) return ContentLifecycleStage.inDevelopment;
    if (m.phase == ProductionPhase.preProduction ||
        m.phase == ProductionPhase.shooting ||
        m.phase == ProductionPhase.reshoot) {
      return ContentLifecycleStage.inProduction;
    }
    if (m.phase == ProductionPhase.postProduction) return ContentLifecycleStage.awaitingDelivery;
    final hasSlot = state.programmingSlots.any(
      (s) =>
          s.isActiveSchedule &&
          s.sourceType == ProgrammingSourceType.movie &&
          s.productionId == m.id &&
          (platformId <= 0 || s.platformId == platformId),
    );
    if (m.phase == ProductionPhase.ready) {
      if (hasSlot) return ContentLifecycleStage.scheduled;
      if (!m.postProduction.finalDelivered) return ContentLifecycleStage.awaitingDelivery;
      return ContentLifecycleStage.readyToPremiere;
    }
    // Released movie: check streaming contract / rights on platform
    final ct = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    if (ct.isEmpty) return ContentLifecycleStage.rightsPending;
    return stageForTitle(state, ct.first, platformId: platformId > 0 ? platformId : m.directOttPlatformId, todayOverride: today);
  }

  static ContentLifecycleStage stageForSeries(WorldState state, SeriesEntity s, {int platformId = 0}) {
    final sn = s.currentSeason;
    if (s.status == 'cancelled' && (sn == null || !sn.allEpisodesAired)) {
      return ContentLifecycleStage.expired;
    }
    if (sn == null) return ContentLifecycleStage.inDevelopment;
    if (sn.phase == ProductionPhase.development) return ContentLifecycleStage.inDevelopment;
    if (sn.phase == ProductionPhase.preProduction || sn.phase == ProductionPhase.shooting) {
      return ContentLifecycleStage.inProduction;
    }
    if (sn.phase == ProductionPhase.postProduction) return ContentLifecycleStage.awaitingDelivery;
    final hasSlot = state.programmingSlots.any(
      (sl) =>
          sl.isActiveSchedule &&
          sl.sourceType == ProgrammingSourceType.series &&
          sl.productionId == s.id &&
          (platformId <= 0 || sl.platformId == platformId),
    );
    if (sn.phase == ProductionPhase.ready) {
      return hasSlot ? ContentLifecycleStage.scheduled : ContentLifecycleStage.readyToPremiere;
    }
    final ct = state.titles.where((t) => t.sourceSeriesId == s.id).toList();
    if (ct.isEmpty) return ContentLifecycleStage.rightsPending;
    return stageForTitle(state, ct.first, platformId: platformId > 0 ? platformId : s.targetPlatformId);
  }

  static ContentLifecycleStage stageForCommission(WorldState state, CommissionContract cm) {
    if (cm.isCancelled) return ContentLifecycleStage.expired;
    if (!cm.isDelivered) {
      if (cm.contentKind == 'movie') {
        final m = state.movieById(cm.productionId);
        if (m == null) return ContentLifecycleStage.inDevelopment;
        if (m.phase == ProductionPhase.postProduction) return ContentLifecycleStage.awaitingDelivery;
        return ContentLifecycleStage.inProduction;
      } else {
        final s = state.seriesById(cm.productionId);
        if (s == null || s.currentSeason == null) return ContentLifecycleStage.inDevelopment;
        if (s.currentSeason!.phase == ProductionPhase.postProduction) {
          return ContentLifecycleStage.awaitingDelivery;
        }
        return ContentLifecycleStage.inProduction;
      }
    }
    final hasSlot = state.programmingSlots.any(
      (sl) => sl.isActiveSchedule && sl.productionId == cm.id && sl.sourceType == ProgrammingSourceType.commission,
    );
    if (hasSlot) return ContentLifecycleStage.scheduled;
    if (cm.contentTitleId <= 0) return ContentLifecycleStage.rightsPending;
    final ct = state.titleById(cm.contentTitleId);
    if (ct == null) return ContentLifecycleStage.rightsPending;
    return stageForTitle(state, ct, platformId: cm.commissioningPlatformId);
  }

  static ContentLifecycleStage stageForTitle(
    WorldState state,
    ContentTitle title, {
    int platformId = 0,
    int? todayOverride,
  }) {
    final today = todayOverride ?? state.calendar.dayIndex;
    if (!title.isDelivered) return ContentLifecycleStage.awaitingDelivery;

    final matches = state.contracts
        .where((c) => c.titleId == title.id && (platformId <= 0 || c.licenseePlatformId == platformId))
        .toList();
    if (matches.isEmpty) {
      final hasSlot = state.programmingSlots.any(
        (sl) => sl.isActiveSchedule && sl.contentId == title.id && (platformId <= 0 || sl.platformId == platformId),
      );
      if (hasSlot) return ContentLifecycleStage.scheduled;
      return ContentLifecycleStage.rightsPending;
    }

    final active = matches.where((c) => c.active).toList();
    if (active.isEmpty) return ContentLifecycleStage.expired;
    final ct = active.first;
    if (ct.startDay > today) return ContentLifecycleStage.rightsPending;
    if (ct.expiryDay > 0 && ct.expiryDay <= today) return ContentLifecycleStage.expired;

    final hasPendingSlot = state.programmingSlots.any(
      (sl) => sl.isActiveSchedule && sl.contentId == title.id && sl.platformId == ct.licenseePlatformId,
    );
    if (hasPendingSlot && !title.premiereExecuted) {
      return ContentLifecycleStage.scheduled;
    }
    if (!title.premiereExecuted && title.releaseDay > today) {
      return ContentLifecycleStage.readyToPremiere;
    }
    if (ct.expiryDay > 0 && ct.expiryDay - today <= 30) {
      return ContentLifecycleStage.expiringSoon;
    }
    return ContentLifecycleStage.streaming;
  }
}

/// Real 13-factor audience-driven premiere impact evaluation.
/// Zero guaranteed positive subscriber grants — costly originals can flop and
/// low-budget titles can become surprise breakouts!
class OttAudienceEngine {
  OttAudienceEngine._();

  static PremiereImpactResult evaluatePremiereImpact(
    WorldState state, {
    required OttPlatform platform,
    required ContentTitle title,
    required List<String> eligibleTerritories,
    required bool isExclusive,
    double marketingAwareness = 0.0,
    double marketingAnticipation = 0.0,
    double talentStarPowerSum = 0.0,
    double franchiseMultiplier = 1.0,
    int rivalPremieresNearCount = 0,
    bool deterministicForPreview = false,
  }) {
    final comp = state.companyById(platform.ownerCompanyId);
    final launched = platform.territories.values.where((t) => t.launched).toList();
    if (launched.isEmpty) {
      return const PremiereImpactResult(
        estimatedNewSubsM: 0.0,
        anticipationScore: 0.0,
        competitionPenalty: 0.0,
        isBreakout: false,
        isFlop: true,
        explanation: 'Platform has no active markets to capture signups.',
      );
    }

    // 1. Territory, language & addressable headroom fit
    var addressableRoomM = 0.0;
    var langFitSum = 0.0;
    var priceFitSum = 0.0;
    var genreFitSum = 0.0;
    var coveredCount = 0;

    final baseUsd = platform.weightedAvgPaidPriceUsd <= 0 ? 9.99 : platform.weightedAvgPaidPriceUsd;
    final trend = state.economy.genreTrends[title.genreId] ?? 1.0;

    for (final t in launched) {
      final covered = eligibleTerritories.contains('ALL') || eligibleTerritories.contains(t.marketId);
      if (!covered) continue;
      final mDef = MarketsData.byId(t.marketId);
      final rivalPaid = state.platforms
          .where((o) => o.active && o.id != platform.id)
          .fold(0.0, (s, o) => s + (o.territories[t.marketId]?.paidSubscribersM ?? 0.0));
      final maxSlots = mDef.addressableOttHouseholdsM * 1.65;
      final room = (maxSlots - t.paidSubscribersM - rivalPaid).clamp(0.0, maxSlots);
      addressableRoomM += room;

      final langFit = mDef.languages.contains(title.language) ? 1.0 : (0.52 + t.localizationScore * 0.35);
      langFitSum += langFit;

      final effPrice = baseUsd * t.priceIndex;
      final fairPrice = (mDef.affordabilityIndex * 11.5).clamp(1.8, 16.0);
      final ratio = SimMath.safeDiv(effPrice, fairPrice, 1.0);
      priceFitSum += SimMath.clamp(1.32 - (ratio - 0.85) * 0.62, 0.25, 1.35);

      genreFitSum += (mDef.genreWeights[title.genreId] ?? 1.0) * trend;
      coveredCount++;
    }

    if (coveredCount == 0 || addressableRoomM < 0.05) {
      return const PremiereImpactResult(
        estimatedNewSubsM: 0.0,
        anticipationScore: 0.0,
        competitionPenalty: 0.0,
        isBreakout: false,
        isFlop: true,
        explanation: 'No eligible launched territory headroom available.',
      );
    }

    final avgLangFit = langFitSum / coveredCount;
    final avgPriceFit = priceFitSum / coveredCount;
    final avgGenreFit = genreFitSum / coveredCount;

    // 2. Quality & anticipation blend (high budget alone does nothing!)
    final qualityFactor = SimMath.clamp((title.quality - 36.0) / 56.0, 0.0, 1.25);
    final anticipation = SimMath.clamp(
      title.audienceDemand / 100.0 * 0.38 +
          marketingAwareness * 0.34 +
          marketingAnticipation * 0.16 +
          (talentStarPowerSum.clamp(0.0, 20.0) / 20.0) * 0.12,
      0.04,
      1.0,
    );

    // 3. Exclusivity, franchise, platform satisfaction & competition
    final exclMult = isExclusive ? 1.28 : 0.45;
    final repMult = 0.72 + ((comp?.reputation ?? 45.0) / 100.0) * 0.45;
    final satMult = 0.65 + platform.satisfaction * 0.60;
    final compPenalty = SimMath.clamp(rivalPremieresNearCount * 0.13, 0.0, 0.52);
    final compMult = 1.0 - compPenalty;

    // 4. Genuine stochastic breakout / flop risk
    double variance = 1.0;
    if (!deterministicForPreview) {
      final raw = 1.0 + state.rng.gauss(stdDev: 0.24);
      // Cheap high-quality indies occasionally break out; weak hype can crater!
      final breakoutChance = title.quality >= 72 ? 0.14 : (title.quality >= 60 ? 0.07 : 0.02);
      if (state.rng.chance(breakoutChance)) {
        variance = state.rng.rangeDouble(1.45, 2.35);
      } else {
        variance = SimMath.clamp(raw, 0.25, 1.55);
      }
    }

    final rawPotentialM =
        (addressableRoomM * 0.0085) *
        qualityFactor *
        (0.40 + anticipation * 1.15) *
        avgLangFit *
        avgPriceFit *
        avgGenreFit *
        exclMult *
        franchiseMultiplier.clamp(0.6, 1.8) *
        repMult *
        satMult *
        compMult *
        variance;

    final cappedM = SimMath.round4(
      SimMath.clamp(rawPotentialM, 0.0, addressableRoomM * 0.08),
    );
    final isBreakout = variance >= 1.45 && cappedM >= 0.15;
    final isFlop = (title.quality < 52 || cappedM < 0.02) && !isBreakout;

    final reasons = <String>[
      'Q${title.quality.round()}',
      'Aw ${(marketingAwareness * 100).round()}%',
      if (isExclusive) 'Excl' else 'Non-Excl',
      if (rivalPremieresNearCount > 0) '$rivalPremieresNearCount rival clash(es)',
      if (isBreakout) 'BREAKOUT HIT' else if (isFlop) 'Soft reception',
    ];

    return PremiereImpactResult(
      estimatedNewSubsM: cappedM,
      anticipationScore: SimMath.round4(anticipation),
      competitionPenalty: SimMath.round4(compPenalty),
      isBreakout: isBreakout,
      isFlop: isFlop,
      explanation: '${reasons.join(' · ')} → +${SimMath.formatMillions(cappedM)} est. adds.',
    );
  }
}

/// Real catalog freshness engine: unfinished or cancelled projects NEVER lift
/// content freshness, preventing drought-hiding shortcuts!
class ContentFreshnessEngine {
  ContentFreshnessEngine._();

  static FreshnessBreakdown computeFreshness(WorldState state, OttPlatform plat) {
    final today = state.calendar.dayIndex;
    final activeContracts = state.contracts
        .where((c) =>
            c.active &&
            c.licenseePlatformId == plat.id &&
            c.startDay <= today &&
            (c.expiryDay <= 0 || c.expiryDay > today))
        .toList();

    final deliveredTitles = <ContentTitle>[];
    for (final c in activeContracts) {
      final t = state.titleById(c.titleId);
      if (t != null && t.isDelivered) deliveredTitles.add(t);
    }

    if (deliveredTitles.isEmpty) {
      return const FreshnessBreakdown(
        score: 0.12,
        daysSinceLastPremiere: 365,
        newMovies45d: 0,
        newEpisodes30d: 0,
        expiringHits30d: 0,
        genreDiversityCount: 0,
        fatiguePenalty: 0.0,
        summary: 'No delivered rights-cleared titles available on platform.',
      );
    }

    var newestPremiereDay = 0;
    var newMovies45d = 0;
    final genres = <String>{};
    var qSum = 0.0;
    var expiringHits30d = 0;

    for (final t in deliveredTitles) {
      genres.add(t.genreId);
      qSum += t.quality;
      final rel = t.premiereDayActual > 0 ? t.premiereDayActual : t.releaseDay;
      if (rel > newestPremiereDay && rel <= today) newestPremiereDay = rel;
      if (t.contentType == ContentType.movie && today - rel <= 45 && rel <= today) {
        newMovies45d++;
      }
    }

    for (final c in activeContracts) {
      if (c.expiryDay > 0 && c.expiryDay - today <= 30) {
        final t = state.titleById(c.titleId);
        if (t != null && (t.audienceDemand >= 60 || t.quality >= 70)) {
          expiringHits30d++;
        }
      }
    }

    // Count genuinely aired episodes in the last 30 days on this platform
    var newEpisodes30d = 0;
    for (final s in state.series) {
      if (s.targetPlatformId != plat.id) continue;
      for (final sn in s.seasons) {
        for (final ep in sn.episodes) {
          if (ep.released && ep.delivered && ep.airDay <= today && today - ep.airDay <= 30) {
            newEpisodes30d++;
          }
        }
      }
    }

    // Audience fatigue when >3 platform premieres drop within 14 days
    final recentDrops14d = state.programmingSlots
        .where((sl) =>
            sl.platformId == plat.id &&
            sl.launched &&
            sl.actualPremiereDay > 0 &&
            today - sl.actualPremiereDay <= 14)
        .length;
    final fatiguePenalty = recentDrops14d > 3 ? SimMath.clamp((recentDrops14d - 3) * 0.06, 0.0, 0.22) : 0.0;

    // Rival pressure: lots of competing premieres dulls perceived freshness slightly
    final rivalDrops14d = state.programmingSlots
        .where((sl) =>
            sl.platformId != plat.id &&
            sl.launched &&
            sl.actualPremiereDay > 0 &&
            today - sl.actualPremiereDay <= 14)
        .length;
    final rivalDrag = SimMath.clamp(rivalDrops14d * 0.015, 0.0, 0.08);

    final daysSince = newestPremiereDay > 0 ? (today - newestPremiereDay).clamp(0, 365) : 365;
    final recencyScore = SimMath.clamp(1.0 - daysSince / 110.0, 0.05, 1.0);
    final avgQ = qSum / deliveredTitles.length;
    final volumeBoost = SimMath.clamp(newMovies45d * 0.11 + newEpisodes30d * 0.028, 0.0, 0.36);
    final divBonus = SimMath.clamp(genres.length / 8.0, 0.1, 1.0) * 0.16;
    final expPenalty = SimMath.clamp(expiringHits30d * 0.045, 0.0, 0.20);

    final finalScore = SimMath.round4(SimMath.clamp(
      0.16 +
          recencyScore * 0.34 +
          (avgQ / 100.0) * 0.18 +
          volumeBoost +
          divBonus -
          expPenalty -
          fatiguePenalty -
          rivalDrag,
      0.12,
      1.0,
    ));

    final summary = daysSince > 45
        ? 'Content drought: ${daysSince}d since last delivered premiere.'
        : '${newMovies45d} movie(s) / ${newEpisodes30d} ep(s) recently · ${genres.length} genres · $expiringHits30d hit(s) expiring soon.';

    return FreshnessBreakdown(
      score: finalScore,
      daysSinceLastPremiere: daysSince,
      newMovies45d: newMovies45d,
      newEpisodes30d: newEpisodes30d,
      expiringHits30d: expiringHits30d,
      genreDiversityCount: genres.length,
      fatiguePenalty: fatiguePenalty,
      summary: summary,
    );
  }
}

/// All 9 OTT premiere marketing campaign actions (§16).
/// Shapes awareness/anticipation with diminishing returns & delay waste;
/// NEVER grants guaranteed subscribers!
class PremiereMarketingSystem {
  PremiereMarketingSystem._();

  static const List<({String id, String label, double baseCostM, double awareGain, double antGain, int maxUses})> actions = [
    (id: 'announcement', label: 'Announcement', baseCostM: 0.4, awareGain: 0.08, antGain: 0.06, maxUses: 1),
    (id: 'first_look', label: 'First Look', baseCostM: 0.8, awareGain: 0.10, antGain: 0.10, maxUses: 1),
    (id: 'teaser', label: 'Teaser', baseCostM: 1.5, awareGain: 0.14, antGain: 0.12, maxUses: 2),
    (id: 'trailer', label: 'Trailer', baseCostM: 2.8, awareGain: 0.22, antGain: 0.18, maxUses: 2),
    (id: 'cast_interviews', label: 'Cast Interviews', baseCostM: 1.1, awareGain: 0.09, antGain: 0.08, maxUses: 3),
    (id: 'homepage_promo', label: 'Homepage Promo', baseCostM: 0.6, awareGain: 0.12, antGain: 0.07, maxUses: 2),
    (id: 'regional_campaign', label: 'Regional Campaign', baseCostM: 2.2, awareGain: 0.15, antGain: 0.10, maxUses: 3),
    (id: 'franchise_promo', label: 'Franchise Promo', baseCostM: 1.8, awareGain: 0.13, antGain: 0.16, maxUses: 2),
    (id: 'early_access', label: 'Early Access Event', baseCostM: 1.4, awareGain: 0.11, antGain: 0.17, maxUses: 1),
  ];

  static ({String id, String label, double baseCostM, double awareGain, double antGain, int maxUses}) actionById(String id) =>
      actions.firstWhere((a) => a.id == id, orElse: () => actions.first);

  static SimResult<ProgrammingSlot> runAction(
    WorldState state, {
    required int slotId,
    required String actionId,
  }) {
    final matches = state.programmingSlots.where((s) => s.id == slotId && s.isActiveSchedule).toList();
    if (matches.isEmpty) {
      return const SimResult.failure('Only active upcoming premieres can be marketed.');
    }
    final slot = matches.first;
    final plat = state.platformById(slot.platformId);
    final comp = plat != null ? state.companyById(plat.ownerCompanyId) : null;
    if (plat == null || comp == null || !comp.isActive) {
      return const SimResult.failure('Platform unavailable.');
    }
    final def = actionById(actionId);
    final uses = slot.marketingActionCounts[def.id] ?? 0;
    if (uses >= def.maxUses) {
      return SimResult.failure('${def.label} reached max uses (${def.maxUses}x).');
    }
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < def.baseCostM) {
      return SimResult.failure('${def.label} requires ${SimMath.formatMoney(def.baseCostM)}.');
    }
    comp.ledger.spend(
      TxCategory.ottMarketing,
      def.baseCostM,
      idempotencyKey: 'pmkt_${slot.id}_${def.id}_$uses',
    );
    slot.marketingActionCounts[def.id] = uses + 1;
    slot.marketingSpendM = SimMath.round2(slot.marketingSpendM + def.baseCostM);

    // Diminishing returns approaching saturation
    final repeat = SimMath.powSafe(0.65, uses);
    final hAw = (1.0 - slot.marketingAwareness).clamp(0.08, 1.0);
    final hAn = (1.0 - slot.marketingAnticipation).clamp(0.08, 1.0);
    slot.marketingAwareness = SimMath.round4(SimMath.clamp(slot.marketingAwareness + def.awareGain * repeat * hAw, 0, 0.98));
    slot.marketingAnticipation = SimMath.round4(SimMath.clamp(slot.marketingAnticipation + def.antGain * repeat * hAn, 0, 0.98));
    slot.marketingStatus = slot.marketingAwareness >= 0.55
        ? 'full'
        : (slot.marketingAwareness >= 0.25 ? 'active' : 'teaser');

    // Mirror marketing spend onto linked title / movie if present
    if (slot.contentId > 0) {
      final ct = state.titleById(slot.contentId);
      if (ct != null) {
        ct.marketingSpendM = SimMath.round2(ct.marketingSpendM + def.baseCostM);
      }
    }
    if (slot.sourceType == ProgrammingSourceType.movie && slot.productionId > 0) {
      final mv = state.movieById(slot.productionId);
      if (mv != null) {
        mv.marketing.spendM = SimMath.round2(mv.marketing.spendM + def.baseCostM);
        mv.marketing.awareness = SimMath.clamp(mv.marketing.awareness + def.awareGain * 0.65 * repeat, 0, 0.98);
      }
    }

    return SimResult.success(
      slot,
      '${def.label} live on "${slot.title}" (${SimMath.formatMoney(def.baseCostM)}). Awareness ${(slot.marketingAwareness * 100).round()}%.',
    );
  }

  /// Applies marketing decay & financial waste when a premiere is postponed by delays!
  static void applyDelayWaste(WorldState state, ProgrammingSlot slot, String reason) {
    if (slot.marketingSpendM <= 0) return;
    final waste = SimMath.round2(slot.marketingSpendM * 0.22);
    slot.marketingWasteM = SimMath.round2(slot.marketingWasteM + waste);
    slot.marketingAwareness = SimMath.round4(slot.marketingAwareness * 0.78);
    slot.marketingAnticipation = SimMath.round4(slot.marketingAnticipation * 0.74);
    if (slot.contentId > 0) {
      final ct = state.titleById(slot.contentId);
      if (ct != null) ct.marketingWasteM = SimMath.round2(ct.marketingWasteM + waste);
    }
    final plat = state.platformById(slot.platformId);
    if (plat != null && plat.ownerCompanyId == state.playerCompanyId) {
      state.emitNews(
        category: NewsCategory.productionDelay,
        headline: 'Delay wastes ${SimMath.formatMoney(waste)} marketing on "${slot.title}"',
        detail: reason,
        sourceEntityType: 'ott',
        sourceEntityId: '${plat.id}',
      );
    }
  }
}

/// Third-party commissioning engine: indie production companies genuinely
/// manufacture the movie or series via `MovieSystem` / `SeriesSystem` with
/// milestone payments, delays, overruns, bonuses, and cancellation risk!
class CommissionSystem {
  CommissionSystem._();

  static List<CompanyEntity> eligibleProducers(WorldState state, String commissioningCompanyId) =>
      state.companies
          .where((c) =>
              c.isActive &&
              c.id != commissioningCompanyId &&
              (c.kind == CompanyKind.indieProd ||
                  c.kind == CompanyKind.studio ||
                  c.kind == CompanyKind.distributor ||
                  c.kind == CompanyKind.conglomerate))
          .toList();

  static SimResult<CommissionContract> commissionMovie(
    WorldState state, {
    required int platformId,
    required String producerCompanyId,
    required String title,
    required String genreId,
    required MovieScale scale,
    required double budgetM,
    required int deliveryDeadlineDay,
    String language = 'English',
    double creativeControl = 0.65,
    double ownershipPct = 1.0,
    bool exclusive = true,
    List<String> territories = const ['ALL'],
    double performanceBonusM = 0.0,
    double bonusQualityThreshold = 78.0,
    bool applyLegacyCredit = false,
  }) {
    final plat = state.platformById(platformId);
    final producer = state.companyById(producerCompanyId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform unavailable.');
    final commissioner = state.companyById(plat.ownerCompanyId);
    if (commissioner == null || !commissioner.isActive) return const SimResult.failure('Commissioner unavailable.');
    if (producer == null || !producer.isActive || producer.id == commissioner.id) {
      return const SimResult.failure('Select an eligible independent production company.');
    }
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2) return const SimResult.failure('Enter a valid project title.');

    final sDef = ContentData.scaleDef(scale);
    final safeBudget = SimMath.round2(budgetM.clamp(sDef.minBudget, sDef.maxBudget));
    final ms0Amt = SimMath.round2(safeBudget * 0.25);
    final ms1Amt = SimMath.round2(safeBudget * 0.35);
    final ms2Amt = SimMath.round2(safeBudget - ms0Amt - ms1Amt);

    final creditUsed = applyLegacyCredit && state.legacyCreditsM > 0
        ? SimMath.round2(state.legacyCreditsM.clamp(0.0, ms0Amt))
        : 0.0;
    final cashNeeded = SimMath.round2(ms0Amt - creditUsed);

    if (commissioner.isPlayer && !state.sandboxMode && commissioner.cashM < cashNeeded) {
      return SimResult.failure('Milestone 1 (25%) requires ${SimMath.formatMoney(cashNeeded)}.');
    }

    // Fund producer via real MovieSystem.greenlightMovie (ensuring producer has enough cash for upfront!)
    final commId = state.ids.next();
    if (creditUsed > 0) state.legacyCreditsM = SimMath.round2(state.legacyCreditsM - creditUsed);
    if (cashNeeded > 0) {
      commissioner.ledger.spend(TxCategory.ottContentLicenseIn, cashNeeded, idempotencyKey: 'comm_ms_${commId}_0');
    }
    producer.ledger.earn(TxCategory.coFinance, ms0Amt, idempotencyKey: 'comm_ms_in_${commId}_0');

    final mRes = MovieSystem.greenlightMovie(
      state,
      companyId: producer.id,
      spec: MovieCreationSpec(
        title: cleanTitle,
        genreId: genreId,
        scale: scale,
        budgetM: safeBudget,
        language: language,
        homeMarketId: producer.homeMarketId,
        scriptQuality: SimMath.clamp(54 + creativeControl * 18 + state.rng.gauss(stdDev: 5.5), 34, 92),
        releaseStrategy: ReleaseStrategy.directToOtt,
        theatricalWindowDays: 0,
        targetMarkets: territories.contains('ALL') ? [producer.homeMarketId] : territories,
      ),
    );
    if (!mRes.ok || mRes.value == null) {
      // Revert Milestone 1 cleanly if MovieSystem rejected
      if (cashNeeded > 0) {
        commissioner.ledger.earn(TxCategory.otherOperating, cashNeeded, idempotencyKey: 'comm_rev_${commId}_0');
      }
      if (creditUsed > 0) state.legacyCreditsM = SimMath.round2(state.legacyCreditsM + creditUsed);
      producer.ledger.spend(TxCategory.otherOperating, ms0Amt, idempotencyKey: 'comm_rev_in_${commId}_0');
      return SimResult.failure(mRes.error);
    }

    final comm = CommissionContract(
      id: commId,
      commissioningCompanyId: commissioner.id,
      commissioningPlatformId: plat.id,
      producerCompanyId: producer.id,
      contentKind: 'movie',
      productionId: mRes.value!.id,
      title: cleanTitle,
      genreId: genreId,
      language: language,
      totalBudgetM: safeBudget,
      deliveryDeadlineDay: deliveryDeadlineDay <= state.calendar.dayIndex
          ? state.calendar.dayIndex + (sDef.preWeeks + sDef.shootWeeks + sDef.postWeeks) * 7 + 14
          : deliveryDeadlineDay,
      creativeControl: creativeControl,
      ownershipPct: ownershipPct,
      exclusive: exclusive,
      territories: territories,
      performanceBonusM: SimMath.round2(performanceBonusM.clamp(0.0, safeBudget * 0.5)),
      bonusQualityThreshold: bonusQualityThreshold.clamp(60.0, 92.0),
      createdDay: state.calendar.dayIndex,
      legacyCreditAppliedM: creditUsed,
      milestones: [
        CommissionMilestone(index: 0, label: 'Greenlight & Script (25%)', pctOfBudget: 0.25, amountM: ms0Amt, paid: true, paidDay: state.calendar.dayIndex),
        CommissionMilestone(index: 1, label: 'Principal Wrap (35%)', pctOfBudget: 0.35, amountM: ms1Amt),
        CommissionMilestone(index: 2, label: 'Final Delivery (40%)', pctOfBudget: 0.40, amountM: ms2Amt),
      ],
    );
    state.commissions.add(comm);

    if (commissioner.isPlayer) {
      state.emitNews(
        category: NewsCategory.upcomingRelease,
        headline: '${plat.name} commissions "$cleanTitle" from ${producer.name}',
        detail: '${SimMath.formatMoney(safeBudget)} across 3 milestones${creditUsed > 0 ? ' (${SimMath.formatMoney(creditUsed)} legacy credit applied)' : ''}.',
        sourceEntityType: 'ott',
        sourceEntityId: '${plat.id}',
      );
    }
    return SimResult.success(comm, 'Commissioned "$cleanTitle" (${producer.name} now producing).');
  }

  static SimResult<CommissionContract> commissionSeries(
    WorldState state, {
    required int platformId,
    required String producerCompanyId,
    required String title,
    required String genreId,
    required SeriesFormat format,
    required int episodeCount,
    required double budgetPerEpisodeM,
    required SeriesReleaseStrategy releaseStrategy,
    required int deliveryDeadlineDay,
    String language = 'English',
    double creativeControl = 0.65,
    double ownershipPct = 1.0,
    bool exclusive = true,
    List<String> territories = const ['ALL'],
    double performanceBonusM = 0.0,
    double bonusQualityThreshold = 78.0,
    bool applyLegacyCredit = false,
  }) {
    final plat = state.platformById(platformId);
    final producer = state.companyById(producerCompanyId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform unavailable.');
    final commissioner = state.companyById(plat.ownerCompanyId);
    if (commissioner == null || !commissioner.isActive) return const SimResult.failure('Commissioner unavailable.');
    if (producer == null || !producer.isActive || producer.id == commissioner.id) {
      return const SimResult.failure('Select an eligible independent production company.');
    }
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2) return const SimResult.failure('Enter a valid series title.');

    final eps = episodeCount.clamp(2, 16);
    final safeBudget = SimMath.round2(eps * budgetPerEpisodeM.clamp(0.4, 20.0));
    final ms0Amt = SimMath.round2(safeBudget * 0.25);
    final ms1Amt = SimMath.round2(safeBudget * 0.35);
    final ms2Amt = SimMath.round2(safeBudget - ms0Amt - ms1Amt);

    final creditUsed = applyLegacyCredit && state.legacyCreditsM > 0
        ? SimMath.round2(state.legacyCreditsM.clamp(0.0, ms0Amt))
        : 0.0;
    final cashNeeded = SimMath.round2(ms0Amt - creditUsed);

    if (commissioner.isPlayer && !state.sandboxMode && commissioner.cashM < cashNeeded) {
      return SimResult.failure('Milestone 1 (25%) requires ${SimMath.formatMoney(cashNeeded)}.');
    }

    final commId = state.ids.next();
    if (creditUsed > 0) state.legacyCreditsM = SimMath.round2(state.legacyCreditsM - creditUsed);
    if (cashNeeded > 0) {
      commissioner.ledger.spend(TxCategory.ottContentLicenseIn, cashNeeded, idempotencyKey: 'comm_ms_${commId}_0');
    }
    producer.ledger.earn(TxCategory.coFinance, ms0Amt, idempotencyKey: 'comm_ms_in_${commId}_0');

    final sRes = SeriesSystem.greenlightSeries(
      state,
      companyId: producer.id,
      title: cleanTitle,
      genreId: genreId,
      format: format,
      episodeCount: eps,
      budgetPerEpisodeM: budgetPerEpisodeM.clamp(0.4, 20.0),
      releaseStrategy: releaseStrategy,
      showrunnerId: 0,
      targetPlatformId: plat.id,
      language: language,
    );
    if (!sRes.ok || sRes.value == null) {
      if (cashNeeded > 0) {
        commissioner.ledger.earn(TxCategory.otherOperating, cashNeeded, idempotencyKey: 'comm_rev_${commId}_0');
      }
      if (creditUsed > 0) state.legacyCreditsM = SimMath.round2(state.legacyCreditsM + creditUsed);
      producer.ledger.spend(TxCategory.otherOperating, ms0Amt, idempotencyKey: 'comm_rev_in_${commId}_0');
      return SimResult.failure(sRes.error);
    }

    final comm = CommissionContract(
      id: commId,
      commissioningCompanyId: commissioner.id,
      commissioningPlatformId: plat.id,
      producerCompanyId: producer.id,
      contentKind: 'series',
      productionId: sRes.value!.id,
      title: cleanTitle,
      genreId: genreId,
      language: language,
      totalBudgetM: safeBudget,
      deliveryDeadlineDay: deliveryDeadlineDay <= state.calendar.dayIndex
          ? state.calendar.dayIndex + (eps * 5).clamp(28, 120) + 14
          : deliveryDeadlineDay,
      creativeControl: creativeControl,
      ownershipPct: ownershipPct,
      exclusive: exclusive,
      territories: territories,
      performanceBonusM: SimMath.round2(performanceBonusM.clamp(0.0, safeBudget * 0.5)),
      bonusQualityThreshold: bonusQualityThreshold.clamp(60.0, 92.0),
      createdDay: state.calendar.dayIndex,
      legacyCreditAppliedM: creditUsed,
      milestones: [
        CommissionMilestone(index: 0, label: 'Greenlight (25%)', pctOfBudget: 0.25, amountM: ms0Amt, paid: true, paidDay: state.calendar.dayIndex),
        CommissionMilestone(index: 1, label: 'Mid-Production (35%)', pctOfBudget: 0.35, amountM: ms1Amt),
        CommissionMilestone(index: 2, label: 'Series Delivery (40%)', pctOfBudget: 0.40, amountM: ms2Amt),
      ],
    );
    state.commissions.add(comm);
    return SimResult.success(comm, 'Commissioned series "$cleanTitle" from ${producer.name}.');
  }

  static SimResult<String> cancelCommission(WorldState state, int commissionId) {
    final cm = state.commissionById(commissionId);
    if (cm == null || cm.isCancelled || cm.isDelivered) {
      return const SimResult.failure('Commission cannot be cancelled.');
    }
    cm.status = 'cancelled';
    if (cm.contentKind == 'movie') {
      final m = state.movieById(cm.productionId);
      if (m != null && m.phase != ProductionPhase.released) {
        m.phase = ProductionPhase.cancelled;
      }
    } else {
      final s = state.seriesById(cm.productionId);
      if (s != null) s.status = 'cancelled';
    }
    for (final sl in state.programmingSlots) {
      if (!sl.launched &&
          ((sl.sourceType == ProgrammingSourceType.commission && sl.productionId == cm.id) ||
              (sl.productionId == cm.productionId &&
                  ((cm.contentKind == 'movie' && sl.sourceType == ProgrammingSourceType.movie) ||
                      (cm.contentKind == 'series' && sl.sourceType == ProgrammingSourceType.series))))) {
        sl.premiereStatus = PremiereStatus.cancelled;
        sl.deliveryStatus = DeliveryStatus.cancelled;
        sl.failureReason = 'Commissioned production cancelled.';
      }
    }
    return SimResult.success(cm.title, 'Cancelled commission "${cm.title}" (pending milestones halted).');
  }

  /// Daily sync between contracted productions, milestones, delays, overruns & delivery.
  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final cm in state.commissions) {
      if (cm.isCancelled || cm.isDelivered) continue;
      final commissioner = state.companyById(cm.commissioningCompanyId);
      final producer = state.companyById(cm.producerCompanyId);
      final plat = state.platformById(cm.commissioningPlatformId);
      if (commissioner == null || producer == null || plat == null || !plat.active) {
        cm.status = 'cancelled';
        continue;
      }

      if (cm.contentKind == 'movie') {
        final m = state.movieById(cm.productionId);
        if (m == null || m.phase == ProductionPhase.cancelled) {
          cm.status = 'cancelled';
          continue;
        }
        cm.overrunIncurredM = m.overrunM;

        // Milestone 1 on wrap into post-production
        if (!cm.milestones[1].paid &&
            (m.phase == ProductionPhase.postProduction || m.phase == ProductionPhase.ready || m.phase == ProductionPhase.released)) {
          _payMilestone(state, cm, 1, commissioner, producer);
        }

        // Delay detection
        if (!m.postProduction.finalDelivered && (today > cm.deliveryDeadlineDay || m.delaysDays > 0)) {
          if (cm.status != 'delayed') {
            cm.status = 'delayed';
            if (commissioner.isPlayer) {
              state.emitNews(
                category: NewsCategory.productionDelay,
                headline: 'Commissioned film "${cm.title}" delayed',
                detail: '${producer.name} missed delivery target (${m.delaysDays}d delay). Scheduled premieres may slip.',
                sourceEntityType: 'ott',
                sourceEntityId: '${plat.id}',
              );
            }
          }
        }

        // Final delivery -> pay Milestone 2, register canonical ContentTitle & rights contract
        if (m.postProduction.finalDelivered && !cm.isDelivered) {
          _payMilestone(state, cm, 2, commissioner, producer);
          final existing = state.titles.where((t) => t.sourceMovieId == m.id).toList();
          final ct = existing.isNotEmpty
              ? existing.first
              : ContentTitle(
                  id: state.ids.next(),
                  title: m.title,
                  contentType: m.genreId == 'documentary'
                      ? ContentType.documentary
                      : (m.genreId == 'animation' ? ContentType.animation : ContentType.movie),
                  ownerCompanyId: cm.ownershipPct >= 0.99 ? commissioner.id : producer.id,
                  productionCompanyId: producer.id,
                  releaseDay: today,
                  genreId: m.genreId,
                  language: m.language,
                  availableTerritories: List.of(cm.territories),
                  quality: m.qualityOverall,
                  audienceDemand: SimMath.round1(SimMath.clamp(m.audienceScore * 0.85, 15, 96)),
                  catalogValueM: SimMath.round2(cm.totalBudgetM * 0.72),
                  isOriginal: true,
                  isCoProduction: cm.ownershipPct < 0.99,
                  sourceMovieId: m.id,
                  sourceCommissionId: cm.id,
                  productionOrAcqCostM: cm.totalBudgetM,
                  isDelivered: true,
                  runtimeHours: 2.0,
                );
          if (existing.isEmpty) state.registerTitle(ct);
          ct.isDelivered = true;
          ct.sourceCommissionId = cm.id;

          final scope = cm.ownershipPct >= 0.99
              ? RightsScope.permanentOwnership
              : (cm.exclusive ? RightsScope.exclusiveWorldwide : RightsScope.nonExclusive);
          final duration = cm.ownershipPct >= 0.99 ? 0 : 1095;
          final lic = RightsSystem.executeLicense(
            state: state,
            titleId: ct.id,
            licenseePlatformId: plat.id,
            scope: scope,
            territories: cm.territories,
            durationDays: duration,
            feeUpfrontM: 0.0, // paid through milestones!
          );
          cm.contentTitleId = ct.id;
          cm.licenseContractId = lic.value?.id ?? 0;
          cm.deliveredDay = today;
          cm.status = 'delivered';

          // Optional performance bonus for hitting quality bar
          if (cm.performanceBonusM > 0 && !cm.bonusPaid && m.qualityOverall >= cm.bonusQualityThreshold) {
            if (commissioner.ledger.spend(TxCategory.ottContentLicenseIn, cm.performanceBonusM, idempotencyKey: 'comm_bon_${cm.id}')) {
              producer.ledger.earn(TxCategory.coFinance, cm.performanceBonusM, idempotencyKey: 'comm_bon_in_${cm.id}');
              cm.bonusPaid = true;
            }
          }

          // Update any tentative calendar slot waiting on this commission!
          for (final sl in state.programmingSlots) {
            if (!sl.launched &&
                sl.sourceType == ProgrammingSourceType.commission &&
                sl.productionId == cm.id) {
              sl.contentId = ct.id;
              sl.contractId = cm.licenseContractId;
              sl.deliveryStatus = DeliveryStatus.delivered;
              sl.premiereStatus = PremiereStatus.confirmed;
              sl.failureReason = '';
            }
          }
          if (commissioner.isPlayer) {
            state.emitNews(
              category: NewsCategory.streamingMilestone,
              headline: 'Commissioned film "${cm.title}" delivered!',
              detail: 'Final quality ${m.qualityOverall.round()}/100. Ready to premiere on ${plat.name}.',
              sourceEntityType: 'ott',
              sourceEntityId: '${plat.id}',
            );
          }
        }
      } else {
        final s = state.seriesById(cm.productionId);
        final sn = s?.currentSeason;
        if (s == null || sn == null || s.status == 'cancelled') {
          cm.status = 'cancelled';
          continue;
        }
        if (!cm.milestones[1].paid && sn.productionDaysLeft <= (sn.episodeCount * 2.5).ceil()) {
          _payMilestone(state, cm, 1, commissioner, producer);
        }
        if (sn.phase == ProductionPhase.ready || sn.phase == ProductionPhase.released) {
          _payMilestone(state, cm, 2, commissioner, producer);
          final existing = state.titles.where((t) => t.sourceSeriesId == s.id).toList();
          if (existing.isNotEmpty) {
            cm.contentTitleId = existing.first.id;
            existing.first.sourceCommissionId = cm.id;
            existing.first.productionOrAcqCostM = cm.totalBudgetM;
            existing.first.isDelivered = true;
          }
          cm.deliveredDay = today;
          cm.status = 'delivered';
          for (final sl in state.programmingSlots) {
            if (!sl.launched &&
                sl.sourceType == ProgrammingSourceType.commission &&
                sl.productionId == cm.id) {
              sl.contentId = cm.contentTitleId;
              sl.deliveryStatus = DeliveryStatus.delivered;
              sl.premiereStatus = PremiereStatus.confirmed;
            }
          }
        }
      }
    }
  }

  static void _payMilestone(
    WorldState state,
    CommissionContract cm,
    int index,
    CompanyEntity commissioner,
    CompanyEntity producer,
  ) {
    final ms = cm.milestones[index];
    if (ms.paid) return;
    if (commissioner.ledger.spend(TxCategory.ottContentLicenseIn, ms.amountM, idempotencyKey: 'comm_ms_${cm.id}_$index')) {
      producer.ledger.earn(TxCategory.coFinance, ms.amountM, idempotencyKey: 'comm_ms_in_${cm.id}_$index');
      ms.paid = true;
      ms.paidDay = state.calendar.dayIndex;
    }
  }
}

/// Legitimate Live Event / Sports Broadcasting Rights system.
class BroadcastRightsSystem {
  BroadcastRightsSystem._();

  static SimResult<BroadcastEventRight> acquireBroadcastRights(
    WorldState state, {
    required int platformId,
    required String eventTitle,
    required String eventKind, // sports, concert, standup, awards
    required int eventDay,
    required double rightsFeeM,
    required double ppvPriceUsd,
    List<String> territories = const ['ALL'],
    bool exclusive = true,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform not active.');
    final comp = state.companyById(plat.ownerCompanyId)!;
    final cleanTitle = eventTitle.trim();
    if (cleanTitle.length < 2) return const SimResult.failure('Enter an event title.');
    final fee = SimMath.round2(rightsFeeM.clamp(1.0, 120.0));
    if (eventDay < state.calendar.dayIndex) {
      return const SimResult.failure('Broadcast event date must be today or later.');
    }
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < fee) {
      return SimResult.failure('Broadcast rights require ${SimMath.formatMoney(fee)}.');
    }
    final evId = state.ids.next();
    final key = 'bcast_fee_${plat.id}_${eventDay}_$cleanTitle';
    if (!comp.ledger.spend(TxCategory.ottContentLicenseIn, fee, idempotencyKey: key)) {
      return const SimResult.failure('Rights for this exact broadcast were already acquired.');
    }

    final genre = eventKind == 'standup' ? 'comedy' : (eventKind == 'sports' ? 'action' : 'musical');
    final ct = ContentTitle(
      id: state.ids.next(),
      title: cleanTitle,
      contentType: eventKind == 'sports'
          ? ContentType.sportsBroadcast
          : (eventKind == 'standup' ? ContentType.standup : ContentType.liveEvent),
      ownerCompanyId: comp.id,
      productionCompanyId: comp.id,
      releaseDay: eventDay,
      genreId: genre,
      language: plat.supportedLanguages.isEmpty ? 'English' : plat.supportedLanguages.first,
      availableTerritories: List.of(territories),
      quality: SimMath.round1(SimMath.clamp(60 + fee * 0.65 + state.rng.gauss(stdDev: 5.0), 48, 92)),
      audienceDemand: SimMath.round1(SimMath.clamp(eventKind == 'sports' ? 76 : 62, 40, 95)),
      catalogValueM: SimMath.round2(fee * 0.65),
      isOriginal: false,
      isDelivered: true,
      premiereExecuted: false,
      productionOrAcqCostM: fee,
      sourceBroadcastEventId: evId,
      runtimeHours: eventKind == 'sports' ? 3.0 : 2.0,
    );
    state.registerTitle(ct);

    final lc = LicenseContract(
      id: state.ids.next(),
      titleId: ct.id,
      licensorCompanyId: comp.id,
      licenseePlatformId: plat.id,
      licenseeCompanyId: comp.id,
      scope: exclusive ? RightsScope.exclusiveWorldwide : RightsScope.nonExclusive,
      territories: List.of(territories),
      startDay: state.calendar.dayIndex,
      expiryDay: eventDay + 180,
      feeUpfrontM: fee,
    );
    state.contracts.add(lc);

    final ev = BroadcastEventRight(
      id: evId,
      platformId: plat.id,
      ownerCompanyId: comp.id,
      title: cleanTitle,
      eventKind: eventKind,
      genreId: genre,
      contractStartDay: state.calendar.dayIndex,
      eventDay: eventDay,
      expiryDay: eventDay + 180,
      rightsFeeM: fee,
      ppvPriceUsd: SimMath.round2(ppvPriceUsd.clamp(4.0, 49.0)),
      exclusive: exclusive,
      territories: territories,
      contentTitleId: ct.id,
      licenseContractId: lc.id,
    );
    state.broadcastRights.add(ev);

    return SimResult.success(ev, 'Acquired broadcast rights to "$cleanTitle" (${SimMath.formatMoney(fee)}).');
  }

  /// Executes a live broadcast event ONCE when its validated premiere runs.
  static ({double ppvRevM, double viewersM, double subLiftM, String summary}) executeBroadcast(
    WorldState state,
    BroadcastEventRight ev,
  ) {
    if (ev.aired) {
      return (ppvRevM: 0.0, viewersM: 0.0, subLiftM: 0.0, summary: 'Already aired.');
    }
    final plat = state.platformById(ev.platformId);
    final comp = plat != null ? state.companyById(plat.ownerCompanyId) : null;
    final ct = state.titleById(ev.contentTitleId);
    if (plat == null || comp == null || ct == null) {
      return (ppvRevM: 0.0, viewersM: 0.0, subLiftM: 0.0, summary: 'Missing event party.');
    }

    ev.aired = true;
    final baseUsersM = plat.totalPaidSubscribersM + plat.totalFreeUsersM * 0.35;
    final buyRate = switch (ev.eventKind) {
      'sports' => 0.11,
      'concert' => 0.085,
      'standup' => 0.055,
      _ => 0.065,
    };
    final buysM = SimMath.round4(
      (baseUsersM * buyRate * (14.0 / ev.ppvPriceUsd.clamp(4.0, 49.0)) * state.rng.rangeDouble(0.82, 1.18))
          .clamp(0.02, 18.0),
    );
    final grossRevM = SimMath.round2(buysM * ev.ppvPriceUsd.clamp(4.0, 49.0));
    comp.ledger.earn(
      TxCategory.ottPpvTvod,
      grossRevM,
      idempotencyKey: 'ppv_rev_${plat.id}_${ev.id}',
    );
    ev.ppvRevenueM = grossRevM;
    ev.viewersM = buysM;
    ev.watchHoursM = SimMath.round4(buysM * ct.runtimeHours);
    ct.totalViewsM = SimMath.round4(ct.totalViewsM + buysM);
    ct.uniqueViewersM = SimMath.round4(ct.uniqueViewersM + buysM);
    ct.firstDayViewersM = buysM;
    ct.totalWatchHoursM = SimMath.round4(ct.totalWatchHoursM + ev.watchHoursM);
    ct.licensingIncomeM = SimMath.round2(ct.licensingIncomeM + grossRevM);
    ct.premiereExecuted = true;
    ct.premiereDayActual = state.calendar.dayIndex;

    final impact = OttAudienceEngine.evaluatePremiereImpact(
      state,
      platform: plat,
      title: ct,
      eligibleTerritories: ev.territories,
      isExclusive: ev.exclusive,
      marketingAwareness: 0.48,
      marketingAnticipation: 0.56,
    );
    plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + impact.estimatedNewSubsM);
    plat.lastMajorPremiereDay = state.calendar.dayIndex;
    ct.estimatedSubsAcquiredM = SimMath.round4(ct.estimatedSubsAcquiredM + impact.estimatedNewSubsM);

    return (
      ppvRevM: grossRevM,
      viewersM: buysM,
      subLiftM: impact.estimatedNewSubsM,
      summary: 'PPV ${SimMath.formatMoney(grossRevM)} · ${SimMath.formatMillions(buysM)} viewers · ${impact.explanation}',
    );
  }
}

/// Individual title performance & non-additive attribution reporter (§13).
class ContentPerformanceSystem {
  ContentPerformanceSystem._();

  static TitlePerformanceReport reportForTitle(
    WorldState state,
    int titleId, {
    int platformId = 0,
  }) {
    final ct = state.titleById(titleId);
    if (ct == null) {
      return const TitlePerformanceReport(
        titleId: 0,
        title: 'Unknown',
        contentTypeLabel: 'Unknown',
        productionOrAcqCostM: 0,
        marketingSpendM: 0,
        marketingWasteM: 0,
        licensingIncomeM: 0,
        amortizedCostM: 0,
        directAdContributionM: 0,
        uniqueViewersM: 0,
        firstDayViewersM: 0,
        firstWeekViewersM: 0,
        totalWatchHoursM: 0,
        completionRate: 0,
        repeatViewsM: 0,
        episodeDropOffPct: 0,
        regionalPopularity: {},
        estimatedSubsAcquiredM: 0,
        estimatedSubsRetainedM: 0,
        estimatedSubRevenueAttributionM: 0,
        estimatedRoiPct: 0,
        attributionDisclaimer: 'Title not found.',
        renewalRecommendation: '',
        renewalReason: '',
      );
    }

    // Derive cost from linked movie/series/commission/contract if not stamped yet
    var baseCost = ct.productionOrAcqCostM;
    var mktSpend = ct.marketingSpendM;
    var licInc = ct.licensingIncomeM;
    var dropOff = ct.episodeDropOffPct;
    var renewalRec = '';
    var renewalRsn = '';

    if (ct.sourceMovieId > 0) {
      final m = state.movieById(ct.sourceMovieId);
      if (m != null) {
        if (baseCost <= 0) baseCost = m.totalCostM;
        mktSpend = mktSpend > m.marketing.spendM ? mktSpend : m.marketing.spendM;
        licInc = SimMath.round2(licInc + m.ancillaryRevenueTotalM + m.directOttRevenueM);
      }
    }
    if (ct.sourceSeriesId > 0) {
      final s = state.seriesById(ct.sourceSeriesId);
      if (s != null) {
        if (baseCost <= 0) baseCost = s.lifetimeCostM;
        licInc = SimMath.round2(licInc + s.lifetimeRevenueM);
        final sn = s.currentSeason;
        if (sn != null) {
          dropOff = SimMath.round1((1.0 - sn.seasonRetention) * 100.0);
          if (sn.allEpisodesAired) {
            if (sn.renewalDemand >= 0.72 && s.avgQuality >= 72) {
              renewalRec = 'renew';
              renewalRsn = 'Strong renewal demand (${(sn.renewalDemand * 100).round()}%) & Q${s.avgQuality.round()} qualify for S${sn.seasonNumber + 1} / spin-off.';
            } else if (sn.renewalDemand >= 0.48) {
              renewalRec = 'watch';
              renewalRsn = 'Moderate retention (${(sn.seasonRetention * 100).round()}%); weigh S${sn.seasonNumber + 1} budget carefully.';
            } else {
              renewalRec = 'cancel';
              renewalRsn = 'Low retention (${(sn.seasonRetention * 100).round()}%) and weak renewal demand (${(sn.renewalDemand * 100).round()}%).';
            }
          }
        }
      }
    }
    if (baseCost <= 0) {
      final cMatch = state.contracts
          .where((c) => c.titleId == ct.id && (platformId <= 0 || c.licenseePlatformId == platformId))
          .toList();
      if (cMatch.isNotEmpty) {
        baseCost = cMatch.fold(0.0, (s, c) => s + c.feeUpfrontM);
      }
    }

    final totalCost = (baseCost + mktSpend).clamp(0.1, 10000.0);
    final estTotalValue =
        licInc + ct.estimatedAdContributionM + ct.estimatedSubRevAttributionM;
    final roiPct = SimMath.round1(((estTotalValue - totalCost) / totalCost) * 100.0);

    return TitlePerformanceReport(
      titleId: ct.id,
      title: ct.title,
      contentTypeLabel: ct.contentType.label,
      productionOrAcqCostM: SimMath.round2(baseCost),
      marketingSpendM: SimMath.round2(mktSpend),
      marketingWasteM: SimMath.round2(ct.marketingWasteM),
      licensingIncomeM: SimMath.round2(licInc),
      amortizedCostM: SimMath.round2(ct.amortizedCostM > 0 ? ct.amortizedCostM : baseCost * 0.28),
      directAdContributionM: SimMath.round2(ct.estimatedAdContributionM),
      uniqueViewersM: SimMath.round4(ct.uniqueViewersM > 0 ? ct.uniqueViewersM : ct.totalViewsM * 0.72),
      firstDayViewersM: SimMath.round4(ct.firstDayViewersM),
      firstWeekViewersM: SimMath.round4(ct.firstWeekViewersM),
      totalWatchHoursM: SimMath.round4(ct.totalWatchHoursM),
      completionRate: ct.completionRate,
      repeatViewsM: SimMath.round4(ct.repeatViewsM),
      episodeDropOffPct: dropOff,
      regionalPopularity: Map.of(ct.regionalPopularity),
      estimatedSubsAcquiredM: SimMath.round4(ct.estimatedSubsAcquiredM),
      estimatedSubsRetainedM: SimMath.round4(ct.estimatedSubsRetainedM),
      estimatedSubRevenueAttributionM: SimMath.round2(ct.estimatedSubRevAttributionM),
      estimatedRoiPct: roiPct,
      attributionDisclaimer:
          'Estimated subscription attribution is non-additive watch-time allocation and is NOT booked separately from platform subscription revenue.',
      renewalRecommendation: renewalRec,
      renewalReason: renewalRsn,
    );
  }
}

/// Extension helpers so OTT Content Studio reuses `MovieSystem` & `SeriesSystem`.
class OttContentStudio {
  OttContentStudio._();

  static SimResult<MovieEntity> produceOriginalMovie(
    WorldState state, {
    required MovieCreationSpec spec,
  }) =>
      MovieSystem.greenlightMovie(
        state,
        companyId: state.playerCompanyId,
        spec: spec,
      );

  static SimResult<MovieEntity> produceDocumentaryOrAnimation(
    WorldState state, {
    required String title,
    required String genreId, // 'documentary' or 'animation'
    required MovieScale scale,
    required double budgetM,
    required String language,
    required ReleaseStrategy releaseStrategy,
  }) =>
      MovieSystem.greenlightMovie(
        state,
        companyId: state.playerCompanyId,
        spec: MovieCreationSpec(
          title: title,
          genreId: genreId,
          scale: scale,
          budgetM: budgetM,
          language: language,
          homeMarketId: state.primaryMarketId,
          releaseStrategy: releaseStrategy,
          theatricalWindowDays: releaseStrategy == ReleaseStrategy.directToOtt ? 0 : 45,
        ),
      );
}
