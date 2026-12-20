/// Theatrical distribution & daily capacity-constrained box-office engine.
///
/// Tracks every market independently: screens, PLF/IMAX, ticket prices,
/// occupancy, opening day/weekend, daily & weekly drops, studio rentals vs
/// exhibition income vs net profit, dynamic screen expansion/contraction, and
/// post-theatrical window triggers (PVOD, Pay-1, physical media).
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../data/name_pools.dart';
import '../models/company.dart';
import '../models/enums.dart';
import '../models/finance.dart';
import '../models/movie.dart';
import '../models/rights.dart';
import '../models/talent.dart';
import '../models/v51_models.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';
import 'audience_cohort_system.dart';
import 'content_lifecycle_system.dart';
import 'franchise_system.dart';
import 'gameplay_systems.dart';
import 'movie_system.dart';
import 'rights_system.dart';
import 'rules_box_office.dart';
import 'shared_audience_system.dart';
import 'social_trends_system.dart';
import 'talent_negotiation_system.dart';

class BoxOfficeSystem {
  BoxOfficeSystem._();

  /// Dates a finished picture and negotiates territory presales / MG / strategy.
  static SimResult<MovieEntity> scheduleRelease(
    WorldState state, {
    required int movieId,
    required int releaseDay,
    required ReleaseStrategy strategy,
    required int theatricalWindowDays,
    required List<String> targetMarkets,
    bool plfEnabled = false,
    bool sellIntlPresales = false,
    double minimumGuaranteeM = 0.0,
  }) {
    final m = state.movieById(movieId);
    if (m == null || m.phase != ProductionPhase.ready) {
      return const SimResult.failure('Movie must finish production before dating.');
    }
    if (releaseDay < state.calendar.dayIndex) {
      return const SimResult.failure('Choose a future release date.');
    }
    final comp = state.companyById(m.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company not found.');

    m.plannedReleaseDay = releaseDay;
    m.releaseStrategy = strategy;
    m.theatricalWindowDays = strategy == ReleaseStrategy.directToOtt ? 0 : theatricalWindowDays.clamp(0, 120);
    m.targetMarkets = targetMarkets.isEmpty ? [m.homeMarketId] : List.of(targetMarkets);
    m.plfEnabled = plfEnabled;

    // Optional international territory presales: cash upfront, buyers keep intl rentals!
    final hasIntl = m.targetMarkets.any((id) => id != m.homeMarketId);
    if (sellIntlPresales && hasIntl && m.presalesReceivedM <= 0 && strategy != ReleaseStrategy.directToOtt) {
      final presaleVal = SimMath.round2(m.budgetM * 0.24 * (0.7 + m.qualityOverall / 140.0));
      if (comp.ledger.earn(TxCategory.presales, presaleVal, idempotencyKey: 'presale_${m.id}')) {
        m.presalesReceivedM = presaleVal;
      }
    }
    if (minimumGuaranteeM > 0 && m.minimumGuaranteeM <= 0) {
      final mg = SimMath.round2(minimumGuaranteeM.clamp(0.0, m.budgetM * 0.45));
      if (comp.ledger.earn(TxCategory.presales, mg, idempotencyKey: 'mg_${m.id}')) {
        m.minimumGuaranteeM = mg;
      }
    }
    return SimResult.success(
      m,
      '"${m.title}" dated for ${state.calendar.resolve(releaseDay).shortLabel} (${strategy.label}).',
    );
  }

  /// Allows changing a movie's release strategy before launch if no contract locks it (§5).
  static SimResult<MovieEntity> updatePreReleaseStrategy(
    WorldState state, {
    required int movieId,
    required ReleaseStrategy newStrategy,
    int theatricalWindowDays = 45,
  }) {
    final m = state.movieById(movieId);
    if (m == null || m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Release strategy is locked after launch.');
    }
    final existingTitle = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    if (existingTitle.isNotEmpty) {
      final hasExclContract = state.contracts.any(
        (c) => c.active && c.titleId == existingTitle.first.id && c.isExclusive && c.licenseeCompanyId != m.ownerCompanyId,
      );
      if (hasExclContract) {
        return const SimResult.failure('Cannot switch strategy: an active third-party exclusive contract locks this window.');
      }
    }
    m.releaseStrategy = newStrategy;
    m.theatricalWindowDays = newStrategy == ReleaseStrategy.directToOtt ? 0 : theatricalWindowDays.clamp(0, 120);
    return SimResult.success(m, 'Updated "${m.title}" to ${newStrategy.label}.');
  }

  /// v48-restored release date clash analytics across overlapping markets.
  static List<ReleaseClashEntry> analyzeReleaseClashes(
    WorldState state, {
    required int releaseDay,
    required List<String> targetMarkets,
    int excludeMovieId = 0,
  }) {
    final clashes = <ReleaseClashEntry>[];
    for (final o in state.movies) {
      if (o.id == excludeMovieId) continue;
      final d = o.plannedReleaseDay > 0 ? o.plannedReleaseDay : o.actualReleaseDay;
      if (d <= 0) continue;
      final gap = (d - releaseDay).abs();
      if (gap > 14) continue;
      final overlap = o.targetMarkets.where(targetMarkets.contains).toList();
      if (overlap.isEmpty) continue;
      final sev = (gap <= 3 && (o.scale == MovieScale.tentpole || o.scale == MovieScale.event))
          ? 'high'
          : (gap <= 7 ? 'medium' : 'low');
      clashes.add(ReleaseClashEntry(
        movieId: o.id,
        title: o.title,
        studioName: state.companyById(o.ownerCompanyId)?.name ?? o.ownerCompanyId,
        releaseDay: d,
        dayGap: gap,
        genreId: o.genreId,
        scaleLabel: o.scale.label,
        overlapMarkets: overlap,
        severity: sev,
      ));
    }
    clashes.sort((a, b) => a.dayGap.compareTo(b.dayGap));
    return clashes;
  }

  /// Launches a movie on its planned day (theatrical, day-and-date, or direct-to-OTT).
  static void launchScheduledReleases(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final m in state.movies) {
      if (m.phase != ProductionPhase.ready) continue;
      if (m.plannedReleaseDay <= 0 || m.plannedReleaseDay > today) continue;
      _openMovie(state, m);
    }
  }

