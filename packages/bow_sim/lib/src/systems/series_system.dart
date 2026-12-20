/// Television & Web Series Production System.
/// Supports pilots, limited series, multi-season, anthology, procedural, sitcom,
/// reality, docuseries, animation, and movie spin-offs with individual episode
/// tracking, release strategies (weekly, binge, two-part, multi-launch, event),
/// drop-off curves, completion rates, renewals, cancellations, and revivals.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/rights.dart';
import '../models/series.dart';
import '../models/world_state.dart';
import 'audience_cohort_system.dart';
import 'content_lifecycle_system.dart';
import 'rights_system.dart';
import 'rules_ott.dart';

class SeriesSystem {
  SeriesSystem._();

  static SimResult<SeriesEntity> greenlightSeries(
    WorldState state, {
    required String companyId,
    required String title,
    required String genreId,
    required SeriesFormat format,
    required int episodeCount,
    required double budgetPerEpisodeM,
    required SeriesReleaseStrategy releaseStrategy,
    required int showrunnerId,
    List<int> recurringCastIds = const [],
    int targetPlatformId = 0,
    bool seasonCliffhanger = true,
    String language = 'English',
    int franchiseId = 0,
    int parentMovieId = 0,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company not active.');
    }
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2) return const SimResult.failure('Enter a valid series title.');
    final eps = episodeCount.clamp(1, 24);
    final totalBudget = SimMath.round2(eps * budgetPerEpisodeM.clamp(0.3, 35.0));
    final upfront = SimMath.round2(totalBudget * 0.25);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < upfront) {
      return SimResult.failure('Season 1 greenlight requires ${SimMath.formatMoney(upfront)} upfront.');
    }

    final showrunner = state.talentById(showrunnerId);
    if (showrunner != null && (showrunner.retired || showrunner.injuryDaysLeft > 0 || !showrunner.isAvailableOn(state.calendar.dayIndex))) {
      return SimResult.failure('${showrunner.name} is currently unavailable to showrun.');
    }
    if (showrunner != null &&
        showrunner.contractedCompanyId.isNotEmpty &&
        showrunner.contractedCompanyId != comp.id &&
        showrunner.contractProjectsLeft > 0) {
      return SimResult.failure('${showrunner.name} is under exclusive contract elsewhere.');
    }
    final validCast = <dynamic>[];
    for (final cid in recurringCastIds) {
      final ct = state.talentById(cid);
      if (ct == null || ct.retired || ct.injuryDaysLeft > 0 || !ct.isAvailableOn(state.calendar.dayIndex)) {
        continue;
      }
      if (ct.contractedCompanyId.isNotEmpty && ct.contractedCompanyId != comp.id && ct.contractProjectsLeft > 0) {
        continue;
      }
      validCast.add(ct);
    }
    final writersRoom = SimMath.round1(
      SimMath.clamp(52 + (showrunner?.skill ?? 58) * 0.42 + state.rng.gauss(stdDev: 4.0), 30, 96),
    );
    final castSkill = validCast.isEmpty
        ? 58.0
        : validCast.fold(0.0, (s, t) => s + (t.skill as double)) / validCast.length;
    final budgetFactor = (budgetPerEpisodeM / 4.5).clamp(0.65, 1.35);
    final seasonQuality = SimMath.round1(
      SimMath.clamp(writersRoom * 0.48 + castSkill * 0.34 + budgetFactor * 12.0 + state.rng.gauss(stdDev: 4.0), 25, 97),
    );

    final id = state.ids.next();
    comp.ledger.spend(TxCategory.seriesProduction, upfront, idempotencyKey: 'ser_${id}_s1_up');
    final shootDays = (eps * 5).clamp(21, 90);
    if (showrunner != null) {
      showrunner.bookedUntilDay = state.calendar.dayIndex + shootDays;
      showrunner.bookedProjectTitle = cleanTitle;
    }
    for (final ct in validCast) {
      ct.bookedUntilDay = state.calendar.dayIndex + shootDays;
      ct.bookedProjectTitle = cleanTitle;
    }

    final season = SeasonRecord(
      seasonNumber: 1,
      episodeCount: eps,
      totalBudgetM: totalBudget,
      writersRoomSkill: writersRoom,
      showrunnerId: showrunnerId,
      releaseStrategy: releaseStrategy,
      phase: ProductionPhase.shooting,
      productionDaysLeft: (eps * 5).clamp(21, 90),
      quality: seasonQuality,
      hasSeasonCliffhanger: seasonCliffhanger,
      spentM: upfront,
      episodes: _buildEpisodes(eps, cleanTitle, budgetPerEpisodeM, seasonQuality, showrunnerId, seasonCliffhanger),
    );

    final series = SeriesEntity(
      id: id,
      ownerCompanyId: comp.id,
      title: cleanTitle,
      genreId: genreId,
      format: format,
      language: language,
      targetPlatformId: targetPlatformId,
      franchiseId: franchiseId,
      parentMovieId: parentMovieId,
      buzz: 0.65,
      lifetimeCostM: upfront,
      recurringCastIds: recurringCastIds,
      seasons: [season],
    );
    state.registerSeries(series);
    if (comp.isPlayer) {
      state.emitNews(
        category: NewsCategory.upcomingRelease,
        headline: '${comp.name} orders "$cleanTitle" (${format.label})',
        detail: 'Season 1: $eps episodes (${releaseStrategy.label}), budget ${SimMath.formatMoney(totalBudget)}.',
        sourceEntityType: 'series',
        sourceEntityId: '$id',
      );
    }
    return SimResult.success(series, 'Greenlit "$cleanTitle" Season 1.');
  }

  static List<EpisodeRecord> _buildEpisodes(
    int count,
    String title,
    double epBudget,
    double baseQ,
    int directorId,
    bool cliffhanger,
  ) {
    return List.generate(count, (idx) {
      final isFinale = idx == count - 1;
      final q = SimMath.clamp(baseQ + (isFinale ? 4.5 : (idx == 0 ? 2.0 : 0.0)), 25, 99);
      return EpisodeRecord(
        episodeNumber: idx + 1,
        title: '$title · Ep ${idx + 1}',
        budgetM: SimMath.round2(epBudget),
        quality: SimMath.round1(q),
        directorId: directorId,
        hasCliffhanger: isFinale && cliffhanger,
      );
    });
  }

  /// Daily episode release & audience retention simulation!
  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final s in state.series) {
      final sn = s.currentSeason;
      if (sn == null || s.status == 'cancelled') continue;
      final comp = state.companyById(s.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;

      if (sn.phase == ProductionPhase.shooting) {
        sn.productionDaysLeft--;
        // Weekly production spend on end of week
        if (state.calendar.current.isEndOfWeek) {
          final weeklyBurn = SimMath.round2(sn.totalBudgetM * 0.75 / ((sn.episodeCount * 5 / 7).clamp(3, 14)));
          if (comp.ledger.spend(
            TxCategory.seriesProduction,
            weeklyBurn,
            idempotencyKey: 'ser_${s.id}_s${sn.seasonNumber}_w${state.calendar.weekIndex}',
          )) {
            sn.spentM = SimMath.round2(sn.spentM + weeklyBurn);
            s.lifetimeCostM = SimMath.round2(s.lifetimeCostM + weeklyBurn);
          }
        }
        if (sn.productionDaysLeft > 0) {
          // v61 staggered episode delivery: mark individual episodes delivered
          // progressively as production advances instead of all at once!
          final totalDays = (sn.episodeCount * 5).clamp(21, 90);
          final elapsedFrac = SimMath.clamp(1.0 - (sn.productionDaysLeft / totalDays), 0.0, 1.0);
          final deliveredCount = (sn.episodes.length * elapsedFrac).floor();
          for (var i = 0; i < deliveredCount && i < sn.episodes.length; i++) {
            sn.episodes[i].delivered = true;
          }
        }
        if (sn.productionDaysLeft <= 0) {
          for (final ep in sn.episodes) {
            ep.delivered = true;
          }
          sn.phase = ProductionPhase.released;
          sn.premiereDay = today;
          _scheduleEpisodeDates(sn, today);
          _ensureTitleOnPlatform(state, s, sn);
        }
      } else if (sn.phase == ProductionPhase.released && !sn.allEpisodesAired) {
        for (var i = 0; i < sn.episodes.length; i++) {
          final ep = sn.episodes[i];
          if (ep.released || !ep.delivered || ep.airDay > today) continue;
          _releaseEpisode(state, s, sn, ep, i);
        }
        if (sn.allEpisodesAired) {
          _finalizeSeason(state, s, sn);
        }
      }
    }
  }

  static void _scheduleEpisodeDates(SeasonRecord sn, int startDay) {
    for (var i = 0; i < sn.episodes.length; i++) {
      final ep = sn.episodes[i];
      ep.airDay = switch (sn.releaseStrategy) {
        SeriesReleaseStrategy.binge => startDay,
        SeriesReleaseStrategy.twoPart => i < (sn.episodeCount / 2).ceil() ? startDay : startDay + 28,
        SeriesReleaseStrategy.multiLaunch => i < 3 ? startDay : startDay + (i - 2) * 7,
        SeriesReleaseStrategy.eventPremiere => startDay + i * 2,
        SeriesReleaseStrategy.weekly => startDay + i * 7,
      };
    }
  }

  static void _ensureTitleOnPlatform(WorldState state, SeriesEntity s, SeasonRecord sn) {
    final existing = state.titles.where((t) => t.sourceSeriesId == s.id).toList();
    final ct = existing.isNotEmpty
        ? existing.first
        : ContentTitle(
            id: state.ids.next(),
            title: s.title,
            contentType: s.format == SeriesFormat.docuseries
                ? ContentType.documentary
                : (s.format == SeriesFormat.reality
                    ? ContentType.reality
                    : (s.format == SeriesFormat.animation ? ContentType.animation : ContentType.webSeries)),
            ownerCompanyId: s.ownerCompanyId,
            productionCompanyId: s.ownerCompanyId,
            releaseDay: state.calendar.dayIndex,
            genreId: s.genreId,
            language: s.language,
            availableTerritories: const ['ALL'],
            quality: sn.quality,
            audienceDemand: SimMath.round1(SimMath.clamp(sn.quality * 0.85, 20, 96)),
            catalogValueM: SimMath.round2(sn.totalBudgetM * 0.65),
            isOriginal: true,
            sourceSeriesId: s.id,
            productionOrAcqCostM: s.lifetimeCostM,
            isDelivered: true,
            premiereExecuted: false,
            runtimeHours: sn.episodeCount * 0.82,
          );
    // Refresh quality/catalog value when Season 2+ premieres!
    if (existing.isEmpty) {
      state.registerTitle(ct);
    } else {
      ct.quality = SimMath.round1(SimMath.clamp((ct.quality + sn.quality) / 2.0, 20, 98));
      ct.audienceDemand = SimMath.round1(SimMath.clamp(ct.quality * 0.88, 20, 98));
      ct.catalogValueM = SimMath.round2(ct.catalogValueM + sn.totalBudgetM * 0.35);
      ct.releaseDay = state.calendar.dayIndex;
      ct.isDelivered = true;
    }

    if (s.targetPlatformId > 0) {
      final plat = state.platformById(s.targetPlatformId);
      if (plat != null && plat.active) {
        final scope = s.ownerCompanyId == plat.ownerCompanyId
            ? RightsScope.permanentOwnership
            : RightsScope.exclusiveWorldwide;
        final expDay = s.ownerCompanyId == plat.ownerCompanyId ? 0 : state.calendar.dayIndex + 730;
        final already = state.contracts.any((c) => c.active && c.titleId == ct.id && c.licenseePlatformId == plat.id);
        final conflict = RightsSystem.hasExclusivityConflict(
          state: state,
          titleId: ct.id,
          scope: scope,
          territories: const ['ALL'],
          startDay: state.calendar.dayIndex,
          expiryDay: expDay,
        );
        if (!already && !conflict) {
          state.contracts.add(LicenseContract(
            id: state.ids.next(),
            titleId: ct.id,
            licensorCompanyId: s.ownerCompanyId,
            licenseePlatformId: plat.id,
            licenseeCompanyId: plat.ownerCompanyId,
            scope: scope,
            territories: const ['ALL'],
            startDay: state.calendar.dayIndex,
            expiryDay: expDay,
            feeUpfrontM: 0,
          ));
        }
        // Genuine audience-evaluated premiere impact (no hardcoded sub boost!)
        final starPower = s.recurringCastIds
            .map(state.talentById)
            .where((t) => t != null)
            .fold(0.0, (sum, t) => sum + t!.starPower);
        final franMult = s.franchiseId > 0
            ? (state.franchiseById(s.franchiseId)?.boxOfficeMultiplier ?? 1.0)
            : 1.0;
        final impact = OttAudienceEngine.evaluatePremiereImpact(
          state,
          platform: plat,
          title: ct,
          eligibleTerritories: ct.availableTerritories,
          isExclusive: true,
          marketingAwareness: SimMath.clamp(s.buzz * 0.45, 0.15, 0.85),
          marketingAnticipation: SimMath.clamp(sn.quality / 120.0, 0.2, 0.9),
          talentStarPowerSum: starPower,
          franchiseMultiplier: franMult,
        );
        plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + impact.estimatedNewSubsM);
        plat.lastMajorPremiereDay = state.calendar.dayIndex;
        ct.premiereExecuted = true;
        ct.premiereDayActual = state.calendar.dayIndex;
        ct.estimatedSubsAcquiredM = SimMath.round4(ct.estimatedSubsAcquiredM + impact.estimatedNewSubsM);
        sn.subsDrivenM = SimMath.round4(sn.subsDrivenM + impact.estimatedNewSubsM);
      }
    }
  }

  static void _releaseEpisode(WorldState state, SeriesEntity s, SeasonRecord sn, EpisodeRecord ep, int idx) {
    ep.released = true;
    final ret = OttRules.episodeRetentionRatio(
      episodeIndex: idx,
      seasonQuality: sn.quality,
      writersRoomSkill: sn.writersRoomSkill,
      isBinge: sn.releaseStrategy == SeriesReleaseStrategy.binge,
    );
    final plat = state.platformById(s.targetPlatformId);
    final activePoolM = plat != null
        ? (plat.totalPaidSubscribersM + plat.totalFreeUsersM * 0.5).clamp(0.05, 500.0)
        : 2.2;
    final baseAudienceM = (activePoolM * 0.32).clamp(0.05, activePoolM);
    final views = SimMath.round4(
      (baseAudienceM * ret * (0.65 + ep.quality / 130.0) * (1.0 + s.buzz * 0.25) * state.rng.rangeDouble(0.9, 1.12))
          .clamp(0.0, activePoolM),
    );
    ep.viewsM = views;
    ep.completionRate = SimMath.round4(SimMath.clamp(0.48 + ep.quality / 210.0, 0.35, 0.94));
    ep.watchHoursM = SimMath.round4(views * 0.85 * ep.completionRate);
    ep.audienceRating = SimMath.round1(SimMath.clamp(ep.quality + state.rng.gauss(stdDev: 3.0), 20, 99));

    sn.totalViewsM = SimMath.round4(sn.totalViewsM + views);
    sn.totalWatchHoursM = SimMath.round4(sn.totalWatchHoursM + ep.watchHoursM);
    s.lifetimeViewsM = SimMath.round4(s.lifetimeViewsM + views);
    s.lifetimeWatchHoursM = SimMath.round4(s.lifetimeWatchHoursM + ep.watchHoursM);

    // Licensing revenue per aired episode if sold to a third-party streamer (charges buyer too!)
    final comp = state.companyById(s.ownerCompanyId);
    if (comp != null && plat != null && plat.ownerCompanyId != comp.id) {
      final buyer = state.companyById(plat.ownerCompanyId);
      final fee = SimMath.round2(ep.budgetM * 1.18 * (0.75 + ep.quality / 150.0));
      if (buyer != null && buyer.isActive && (!buyer.isPlayer || state.sandboxMode || buyer.cashM >= fee)) {
        if (buyer.ledger.spend(
          TxCategory.ottContentLicenseIn,
          fee,
          idempotencyKey: 'ep_buy_${s.id}_s${sn.seasonNumber}_e${ep.episodeNumber}',
        )) {
          comp.ledger.earn(
            TxCategory.seriesLicensing,
            fee,
            idempotencyKey: 'ep_lic_${s.id}_s${sn.seasonNumber}_e${ep.episodeNumber}',
          );
          sn.revenueM = SimMath.round2(sn.revenueM + fee);
          s.lifetimeRevenueM = SimMath.round2(s.lifetimeRevenueM + fee);
        }
      }
    }
  }

  static void _finalizeSeason(WorldState state, SeriesEntity s, SeasonRecord sn) {
    final firstViews = sn.episodes.isNotEmpty ? sn.episodes.first.viewsM : 1.0;
    final lastViews = sn.episodes.isNotEmpty ? sn.episodes.last.viewsM : 0.7;
    sn.seasonRetention = SimMath.round4(SimMath.clamp(SimMath.safeDiv(lastViews, firstViews, 0.7), 0.1, 1.0));
    sn.completionRate = sn.episodes.isEmpty
        ? 0.65
        : SimMath.round4(sn.episodes.fold(0.0, (a, e) => a + e.completionRate) / sn.episodes.length);
    sn.renewalDemand = SimMath.round4(SimMath.clamp(
      sn.seasonRetention * 0.45 + (sn.quality / 100.0) * 0.40 + (sn.hasSeasonCliffhanger ? 0.15 : 0.0),
      0.1,
      0.99,
    ));
    s.status = 'ended';
    s.buzz = SimMath.clamp(sn.renewalDemand * 1.4, 0.2, 2.5);
    // Real post-finale cancellation risk for viewers who subscribed for this show!
    final targetPlat = state.platformById(s.targetPlatformId);
    if (targetPlat != null && sn.totalViewsM > 0.2) {
      final showSubsM = (sn.episodes.isNotEmpty ? sn.episodes.first.viewsM * 0.14 : 0.05)
          .clamp(0.02, targetPlat.totalPaidSubscribersM * 0.30);
      final sev = s.format == SeriesFormat.limited ? 1.15 : (sn.renewalDemand < 0.65 ? 0.95 : 0.55);
      AudienceCohortSystem.triggerPostFinaleChurnRisk(targetPlat, showSubsM: showSubsM, severity: sev);
    }
    final comp = state.companyById(s.ownerCompanyId);
    if (comp != null && comp.isPlayer) {
      state.emitNews(
        category: NewsCategory.streamingMilestone,
        headline: '"${s.title}" Season ${sn.seasonNumber} concludes',
        detail: '${SimMath.formatMillions(sn.totalViewsM)} views · ${(sn.seasonRetention * 100).round()}% retention · Renewal demand ${(sn.renewalDemand * 100).round()}%.',
        sourceEntityType: 'series',
        sourceEntityId: '${s.id}',
      );
    }
  }

  /// Renews a concluded or cancelled series for another season (also supports revival!).
  static SimResult<SeasonRecord> renewSeries(WorldState state, int seriesId, {int? episodeCount, double? budgetPerEpisodeM}) {
    final s = state.seriesById(seriesId);
    if (s == null) return const SimResult.failure('Series not found.');
    final prev = s.currentSeason;
    if (prev == null) return const SimResult.failure('No prior season found.');
    if (prev.phase != ProductionPhase.released || !prev.allEpisodesAired) {
      return const SimResult.failure('Wait for the current season to finish airing.');
    }
    final comp = state.companyById(s.ownerCompanyId)!;
    final eps = (episodeCount ?? prev.episodeCount).clamp(2, 24);
    final epBud = budgetPerEpisodeM ?? SimMath.round2(prev.totalBudgetM / prev.episodeCount * 1.08);
    final totalBudget = SimMath.round2(eps * epBud);
    final upfront = SimMath.round2(totalBudget * 0.25);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < upfront) {
      return SimResult.failure('Renewal requires ${SimMath.formatMoney(upfront)} upfront.');
    }
    final nextNum = prev.seasonNumber + 1;
    comp.ledger.spend(TxCategory.seriesProduction, upfront, idempotencyKey: 'ser_${s.id}_s${nextNum}_up');
    final nextQ = SimMath.round1(SimMath.clamp(prev.quality + state.rng.gauss(stdDev: 4.5), 28, 98));
    final sn = SeasonRecord(
      seasonNumber: nextNum,
      episodeCount: eps,
      totalBudgetM: totalBudget,
      writersRoomSkill: prev.writersRoomSkill,
      showrunnerId: prev.showrunnerId,
      releaseStrategy: prev.releaseStrategy,
      phase: ProductionPhase.shooting,
      productionDaysLeft: (eps * 5).clamp(21, 90),
      quality: nextQ,
      hasSeasonCliffhanger: true,
      spentM: upfront,
      episodes: _buildEpisodes(eps, s.title, epBud, nextQ, prev.showrunnerId, true),
    );
    s.seasons.add(sn);
    s.status = s.status == 'cancelled' ? 'revived' : 'active';
    s.lifetimeCostM = SimMath.round2(s.lifetimeCostM + upfront);
    return SimResult.success(sn, 'Renewed "${s.title}" for Season $nextNum.');
  }

  static SimResult<SeriesEntity> cancelSeries(WorldState state, int seriesId) {
    final s = state.seriesById(seriesId);
    if (s == null) return const SimResult.failure('Series not found.');
    s.status = 'cancelled';
    return SimResult.success(s, 'Cancelled "${s.title}".');
  }
}
