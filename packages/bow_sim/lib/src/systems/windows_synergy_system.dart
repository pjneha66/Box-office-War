/// Connected Movie ↔ OTT Release Window Waterfall & Synergy System.
///
/// Handles PVOD, Pay-1, Pay-2, Physical Media, TV Syndication (with strict
/// single-payout idempotency keys — fixes v48.4's double Pay-1 bug!), and
/// Series → Movie spin-offs.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/world_state.dart';
import 'content_lifecycle_system.dart';
import 'movie_system.dart';
import 'rights_system.dart';

class WindowsSynergySystem {
  WindowsSynergySystem._();

  /// Daily check for post-theatrical ancillary windows (PVOD, Pay-1, Physical, Pay-2).
  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final m in state.movies) {
      if (m.phase != ProductionPhase.released || m.inTheaters) continue;
      if (m.releaseStrategy == ReleaseStrategy.directToOtt) continue;
      final comp = state.companyById(m.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;

      // 1. PVOD Window (opens exactly after theatricalWindowDays)
      if (m.pvodWindowStartDay > 0 && today >= m.pvodWindowStartDay && m.pvodRevenueM <= 0) {
        final windowFactor = SimMath.clamp(1.18 - m.theatricalWindowDays / 220.0, 0.72, 1.18);
        final pvod = SimMath.round2(
          (m.worldwideGrossM * 0.045 * windowFactor * (0.65 + m.audienceScore / 130.0))
              .clamp(0.15, 65.0),
        );
        if (comp.ledger.earn(TxCategory.pvod, pvod, idempotencyKey: 'pvod_${m.id}')) {
          m.pvodRevenueM = pvod;
          m.ancillaryRevenueTotalM = SimMath.round2(m.ancillaryRevenueTotalM + pvod);
        }
      }

      // 2. Physical Media / Collector Editions (90 days after theatrical close)
      if (!m.physicalReleased && m.theatricalClosedDay > 0 && today >= m.theatricalClosedDay + 90) {
        final phys = SimMath.round2(
          (m.worldwideGrossM * 0.022 * (m.audienceScore >= 72 ? 1.45 : 0.85))
              .clamp(0.08, 28.0),
        );
        if (comp.ledger.earn(TxCategory.physicalMedia, phys, idempotencyKey: 'phys_${m.id}')) {
          m.physicalReleased = true;
          m.physicalRevenueM = phys;
          m.ancillaryRevenueTotalM = SimMath.round2(m.ancillaryRevenueTotalM + phys);
        }
      }

      // 3. Auto-offer Pay-1 decision once (no double payout!) for player movies
      if (!m.pay1Paid && m.theatricalClosedDay > 0 && today >= m.theatricalClosedDay + m.theatricalWindowDays + 14) {
        final title = state.titles.where((t) => t.sourceMovieId == m.id).toList();
        if (title.isEmpty) continue;
        final ct = title.first;
        // Skip if already exclusively licensed to a platform
        final hasActiveExcl = state.contracts.any((c) => c.active && c.titleId == ct.id && c.isExclusive);
        if (hasActiveExcl) {
          m.pay1Paid = true;
          continue;
        }
        // AI auto-picks based on whether it owns a streamer
        if (!comp.isPlayer) {
          final ownPlats = state.platformsOwnedBy(comp.id);
          if (ownPlats.isNotEmpty) {
            retainMovieOnOwnStreamer(state, movieId: m.id, platformId: ownPlats.first.id);
          } else {
            sellPay1Rights(state, movieId: m.id);
          }
        }
      }

      // 4. Pay-2 / TV Syndication (2 years post theatrical)
      if (!m.pay2Paid && m.theatricalClosedDay > 0 && today >= m.theatricalClosedDay + 540) {
        final pay2 = SimMath.round2((m.worldwideGrossM * 0.028).clamp(0.15, 22.0));
        if (comp.ledger.earn(TxCategory.pay2Rights, pay2, idempotencyKey: 'pay2_${m.id}')) {
          m.pay2Paid = true;
          m.syndicationRevenueM = SimMath.round2(m.syndicationRevenueM + pay2);
          m.ancillaryRevenueTotalM = SimMath.round2(m.ancillaryRevenueTotalM + pay2);
        }
      }
    }
  }

  /// Option A: Sell exclusive Pay-1 streaming rights for immediate cash.
  static SimResult<double> sellPay1Rights(WorldState state, {required int movieId}) {
    final m = state.movieById(movieId);
    if (m == null || m.pay1Paid) {
      return const SimResult.failure('Pay-1 rights already settled or movie not found.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    final titles = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    if (titles.isEmpty) return const SimResult.failure('Catalog title missing.');
    final ct = titles.first;

    // Pick highest-capacity third-party platform as Pay-1 buyer
    final buyers = state.platforms
        .where((p) => p.active && p.ownerCompanyId != comp.id)
        .toList()
      ..sort((a, b) => b.totalPaidSubscribersM.compareTo(a.totalPaidSubscribersM));
    final outDeal = RightsSystem.activeOutputDealFor(state, comp.id);
    final dealPlat = outDeal != null ? state.platformById(outDeal.platformId) : null;
    final buyerPlat = (dealPlat != null && dealPlat.active)
        ? dealPlat
        : (buyers.isEmpty ? null : buyers.first);
    final outMult = outDeal != null ? outDeal.fixedMult : 1.0;
    final fee = SimMath.round2(
      ((m.worldwideGrossM * 0.085) + (m.budgetM * 0.16) * (0.65 + m.qualityOverall / 120.0)) *
          outMult,
    ).clamp(0.6, 150.0).toDouble();
    if (outDeal != null) {
      outDeal.titlesRemaining--;
      if (outDeal.titlesRemaining <= 0) outDeal.active = false;
    }
    if (buyerPlat != null) {
      final res = RightsSystem.executeLicense(
        state: state,
        titleId: ct.id,
        licenseePlatformId: buyerPlat.id,
        scope: RightsScope.firstWindow,
        territories: const ['ALL'],
        durationDays: 540,
        feeUpfrontM: fee,
      );
      if (!res.ok) return SimResult.failure(res.error);
    } else {
      comp.ledger.earn(TxCategory.pay1Rights, fee, idempotencyKey: 'pay1_${m.id}');
    }
    m.pay1Paid = true;
    m.ancillaryRevenueTotalM = SimMath.round2(m.ancillaryRevenueTotalM + fee);
    if (comp.isPlayer) {
      state.emitNews(
        category: NewsCategory.streamingMilestone,
        headline: '"${m.title}" Pay-1 window sold for ${SimMath.formatMoney(fee)}',
        detail: 'Immediate cash secured${buyerPlat != null ? ' from ${buyerPlat.name}' : ''}; exclusive streaming rights held for 18 months.',
        sourceEntityType: 'movie',
        sourceEntityId: '${m.id}',
      );
    }
    return SimResult.success(fee, 'Sold Pay-1 rights for ${SimMath.formatMoney(fee)}.');
  }

  /// Option B: Retain theatrical hit EXCLUSIVELY on player's own OTT platform
  /// (forgoes upfront Pay-1 cash to drive real subscriber acquisition & lower churn!).
  static SimResult<double> retainMovieOnOwnStreamer(
    WorldState state, {
    required int movieId,
    required int platformId,
  }) {
    final m = state.movieById(movieId);
    final plat = state.platformById(platformId);
    if (m == null || plat == null || m.pay1Paid) {
      return const SimResult.failure('Cannot place on platform (already settled or invalid).');
    }
    final titles = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    if (titles.isEmpty) return const SimResult.failure('Catalog title missing.');
    final ct = titles.first;
    final res = RightsSystem.executeLicense(
      state: state,
      titleId: ct.id,
      licenseePlatformId: plat.id,
      scope: RightsScope.firstWindow,
      territories: const ['ALL'],
      durationDays: 730,
      feeUpfrontM: 0,
    );
    if (!res.ok) return SimResult.failure(res.error);

    final impact = OttAudienceEngine.evaluatePremiereImpact(
      state,
      platform: plat,
      title: ct,
      eligibleTerritories: ct.availableTerritories,
      isExclusive: true,
      marketingAwareness: m.marketing.awareness,
      marketingAnticipation: SimMath.clamp(m.audienceScore / 110.0, 0.2, 0.9),
      talentStarPowerSum: m.leadCastIds.map(state.talentById).where((t) => t != null).fold(0.0, (s, t) => s + t!.starPower),
      franchiseMultiplier: m.franchiseId > 0 ? (state.franchiseById(m.franchiseId)?.boxOfficeMultiplier ?? 1.0) : 1.0,
    );
    final subLift = impact.estimatedNewSubsM;
    plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + subLift);
    plat.lastMajorPremiereDay = state.calendar.dayIndex;
    ct.premiereExecuted = true;
    ct.premiereDayActual = state.calendar.dayIndex;
    ct.estimatedSubsAcquiredM = SimMath.round4(ct.estimatedSubsAcquiredM + subLift);
    m.pay1Paid = true;
    m.directOttPlatformId = plat.id;
    m.directOttSubsAddedM = SimMath.round4(m.directOttSubsAddedM + subLift);

    if (plat.ownerCompanyId == state.playerCompanyId) {
      state.emitNews(
        category: NewsCategory.streamingMilestone,
        headline: '"${m.title}" lands exclusively on ${plat.name}',
        detail: impact.explanation,
        sourceEntityType: 'ott',
        sourceEntityId: '${plat.id}',
      );
    }
    return SimResult.success(subLift, 'Retained on ${plat.name} (${impact.explanation}).');
  }

  /// Launches a movie spin-off directly from a successful streaming series!
  static SimResult<MovieEntity> greenlightSeriesSpinoff(
    WorldState state, {
    required int seriesId,
    required String movieTitle,
    required MovieScale scale,
    required double budgetM,
  }) {
    final s = state.seriesById(seriesId);
    if (s == null) return const SimResult.failure('Series not found.');
    return MovieSystem.greenlightMovie(
      state,
      companyId: s.ownerCompanyId,
      spec: MovieCreationSpec(
        title: movieTitle,
        genreId: s.genreId,
        scale: scale,
        budgetM: budgetM,
        originSource: OriginSourceType.spinOff,
        scriptQuality: SimMath.clamp(s.avgQuality + 4.0, 48, 94),
        franchiseId: s.franchiseId,
        parentContentId: s.id,
        language: s.language,
      ),
    );
  }
}