  static void _openMovie(WorldState state, MovieEntity m) {
    final comp = state.companyById(m.ownerCompanyId);
    if (comp == null || !comp.isActive) return;

    if (m.qualityOverall <= 0) MovieSystem.evaluateFinalQuality(state, m);
    m.actualReleaseDay = state.calendar.dayIndex;
    m.releaseYear = state.calendar.year;
    m.phase = ProductionPhase.released;

    // Generate authentic critic reviews once
    if (m.reviews.isEmpty) _generateReviews(state, m);

    // Ensure a canonical ContentTitle exists in the global rights registry
    final existingTitle = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    final contentTitle = existingTitle.isNotEmpty
        ? existingTitle.first
        : ContentTitle(
            id: state.ids.next(),
            title: m.title,
            contentType: ContentType.movie,
            ownerCompanyId: comp.id,
            productionCompanyId: comp.id,
            releaseDay: state.calendar.dayIndex,
            genreId: m.genreId,
            language: m.language,
            availableTerritories: const ['ALL'],
            quality: m.qualityOverall,
            audienceDemand: SimMath.round1(SimMath.clamp(m.audienceScore * 0.85, 15, 98)),
            catalogValueM: SimMath.round2((m.budgetM * 0.25 + m.qualityOverall * 0.15).clamp(2.0, 250.0)),
            isOriginal: m.releaseStrategy == ReleaseStrategy.directToOtt,
            sourceMovieId: m.id,
            productionOrAcqCostM: m.totalCostM,
            marketingSpendM: m.marketing.spendM,
            isDelivered: true,
            premiereExecuted: false,
            runtimeHours: 2.0,
          );
    if (existingTitle.isEmpty) state.registerTitle(contentTitle);
    contentTitle.isDelivered = true;
    contentTitle.productionOrAcqCostM = m.totalCostM;
    contentTitle.marketingSpendM = m.marketing.spendM;

    // Direct-to-OTT launch (or day-and-date streaming leg)
    if (m.releaseStrategy == ReleaseStrategy.directToOtt ||
        m.releaseStrategy == ReleaseStrategy.dayAndDate) {
      final ownedPlats = state.platformsOwnedBy(comp.id);
      if (ownedPlats.isNotEmpty) {
        final plat = ownedPlats.first;
        // Guard against conflicting exclusive contracts (e.g. commissioned or pre-bought titles!)
        final hasConflict = RightsSystem.hasExclusivityConflict(
          state: state,
          titleId: contentTitle.id,
          scope: RightsScope.permanentOwnership,
          territories: const ['ALL'],
          startDay: state.calendar.dayIndex,
          expiryDay: 0,
        );
        final hasCtr = state.contracts.any((c) => c.active && c.titleId == contentTitle.id && c.licenseePlatformId == plat.id);
        final isCommissionedOut = state.commissions.any((cm) => cm.contentKind == 'movie' && cm.productionId == m.id && !cm.isCancelled && cm.commissioningPlatformId != plat.id);
        if (!hasCtr && !hasConflict && !isCommissionedOut) {
          state.contracts.add(LicenseContract(
            id: state.ids.next(),
            titleId: contentTitle.id,
            licensorCompanyId: comp.id,
            licenseePlatformId: plat.id,
            licenseeCompanyId: comp.id,
            scope: RightsScope.permanentOwnership,
            territories: const ['ALL'],
            startDay: state.calendar.dayIndex,
            expiryDay: 0,
            feeUpfrontM: 0,
          ));
        }
        if (!hasConflict && !isCommissionedOut) {
          m.directOttPlatformId = plat.id;
          final starSum = m.leadCastIds.map(state.talentById).whereType<TalentMember>().fold(0.0, (s, t) => s + t.starPower);
          final franMult = m.franchiseId > 0 ? (state.franchiseById(m.franchiseId)?.boxOfficeMultiplier ?? 1.0) : 1.0;
          final impact = OttAudienceEngine.evaluatePremiereImpact(
            state,
            platform: plat,
            title: contentTitle,
            eligibleTerritories: contentTitle.availableTerritories,
            isExclusive: true,
            marketingAwareness: SimMath.clamp(
              m.marketing.awareness + SocialTrendsSystem.awarenessLiftForEntity(state, 'movie', m.id),
              0.0,
              0.99),
            marketingAnticipation: m.marketing.interest,
            talentStarPowerSum: starSum,
            franchiseMultiplier: franMult,
          );
          plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + impact.estimatedNewSubsM);
          plat.lastMajorPremiereDay = state.calendar.dayIndex;
          contentTitle.premiereExecuted = true;
          contentTitle.premiereDayActual = state.calendar.dayIndex;
          contentTitle.estimatedSubsAcquiredM = SimMath.round4(contentTitle.estimatedSubsAcquiredM + impact.estimatedNewSubsM);
          m.directOttSubsAddedM = impact.estimatedNewSubsM;
          if (comp.isPlayer) {
            state.emitNews(
              category: NewsCategory.streamingMilestone,
              headline: '"${m.title}" premieres on ${plat.name}',
              detail: impact.explanation,
              sourceEntityType: 'movie',
              sourceEntityId: '${m.id}',
            );
          }
        }
      }
    }

    // Capitalize production cost basis (EXCLUDING already-expensed marketing!)
    if (m.productionCostBasisM > 0) {
      comp.contentAssets.add(
        _makeCapAsset(m),
      );
    }

    // If pure Direct-to-OTT, skip cinemas completely!
    if (m.releaseStrategy == ReleaseStrategy.directToOtt) {
      m.inTheaters = false;
      m.theatricalClosedDay = state.calendar.dayIndex;
      FranchiseSystem.recordEntry(state, m);
      return;
    }

    // Allocate screens across every selected market
    m.inTheaters = true;
    final sDef = ContentData.scaleDef(m.scale);
    for (final marketId in m.targetMarkets) {
      final mDef = MarketsData.byId(marketId);
      final isHome = marketId == m.homeMarketId;
      double screenFrac = switch (m.releaseStrategy) {
        ReleaseStrategy.limited => 0.015,
        ReleaseStrategy.platformRollout => 0.025,
        ReleaseStrategy.festivalFirst => 0.02,
        ReleaseStrategy.intlFirst => isHome ? 0.0 : 0.065,
        _ => (sDef.targetWideScreensUs / 42000.0).clamp(0.02, 0.115),
      };
      if (!isHome && m.releaseStrategy != ReleaseStrategy.intlFirst) {
        screenFrac *= 0.65;
      }
      if (m.releaseStrategy == ReleaseStrategy.intlFirst && isHome) {
        screenFrac = 0.012;
      }
      final screens = (mDef.totalScreens * screenFrac).round().clamp(12, (mDef.totalScreens * 0.14).round());
      final plfCount = m.plfEnabled
          ? (mDef.plfScreens * (m.scale == MovieScale.tentpole ? 0.55 : 0.25)).round().clamp(0, screens)
          : 0;

      // Own cinema chain bonus weighted heavily toward home market
      var studioShare = mDef.studioRentalShare;
      if (comp.ownedCinemaScreens > 500) {
        studioShare = SimMath.clamp(
          studioShare + (marketId == comp.homeMarketId ? 0.035 : 0.008),
          0.20,
          0.68,
        );
      }

      m.marketRuns[marketId] = MarketBoxOfficeRun(
        marketId: marketId,
        screens: screens,
        plfScreens: plfCount,
        ticketPrice: SimMath.round2(mDef.avgTicketUsd * state.economy.inflationIndex),
        studioShare: studioShare,
        presoldOff: !isHome && m.presalesReceivedM > 0,
        active: true,
      );
    }

    // Small P&A distribution booking spend on opening day
    final distFee = SimMath.round2(m.totalActiveScreens * 0.00045);
    if (distFee > 0) {
      comp.ledger.spend(TxCategory.distribution, distFee, idempotencyKey: 'dist_${m.id}');
    }

    FranchiseSystem.recordEntry(state, m);

    // Record initial filmography credit for cast & crew
    for (final tid in m.allAttachedTalentIds) {
      final t = state.talentById(tid);
      if (t != null) {
        t.filmography.add(FilmographyCredit(
          contentId: m.id,
          title: m.title,
          year: m.releaseYear,
          role: t.role.label,
          quality: m.qualityOverall,
          grossOrViewsM: 0,
          wonAward: false,
        ));
      }
    }
  }

  static CapitalizedContentAsset _makeCapAsset(MovieEntity m) {
    final basis = m.productionCostBasisM.clamp(0.1, 2000.0);
    return CapitalizedContentAsset(
      contentId: m.id,
      title: m.title,
      originalCostM: basis,
      remainingBookValueM: basis,
      amortizationMonthsTotal: 36,
      monthsElapsed: 0,
    );
  }

  /// Processes one simulation day of box-office ticket sales across all markets.
  static void tickDaily(WorldState state) {
    final activeMovies = state.movies.where((m) => m.inTheaters).toList();
    if (activeMovies.isEmpty) return;

    final date = state.calendar.current;
    final today = date.dayIndex;

    // Precompute rival weights for competition calculation
    final weights = <int, double>{};
    for (final m in activeMovies) {
      final sDef = ContentData.scaleDef(m.scale);
      weights[m.id] = sDef.defaultBudget * (0.4 + m.marketing.awareness) *
          (m.openingWeekendGrossM > 0 ? 1.0 : 1.15);
    }

    // PASS 1: Compute raw daily demand per (movie, marketId) using PERSISTED
    // cached cohort decision (never resets to 1.0 on days 1..6!) and collect
    // requested viewing hours per market for SIMULTANEOUS attention allocation.
    final pendingEntries = <String, List<({MovieEntity movie, MarketBoxOfficeRun run, bool isHome, DailyBoxOfficeResult res, double reqHoursM})>>{};
    final marketReqTotal = <String, double>{};

    for (final m in activeMovies) {
      final comp = state.companyById(m.ownerCompanyId);
      if (comp == null || !comp.isActive) {
        m.inTheaters = false;
        continue;
      }
      final gDef = ContentData.genre(m.genreId);
      final cam = ContentData.cameraFormat(m.cameraFormatId);
      final starPower = m.leadCastIds
          .map(state.talentById)
          .whereType<TalentMember>()
          .fold(0.0, (s, t) => s + t.starPower);
      final franchise = state.franchiseById(m.franchiseId);
      final franchiseMult = franchise?.boxOfficeMultiplier ?? 1.0;

      m.marketRuns.forEach((marketId, run) {
        if (!run.active || run.screens <= 0) return;
        final mDef = MarketsData.byId(marketId);
        final isHome = marketId == m.homeMarketId;
        double langFit;
        if (marketId == 'india') {
          final regional = MarketsData.indiaLanguageById(m.language);
          if (regional != null) {
            final dubMatchCount = m.postProduction.dubbingLanguages
                .where((l) => MarketsData.indiaLanguageById(l) != null)
                .length;
            langFit = SimMath.clamp(
              0.72 + regional.shareOfMarket * 0.65 + dubMatchCount * 0.08,
              0.68,
              1.18,
            );
          } else {
            langFit = m.postProduction.dubbingLanguages.contains('Hindi') ? 0.86 : 0.58;
          }
        } else {
          langFit = (mDef.languages.contains(m.language))
              ? 1.0
              : (m.postProduction.dubbingLanguages.length >= 3 ? 0.80 : 0.56);
        }

        final marketRivalWeights = <double>[];
        for (final other in activeMovies) {
          if (other.id == m.id) continue;
          final oRun = other.marketRuns[marketId];
          if (oRun == null || !oRun.active || oRun.screens <= 0) continue;
          final freshness = SimMath.powSafe(0.72, oRun.daysOut / 7.0);
          marketRivalWeights.add((weights[other.id] ?? 10.0) * freshness);
        }
        final localCompFactor = BoxOfficeRules.competitionFactor(
          weights[m.id] ?? 20.0,
          marketRivalWeights,
        );

        // Refresh weekly AND persist onto MarketBoxOfficeRun so days 1..6 reuse it!
        if (run.lastCohortRefreshDay < 0 || today - run.lastCohortRefreshDay >= 7) {
          final dec = AudienceCohortSystem.evaluateMovieDecision(
            state,
            marketId: marketId,
            genreId: m.genreId,
            language: m.language,
            qualityScore: m.qualityOverall,
            criticScore: m.criticScore,
            ticketPriceUsd: run.ticketPrice,
            starPowerSum: starPower,
            awareness: m.marketing.awareness,
            franchiseMult: franchiseMult,
            strategy: m.releaseStrategy,
            theatricalWindowDays: m.theatricalWindowDays,
            dubbingLanguages: m.postProduction.dubbingLanguages,
            competingMoviesCount: marketRivalWeights.length.toDouble(),
          );
          final shareFactor = SimMath.clamp(dec.watchTheaterPct / 0.36, 0.58, 1.38);
          run.lastCohortMult = SimMath.round4(SimMath.clamp(dec.theaterAffinityMult * 0.65 + shareFactor * 0.35, 0.50, 1.48));
          run.lastWatchTheaterPct = dec.watchTheaterPct;
          run.lastWaitStreamingPct = dec.waitStreamingPct;
          run.lastBuyPvodPct = dec.buyPvodPct;
          run.lastCohortRefreshDay = today;
        }
        final cohortMult = run.lastCohortMult;

        final res = BoxOfficeRules.computeDaily(DailyMarketDemandInput(
          screens: run.screens,
          plfScreens: run.plfScreens,
          showsPerScreen: mDef.showsPerDay,
          seatsPerShow: mDef.avgSeatsPerScreen,
          ticketPriceUsd: run.ticketPrice,
          plfPremiumMult: mDef.plfTicketPremium,
          dayOfWeekWeight: date.dailyBoxOfficeWeight,
          seasonIndex: date.seasonalIndex,
          holidayBoost: date.holidayBoostForMarket(marketId),
          genreMarketWeight: (mDef.genreWeights[m.genreId] ?? 1.0) * cohortMult,
          genreTrend: state.economy.genreTrends[m.genreId] ?? 1.0,
          languageFit: langFit,
          starPowerSum: starPower,
          marketingAwareness: SimMath.clamp(
              m.marketing.awareness + SocialTrendsSystem.awarenessLiftForEntity(state, 'movie', m.id),
              0.0,
              0.99),
          audienceInterest: m.marketing.interest,
          socialSentiment: m.marketing.sentiment,
          advanceBookingsBoost: (m.marketing.advanceBookingsM / (m.budgetM.clamp(4, 250) * 0.4)).clamp(0, 0.42),
          criticScore: m.criticScore,
          audienceScore: m.audienceScore,
          wordOfMouth: m.wordOfMouth,
          daysOut: run.daysOut,
          competitionFactor: localCompFactor,
          macroDemandMult: state.economy.demandMultiplier,
          piracyLevel: (mDef.piracyBaseline + state.economy.globalPiracy) * 0.5,
          franchiseMult: franchiseMult,
          releaseStrategy: m.releaseStrategy,
          theatricalWindowDays: m.theatricalWindowDays,
          noise: state.rng.rangeDouble(0.91, 1.09),
          ratingOpenMult: ContentData.ratingOpenMult[m.ageRating] ?? 1.0,
          studioShare: run.studioShare,
          cameraPlfAppeal: cam.plfAppeal,
          marketDailySeatCap: mDef.dailySeatCapacity * 0.35,
        ));

        final reqHoursM = res.ticketsSoldM * 2.1;
        pendingEntries.putIfAbsent(marketId, () => []).add((
          movie: m,
          run: run,
          isHome: isHome,
          res: res,
          reqHoursM: reqHoursM,
        ));
        marketReqTotal[marketId] = (marketReqTotal[marketId] ?? 0.0) + reqHoursM;
      });
      if (gDef.id.isEmpty) continue;
    }

    // PASS 2: Simultaneously allocate each market's finite monthly attention
    // pool across ALL competing films — throttling tickets, occupancy, gross,
    // studio rental, and exhibition income proportionally when capped!
    final dayGrossByMovie = <int, double>{};
    final dayScreensByMovie = <int, int>{};
    final occSumByMovie = <int, double>{};
    final marketCountByMovie = <int, int>{};

    pendingEntries.forEach((marketId, entries) {
      final totalReq = marketReqTotal[marketId] ?? 0.0;
      final sharedHeadroom = SharedAudienceSystem.theatricalAndOttHeadroom(state, marketId);
      final remaining = AudienceCohortSystem.remainingAttentionHours(state, marketId) * sharedHeadroom;
      final attnScale = totalReq > 0.0001 ? SimMath.clamp(remaining / totalReq, 0.0, 1.0) : 1.0;
      final consumed = totalReq * attnScale;
      AudienceCohortSystem.consumeAttentionHours(state, marketId, consumed);

      final mDef = MarketsData.byId(marketId);
      for (final e in entries) {
        final m = e.movie;
        final run = e.run;
        final comp = state.companyById(m.ownerCompanyId)!;
        final grossM = SimMath.round4(e.res.grossM * attnScale);
        final occupancy = SimMath.round4(SimMath.clamp(e.res.occupancy * attnScale, 0.0, 1.0));
        final exhibitionM = SimMath.round4(e.res.exhibitionIncomeM * attnScale);
        final studioRentalM = SimMath.round4(e.res.studioRentalM * attnScale);

        run.lastDayGrossM = grossM;
        run.avgOccupancy = occupancy;
        run.totalGrossM = SimMath.round4(run.totalGrossM + grossM);
        run.exhibitionIncomeM = SimMath.round4(run.exhibitionIncomeM + exhibitionM);
        m.exhibitionIncomeM = SimMath.round4(m.exhibitionIncomeM + exhibitionM);

        if (run.daysOut == 0) run.openingDayGrossM = grossM;
        if (date.isWeekend) {
          run.currentWeekendAccumM = SimMath.round4(run.currentWeekendAccumM + grossM);
        }

        if (e.isHome) {
          m.domesticGrossM = SimMath.round4(m.domesticGrossM + grossM);
        } else {
          m.intlGrossM = SimMath.round4(m.intlGrossM + grossM);
        }

        if (!run.presoldOff && studioRentalM > 0) {
          final netRental = SimMath.round4(studioRentalM * (1.0 - m.coProdShare));
          final prevTotal = m.studioRentalsTotalM;
          final nextTotal = SimMath.round4(prevTotal + netRental);
          final cashPayable = (nextTotal - (prevTotal > m.minimumGuaranteeM ? prevTotal : m.minimumGuaranteeM))
              .clamp(0.0, netRental);
          if (cashPayable > 0) {
            final cat = e.isHome ? TxCategory.theatricalDomestic : TxCategory.theatricalIntl;
            comp.ledger.earn(
              cat,
              cashPayable,
              idempotencyKey: 'bo_${m.id}_${marketId}_d$today',
            );
          }
          run.studioRevenueM = SimMath.round4(run.studioRevenueM + netRental);
          m.studioRentalsTotalM = nextTotal;
          m.distributorEarningsM = SimMath.round4(m.distributorEarningsM + netRental);
        }

        if (date.isEndOfWeek) {
          if (run.openingWeekendGrossM <= 0 && run.currentWeekendAccumM > 0) {
            run.openingWeekendGrossM = run.currentWeekendAccumM;
          } else if (run.lastWeekendGrossM > 0 && run.currentWeekendAccumM > 0) {
            run.lastDayDropPct = BoxOfficeRules.weekendDropPct(run.lastWeekendGrossM, run.currentWeekendAccumM);
          }
          run.lastWeekendGrossM = run.currentWeekendAccumM;
          run.currentWeekendAccumM = 0;

          final newScreens = BoxOfficeRules.adjustScreens(
            currentScreens: run.screens,
            marketMaxScreens: mDef.totalScreens,
            avgOccupancy: run.avgOccupancy,
            daysOut: run.daysOut,
            strategy: m.releaseStrategy,
          );
          run.screens = newScreens;
          run.plfScreens = run.plfScreens.clamp(0, run.screens);
          if (run.screens <= 0 || run.daysOut >= 120) {
            run.active = false;
          }
        }

        run.daysOut++;
        dayGrossByMovie[m.id] = (dayGrossByMovie[m.id] ?? 0.0) + grossM;
        dayScreensByMovie[m.id] = (dayScreensByMovie[m.id] ?? 0) + run.screens;
        occSumByMovie[m.id] = (occSumByMovie[m.id] ?? 0.0) + occupancy;
        marketCountByMovie[m.id] = (marketCountByMovie[m.id] ?? 0) + 1;
      }
    });

    for (final m in activeMovies) {
      final comp = state.companyById(m.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      final dayGrossTotal = dayGrossByMovie[m.id] ?? 0.0;
      final dayScreensTotal = dayScreensByMovie[m.id] ?? 0;
      final occSum = occSumByMovie[m.id] ?? 0.0;
      final activeMarketCount = marketCountByMovie[m.id] ?? 0;

      comp.ytdBoxOfficeM = SimMath.round2(comp.ytdBoxOfficeM + dayGrossTotal);
      comp.lifetimeBoxOfficeM = SimMath.round2(comp.lifetimeBoxOfficeM + dayGrossTotal);

      if (m.openingDayGrossM <= 0 && dayGrossTotal > 0) m.openingDayGrossM = SimMath.round2(dayGrossTotal);
      RecordTracker.checkMovie(state, m);
      if (date.isEndOfWeek) {
        final wkSum = m.marketRuns.values.fold(0.0, (s, r) => s + r.lastWeekendGrossM);
        if (m.openingWeekendGrossM <= 0 && wkSum > 0) {
          m.openingWeekendGrossM = SimMath.round2(wkSum);
          if (comp.isPlayer) {
            state.emitNews(
              category: NewsCategory.boxOfficeRecord,
              headline: '"${m.title}" opens to ${SimMath.formatMoney(m.openingWeekendGrossM)} worldwide',
              detail: '${m.reviews.where((r) => r.fresh).length}/${m.reviews.length} critics fresh. Audience ${m.audienceScore.round()}/100.',
              sourceEntityType: 'movie',
              sourceEntityId: '${m.id}',
              priority: 'important',
            );
          }
        }
        final homeRun = m.marketRuns[m.homeMarketId];
        if (homeRun != null) m.lastWeekendDropPct = homeRun.lastDayDropPct;
      }

      if (m.dailyHistory.length < 120) {
        m.dailyHistory.add(DailyGrossPoint(
          dayIndex: today,
          grossM: SimMath.round2(dayGrossTotal),
          screens: dayScreensTotal,
          occupancy: activeMarketCount > 0 ? SimMath.round4(occSum / activeMarketCount) : 0,
        ));
      }

      if (m.marketRuns.values.every((r) => !r.active)) {
        _closeTheatricalRun(state, m, comp);
      }
    }
  }

  static void _closeTheatricalRun(WorldState state, MovieEntity m, CompanyEntity comp) {
    m.inTheaters = false;
    m.theatricalClosedDay = state.calendar.dayIndex;
    m.pvodWindowStartDay = state.calendar.dayIndex + m.theatricalWindowDays;

    // Pay PER-MOVIE backend profit participation (NEVER reads global TalentMember.profitShareRate!)
    if (m.netProfitM > 0) {
      var shareRate = 0.0;
      for (final tid in m.allAttachedTalentIds) {
        shareRate += m.profitShareByTalentId[tid] ?? 0.0;
      }
      shareRate = shareRate.clamp(0.0, 0.25);
      if (shareRate > 0) {
        final payout = SimMath.round2(m.netProfitM * shareRate);
        if (comp.ledger.spend(
          TxCategory.profitParticipation,
          payout,
          idempotencyKey: 'pp_${m.id}',
        )) {
          m.profitParticipationPaidM = payout;
        }
      }
    }

    // Update franchise value & talent popularity based on real outcome
    if (m.franchiseId > 0) {
      final f = state.franchiseById(m.franchiseId);
      if (f != null) {
        f.totalGrossM = SimMath.round2(f.totalGrossM + m.worldwideGrossM);
      }
    }
    final hit = m.netProfitM > m.totalCostM * 0.25;
    comp.reputation = SimMath.clamp(comp.reputation + (hit ? 2.5 : (m.netProfitM < 0 ? -1.8 : 0.4)), 5, 100);
    for (final tid in m.allAttachedTalentIds) {
      final t = state.talentById(tid);
      if (t == null) continue;
      if (hit) {
        t.popularity = SimMath.clamp(t.popularity + 5.0, 5, 100);
        t.starPower = SimMath.clamp(t.starPower + 0.35, 0.2, 10.0);
        t.salaryM = SimMath.round2(t.salaryM * 1.12);
      } else if (m.netProfitM < -m.budgetM * 0.3) {
        t.popularity = SimMath.clamp(t.popularity - 3.5, 5, 100);
        t.starPower = SimMath.clamp(t.starPower - 0.18, 0.2, 10.0);
      }
    }

    // Update ContentTitle demand & catalog valuation from real theatrical gross!
    for (final ct in state.titles.where((t) => t.sourceMovieId == m.id)) {
      ct.audienceDemand = SimMath.round1(
        SimMath.clamp(m.audienceScore * 0.55 + (m.worldwideGrossM / 12.0).clamp(0, 42), 18, 99),
      );
      ct.catalogValueM = SimMath.round2(
        SimMath.clamp(m.worldwideGrossM * 0.11 + m.qualityOverall * 0.08, 2.0, 320.0),
      );
    }

    // Auto-birth new franchise on breakout hits
    if (m.franchiseId == 0 && m.worldwideGrossM >= 140 && m.audienceScore >= 64) {
      FranchiseSystem.createFromHit(state, m);
    }

    // Phase 5: settle conditional BO/OTT bonuses once (duplicate-proof!)
    TalentNegotiationSystem.settleConditionalBonuses(state, m);

    if (comp.isPlayer) {
      final vd = ProgressionSystem.computeReleaseVerdict(state, m);
      final reg = <String, double>{};
      m.marketRuns.forEach((k, v) {
        if (v.totalGrossM > 0.01) reg[k] = SimMath.round2(v.totalGrossM);
      });
      state.releaseResults.insert(0, ReleaseResultSnapshot(
        id: state.ids.next(),
        isMovie: true,
        entityId: m.id,
        title: m.title,
        genreId: m.genreId,
        releasedDay: state.calendar.dayIndex,
        criticScore: m.criticScore,
        audienceScore: m.audienceScore,
        primaryMetricLabel: 'WW Gross',
        primaryMetricValueM: m.worldwideGrossM,
        regionalBreakdown: reg,
        competitorNote: 'Peak opening weekend: ${SimMath.formatMoney(m.openingWeekendGrossM)} vs ${m.marketRuns.length} active market(s).',
        totalCostM: m.totalCostM,
        studioIncomeM: m.totalStudioIncomeM,
        netOutcomeM: m.netProfitM,
        verdictLabel: vd.label,
        explanation: vd.reasons.join(' '),
        followUpRecommendations: [
          if (!m.pay1Paid) 'Settle Pay-1 rights: sell for immediate cash or hold on your OTT platform.',
          if (m.netProfitM > 0 && m.audienceScore >= 70) 'Consider greenlighting a sequel or spin-off series.',
          if (m.netProfitM < 0) 'Review marketing timing, audience fit, and budget discipline before next slate.',
        ],
      ));
      if (state.releaseResults.length > 30) state.releaseResults.removeLast();

      state.emitNews(
        category: NewsCategory.boxOfficeRecord,
        headline: 'Theatrical run ends for "${m.title}"',
        detail: 'WW Gross: ${SimMath.formatMoney(m.worldwideGrossM)} · Studio Rentals: ${SimMath.formatMoney(m.studioRentalsTotalM)} · Net Profit: ${SimMath.formatMoney(m.netProfitM)}.',
        sourceEntityType: 'movie',
        sourceEntityId: '${m.id}',
      );
    }
  }

  static void _generateReviews(WorldState state, MovieEntity m) {
    final pool = [...NamePools.critics];
    state.rng.shuffle(pool);
    for (final c in pool.take(6)) {
      var s = m.criticScore - c.harshness + state.rng.gauss(stdDev: 6.5);
      if (c.loves.contains(m.genreId)) s += 6.5;
      if (c.hates.contains(m.genreId)) s -= 8.0;
      final score = SimMath.clampInt(s.round(), 5, 100);
      final verdict = score >= 82
          ? 'Acclaimed craft and unforgettable cinema.'
          : score >= 65
              ? 'Strong execution that rewards theatrical viewing.'
              : score >= 45
                  ? 'Uneven pacing, though moments shine.'
                  : 'Struggles to connect with audiences or critics.';
      m.reviews.add(CriticReview(
        criticName: c.name,
        outlet: c.outlet,
        score: score,
        verdict: verdict,
      ));
    }
  }
}
