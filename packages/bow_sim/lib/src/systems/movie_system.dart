/// Full movie production lifecycle:
/// Development → Pre-Production → Principal Photography → Post-Production → Ready.
/// Creative decisions, crew skill across 11 roles, locations, camera formats,
/// insurance, tax rebates, budget overruns, delays, reshoots, test screenings,
/// director's cuts, dubbing, and subtitles all drive the final movie quality.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../data/name_pools.dart';
import '../models/enums.dart';
import '../models/events_awards.dart';
import '../models/movie.dart';
import '../models/talent.dart';
import '../models/v51_models.dart';
import '../models/world_state.dart';

class MovieCreationSpec {
  const MovieCreationSpec({
    required this.title,
    required this.genreId,
    required this.scale,
    required this.budgetM,
    this.subgenre = '',
    this.themeId = '',
    this.logline = '',
    this.language = 'English',
    this.homeMarketId = 'us_ca',
    this.ageRating = 'PG-13',
    this.targetAudience = 'four_quadrant',
    this.storyStructure = 'three_act',
    this.originSource = OriginSourceType.originalStory,
    this.scriptQuality = 62.0,
    this.franchiseId = 0,
    this.parentContentId = 0,
    this.locationId = 'la_backlot',
    this.cameraFormatId = 'digital_4k',
    this.productionMethod = 'practical_hybrid',
    this.insured = true,
    this.scriptOpportunityId = 0,
    this.crewIds = const {},
    this.leadCastIds = const [],
    this.supportingCastIds = const [],
    this.targetMarkets = const ['us_ca', 'uk', 'europe', 'india', 'latam'],
    this.releaseStrategy = ReleaseStrategy.theatricalExclusive,
    this.theatricalWindowDays = 45,
    this.plfEnabled = false,
    this.profitShareOverrides = const {},
  });

  final String title;
  final String genreId;
  final String subgenre;
  final String themeId;
  final String logline;
  final String language;
  final String homeMarketId;
  final String ageRating;
  final String targetAudience;
  final String storyStructure;
  final OriginSourceType originSource;
  final MovieScale scale;
  final double budgetM;
  final double scriptQuality;
  final int franchiseId;
  final int parentContentId;
  final String locationId;
  final String cameraFormatId;
  final String productionMethod;
  final bool insured;
  final int scriptOpportunityId;
  final Map<String, int> crewIds;
  final List<int> leadCastIds;
  final List<int> supportingCastIds;
  final List<String> targetMarkets;
  final ReleaseStrategy releaseStrategy;
  final int theatricalWindowDays;
  final bool plfEnabled;
  final Map<int, double> profitShareOverrides;
}

class MovieSystem {
  MovieSystem._();

  /// Buys a script/IP/novel/comic option from the marketplace.
  static SimResult<ScreenplayOpportunity> optionScript(
    WorldState state,
    int opportunityId,
  ) {
    final idx = state.scriptMarket.indexWhere((s) => s.id == opportunityId);
    if (idx < 0) return const SimResult.failure('Script listing expired.');
    final opp = state.scriptMarket[idx];
    if (opp.ownedByPlayer) {
      return const SimResult.failure('You already own these rights.');
    }
    final comp = state.playerCompany;
    if (!state.sandboxMode && comp.cashM < opp.rightsCostM) {
      return SimResult.failure(
          'Insufficient cash (${SimMath.formatMoney(opp.rightsCostM)} required).');
    }
    comp.ledger.spend(
      TxCategory.ipAcquisition,
      opp.rightsCostM,
      idempotencyKey: 'ip_${opp.id}',
    );
    opp.ownedByPlayer = true;
    state.emitNews(
      category: NewsCategory.upcomingRelease,
      headline: '${comp.name} acquires rights to "${opp.title}"',
      detail: '${opp.sourceType.label} optioned for ${SimMath.formatMoney(opp.rightsCostM)}.',
      sourceEntityType: 'company',
      sourceEntityId: comp.id,
    );
    return SimResult.success(opp, 'Acquired rights to "${opp.title}".');
  }

  /// Greenlights a movie directly into Pre-Production for any company (player or AI).
  static SimResult<MovieEntity> greenlightMovie(
    WorldState state, {
    required String companyId,
    required MovieCreationSpec spec,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company not active.');
    }
    final cleanTitle = spec.title.trim();
    if (cleanTitle.length < 2) {
      return const SimResult.failure('Enter a valid movie title.');
    }
    final sDef = ContentData.scaleDef(spec.scale);
    if (spec.budgetM < sDef.minBudget * 0.8 || spec.budgetM > sDef.maxBudget * 1.15) {
      return SimResult.failure(
          '${sDef.name} budget must be between ${SimMath.formatMoney(sDef.minBudget)} and ${SimMath.formatMoney(sDef.maxBudget)}.');
    }
    final cam = ContentData.cameraFormat(spec.cameraFormatId);
    final loc = ContentData.location(spec.locationId);

    // Check talent availability & compute upfront fees
    final attached = <int>{
      ...spec.crewIds.values.where((id) => id > 0),
      ...spec.leadCastIds,
      ...spec.supportingCastIds,
    };
    final scaleFeeMult = switch (spec.scale) {
      MovieScale.micro => 0.35,
      MovieScale.indie => 0.65,
      MovieScale.mid => 1.0,
      MovieScale.event => 1.55,
      MovieScale.tentpole => 2.1,
    };
    var talentFeesM = 0.0;
    final bookedList = <TalentMember>[];
    final boundContracts = <int, dynamic>{};
    for (final tid in attached) {
      final t = state.talentById(tid);
      if (t == null) continue;
      if (t.retired) {
        return SimResult.failure('${t.name} is retired.');
      }
      if (t.injuryDaysLeft > 0) {
        return SimResult.failure('${t.name} is unavailable due to injury (${t.injuryDaysLeft}d remaining).');
      }
      if (t.contractedCompanyId.isNotEmpty && t.contractedCompanyId != comp.id && t.contractProjectsLeft > 0) {
        return SimResult.failure('${t.name} is under exclusive contract elsewhere.');
      }
      // Recognize an already-signed, already-paid contract reservation for this company/talent!
      final prepaidMatches = state.talentContracts.where((c) =>
          c.status == 'active' &&
          c.companyId == comp.id &&
          c.talentId == t.id &&
          c.projectMovieId == 0 &&
          c.projectSeriesId == 0 &&
          c.endDay >= state.calendar.dayIndex).toList();
      if (prepaidMatches.isNotEmpty) {
        boundContracts[t.id] = prepaidMatches.first;
      } else {
        if (!t.isAvailableOn(state.calendar.dayIndex)) {
          return SimResult.failure('${t.name} is currently unavailable.');
        }
        talentFeesM += t.quoteFee(scaleMultiplier: scaleFeeMult, companyId: comp.id);
      }
      bookedList.add(t);
    }

    // Facilities reduce dev/production cost modestly
    final stageLvl = comp.facilities['soundstage'] ?? 0;
    final vfxLvl = comp.facilities['vfx_facility'] ?? 0;
    final costDiscount = SimMath.clamp(stageLvl * 0.03 + vfxLvl * 0.025, 0.0, 0.22);
    final devCost = SimMath.round2(sDef.devCost * (1.0 - costDiscount));
    final insuranceCost = spec.insured ? SimMath.round2(spec.budgetM * 0.022) : 0.0;
    final upfrontTotal = SimMath.round2(devCost + talentFeesM + cam.costM + insuranceCost);

    if (!state.sandboxMode && comp.cashM < upfrontTotal) {
      return SimResult.failure(
          'Need ${SimMath.formatMoney(upfrontTotal)} upfront (dev, fees, camera, insurance).');
    }

    final movieId = state.ids.next();
    comp.ledger.spend(TxCategory.development, devCost, idempotencyKey: 'dev_$movieId');
    if (talentFeesM > 0) {
      comp.ledger.spend(TxCategory.talentFee, talentFeesM, idempotencyKey: 'tal_$movieId');
    }
    if (cam.costM > 0) {
      comp.ledger.spend(TxCategory.production, cam.costM, idempotencyKey: 'cam_$movieId');
    }
    if (insuranceCost > 0) {
      comp.ledger.spend(TxCategory.insurance, insuranceCost, idempotencyKey: 'ins_$movieId');
    }

    final preW = sDef.preWeeks;
    final shootW = sDef.shootWeeks;
    final postW = sDef.postWeeks;
    final totalDays = (preW + shootW + postW) * 7;

    final movieProfitShares = <int, double>{};
    final movieContractIds = <int>[];
    for (final t in bookedList) {
      final preCtr = boundContracts[t.id];
      if (preCtr != null) {
        // Bind reservation to this real movieId without double-charging upfront salary!
        preCtr.projectMovieId = movieId;
        preCtr.multiPictureUsed = (preCtr.multiPictureUsed + 1).clamp(1, preCtr.multiPictureCount);
        movieContractIds.add(preCtr.id as int);
        if ((preCtr.profitSharePct as double) > 0) {
          movieProfitShares[t.id] = preCtr.profitSharePct as double;
        }
      } else {
        final paid = t.quoteFee(scaleMultiplier: scaleFeeMult, companyId: comp.id);
        t.careerEarningsM = SimMath.round2(t.careerEarningsM + paid);
      }
      t.bookedUntilDay = state.calendar.dayIndex + totalDays + 10;
      t.bookedProjectTitle = cleanTitle;
      t.fatigue = SimMath.clamp(t.fatigue + 12, 0, 100);
      final overridePs = spec.profitShareOverrides[t.id];
      if (overridePs != null && overridePs >= 0) {
        // Strictly per-movie backend share — NEVER mutates global TalentMember.profitShareRate!
        movieProfitShares[t.id] = SimMath.clamp(overridePs, 0.0, 0.20);
      }
      if (t.contractedCompanyId == comp.id && t.contractProjectsLeft > 0) {
        t.contractProjectsLeft--;
      }
    }

    // Consume script opportunity if used
    if (spec.scriptOpportunityId > 0) {
      state.scriptMarket.removeWhere((s) => s.id == spec.scriptOpportunityId);
    }

    final adjBudget = SimMath.round2(spec.budgetM * loc.costMultiplier * (1.0 - costDiscount * 0.5));
    final movie = MovieEntity(
      id: movieId,
      ownerCompanyId: comp.id,
      title: cleanTitle,
      genreId: spec.genreId,
      subgenre: spec.subgenre,
      themeId: spec.themeId,
      logline: spec.logline.isEmpty ? state.rng.pick(NamePools.loglines) : spec.logline,
      language: spec.language,
      homeMarketId: spec.homeMarketId,
      ageRating: spec.ageRating,
      profitShareByTalentId: movieProfitShares,
      contractIds: movieContractIds,
      targetAudience: spec.targetAudience,
      storyStructure: spec.storyStructure,
      originSource: spec.originSource,
      scale: spec.scale,
      phase: ProductionPhase.preProduction,
      scriptQuality: SimMath.clamp(spec.scriptQuality, 25, 98),
      budgetM: adjBudget,
      budgetBaselineM: adjBudget,
      devCostM: devCost + talentFeesM + cam.costM + insuranceCost,
      preWeeks: preW,
      shootWeeks: shootW,
      postWeeks: postW,
      locationId: loc.id,
      cameraFormatId: cam.id,
      productionMethod: spec.productionMethod,
      insured: spec.insured,
      franchiseId: spec.franchiseId,
      parentContentId: spec.parentContentId,
      crewIds: spec.crewIds,
      leadCastIds: spec.leadCastIds,
      supportingCastIds: spec.supportingCastIds,
      targetMarkets: List.of(spec.targetMarkets.isEmpty ? [spec.homeMarketId] : spec.targetMarkets),
      releaseStrategy: spec.releaseStrategy,
      theatricalWindowDays: spec.theatricalWindowDays,
      plfEnabled: spec.plfEnabled,
    );

    // Track remaining production commitment on balance sheet
    comp.contentCommitmentsM = SimMath.round2(comp.contentCommitmentsM + adjBudget);
    state.registerMovie(movie);

    if (comp.isPlayer || spec.scale == MovieScale.tentpole) {
      state.emitNews(
        category: NewsCategory.casting,
        headline: '${comp.name} greenlights "$cleanTitle"',
        detail: '${spec.scale.label} ${ContentData.genre(spec.genreId).name} filming in ${loc.name} (${SimMath.formatMoney(adjBudget)}).',
        sourceEntityType: 'movie',
        sourceEntityId: '$movieId',
      );
    }

    return SimResult.success(movie, 'Greenlit "$cleanTitle" into pre-production.');
  }

  /// Adjusts post-production creative allocations (editing, music, sound, color, VFX, dubs).
  static SimResult<MovieEntity> configurePostProduction(
    WorldState state, {
    required int movieId,
    required double editingEffort,
    required double musicEffort,
    required double soundEffort,
    required double colorEffort,
    required double vfxEffort,
    required List<String> dubbingLanguages,
    required int subtitleCount,
  }) {
    final m = state.movieById(movieId);
    if (m == null) return const SimResult.failure('Movie not found.');
    if (m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Post-production is locked after release.');
    }
    final comp = state.companyById(m.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company not found.');
    final extraDubs = (dubbingLanguages.length - m.postProduction.dubbingLanguages.length).clamp(0, 12);
    final dubCost = extraDubs * 0.45;
    // Increasing craft effort sliders above previous allocation costs real post-prod money!
    final prevEffort = m.postProduction.editingEffort +
        m.postProduction.musicEffort +
        m.postProduction.soundDesignEffort +
        m.postProduction.colorGradingEffort +
        m.postProduction.vfxEffort;
    final nextEffort = SimMath.clamp(editingEffort, 0.3, 1.3) +
        SimMath.clamp(musicEffort, 0.3, 1.3) +
        SimMath.clamp(soundEffort, 0.3, 1.3) +
        SimMath.clamp(colorEffort, 0.3, 1.3) +
        SimMath.clamp(vfxEffort, 0.3, 1.3);
    final effortDelta = (nextEffort - prevEffort).clamp(0.0, 5.0);
    final craftCost = SimMath.round2(effortDelta * (m.budgetBaselineM * 0.014).clamp(0.15, 2.5));
    final totalCost = SimMath.round2(dubCost + craftCost);
    if (totalCost > 0 && comp.isPlayer && !state.sandboxMode && comp.cashM < totalCost) {
      return SimResult.failure('Post-production upgrade requires ${SimMath.formatMoney(totalCost)}.');
    }
    if (totalCost > 0) {
      comp.ledger.spend(TxCategory.postProduction, totalCost);
      m.spentM = SimMath.round2(m.spentM + totalCost);
    }
    m.postProduction.editingEffort = SimMath.clamp(editingEffort, 0.3, 1.3);
    m.postProduction.musicEffort = SimMath.clamp(musicEffort, 0.3, 1.3);
    m.postProduction.soundDesignEffort = SimMath.clamp(soundEffort, 0.3, 1.3);
    m.postProduction.colorGradingEffort = SimMath.clamp(colorEffort, 0.3, 1.3);
    m.postProduction.vfxEffort = SimMath.clamp(vfxEffort, 0.3, 1.3);
    m.postProduction.dubbingLanguages = List.of(dubbingLanguages.isEmpty ? [m.language] : dubbingLanguages);
    m.postProduction.subtitleCount = subtitleCount.clamp(1, 30);
    return SimResult.success(m, 'Updated post-production settings.');
  }

  /// Runs a test screening on a ready/post movie to reveal quality & tune WOM.
  static SimResult<double> runTestScreening(WorldState state, int movieId) {
    final m = state.movieById(movieId);
    if (m == null || (m.phase != ProductionPhase.postProduction && m.phase != ProductionPhase.ready)) {
      return const SimResult.failure('Only movies in post-production or ready can be test screened.');
    }
    if (m.postProduction.testScreened) {
      return const SimResult.failure('Already test screened.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    const cost = 0.85;
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return const SimResult.failure('Test screening costs \$0.85M.');
    }
    comp.ledger.spend(TxCategory.marketing, cost, idempotencyKey: 'ts_${m.id}');
    m.marketing.spendM = SimMath.round2(m.marketing.spendM + cost);
    if (m.qualityOverall <= 0) evaluateFinalQuality(state, m);
    final score = SimMath.clamp(
      SimMath.round1(m.audienceScore + state.rng.gauss(stdDev: 5.0)),
      15,
      98,
    );
    m.postProduction.testScreened = true;
    m.postProduction.testScore = score;
    if (score >= 76) {
      m.marketing.sentiment = SimMath.clamp(m.marketing.sentiment + 0.08, 0, 1);
      m.marketing.interest = SimMath.clamp(m.marketing.interest + 0.06, 0, 1);
    }
    return SimResult.success(score, 'Test screening scored ${score.round()}/100.');
  }

  /// Orders reshoots before release to lift flawed cuts.
  static SimResult<MovieEntity> orderReshoots(WorldState state, int movieId) {
    final m = state.movieById(movieId);
    if (m == null || m.phase != ProductionPhase.ready) {
      return const SimResult.failure('Only a ready movie can go back for reshoots.');
    }
    if (m.reshootDone) {
      return const SimResult.failure('Reshoots already completed for this picture.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    final cost = SimMath.round2((m.budgetM * 0.11).clamp(0.4, 38.0));
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Reshoots cost ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.reshoots, cost, idempotencyKey: 'reshoot_${m.id}');
    m.spentM = SimMath.round2(m.spentM + cost);
    m.phase = ProductionPhase.reshoot;
    m.phaseDaysElapsed = 0;
    m.reshootDone = true;
    return SimResult.success(m, 'Ordered reshoots (${SimMath.formatMoney(cost)}, 3 weeks).');
  }

  /// Unlocks & selects an alternate / director's cut (applies delta ONCE per switch — no exploit!).
  static SimResult<MovieEntity> selectCut(WorldState state, int movieId, String cutName) {
    final m = state.movieById(movieId);
    if (m == null || m.phase != ProductionPhase.ready) {
      return const SimResult.failure('Cut can only be switched while ready.');
    }
    if (cutName != 'theatrical' && cutName != 'directors' && cutName != 'extended') {
      return const SimResult.failure('Unknown cut option.');
    }
    final prev = m.postProduction.alternateCutSelected;
    if (prev == cutName) {
      return SimResult.success(m, 'Already using $cutName cut.');
    }
    // Revert previous cut modifier before applying the new one
    if (prev == 'directors') {
      m.criticScore = SimMath.clamp(m.criticScore - 3.5, 5, 99);
      m.audienceScore = SimMath.clamp(m.audienceScore + 1.0, 5, 99);
    } else if (prev == 'extended') {
      m.audienceScore = SimMath.clamp(m.audienceScore - 2.0, 5, 99);
    }
    m.postProduction.alternateCutSelected = cutName;
    if (cutName == 'directors') {
      m.postProduction.directorsCutReady = true;
      m.criticScore = SimMath.clamp(m.criticScore + 3.5, 5, 99);
      m.audienceScore = SimMath.clamp(m.audienceScore - 1.0, 5, 99);
    } else if (cutName == 'extended') {
      m.audienceScore = SimMath.clamp(m.audienceScore + 2.0, 5, 99);
    }
    m.qualityOverall = SimMath.round1((m.criticScore + m.audienceScore) / 2.0);
    return SimResult.success(m, 'Selected $cutName cut.');
  }

  /// Pre-greenlight financial & quality forecast with trade-offs and audience quadrants.
  static ProjectForecast forecastMovie(WorldState state, MovieCreationSpec spec) {
    final comp = state.playerCompany;
    final sDef = ContentData.scaleDef(spec.scale);
    final loc = ContentData.location(spec.locationId);
    final cam = ContentData.cameraFormat(spec.cameraFormatId);
    final gDef = ContentData.genre(spec.genreId);

    final attached = <int>{
      ...spec.crewIds.values.where((id) => id > 0),
      ...spec.leadCastIds,
      ...spec.supportingCastIds,
    };
    final scaleFeeMult = switch (spec.scale) {
      MovieScale.micro => 0.35,
      MovieScale.indie => 0.65,
      MovieScale.mid => 1.0,
      MovieScale.event => 1.55,
      MovieScale.tentpole => 2.1,
    };
    var fees = 0.0;
    var starSum = 0.0;
    var skillSum = 0.0;
    var count = 0;
    for (final tid in attached) {
      final t = state.talentById(tid);
      if (t == null) continue;
      fees += t.quoteFee(scaleMultiplier: scaleFeeMult, companyId: comp.id);
      starSum += t.starPower;
      skillSum += t.skill;
      count++;
    }
    final avgSkill = count == 0 ? 55.0 : skillSum / count;
    final stageLvl = comp.facilities['soundstage'] ?? 0;
    final vfxLvl = comp.facilities['vfx_facility'] ?? 0;
    final disc = SimMath.clamp(stageLvl * 0.03 + vfxLvl * 0.025, 0.0, 0.22);
    final devCost = SimMath.round2(sDef.devCost * (1.0 - disc));
    final insCost = spec.insured ? SimMath.round2(spec.budgetM * 0.022) : 0.0;
    final upfront = SimMath.round2(devCost + fees + cam.costM + insCost);
    final prodAdj = SimMath.round2(spec.budgetM * loc.costMultiplier * (1.0 - disc * 0.5));
    final estMarketing = SimMath.round2((prodAdj * 0.38).clamp(1.2, 75.0));
    final estRebate = SimMath.round2((prodAdj * 0.66 * loc.taxRebateRate).clamp(0.0, loc.rebateCapM));
    final totalCost = SimMath.round2(upfront + prodAdj + estMarketing - estRebate);

    final qMid = SimMath.clamp(
      spec.scriptQuality * 0.42 + avgSkill * 0.42 + loc.craftBonus + cam.craftBonus + 4.0,
      28,
      92,
    );
    final trend = state.economy.genreTrends[spec.genreId] ?? 1.0;
    final franchiseMult = spec.franchiseId > 0
        ? (state.franchiseById(spec.franchiseId)?.boxOfficeMultiplier ?? 1.0)
        : 1.0;
    final starMult = 1.0 + (starSum.clamp(0.0, 20.0) * 0.032);
    final mktMult = 0.72 + (spec.targetMarkets.length / 8.0).clamp(0.15, 0.75);
    final estWwMid = SimMath.round2(
      totalCost * (1.15 + (qMid - 55) * 0.022) * trend * franchiseMult * starMult * mktMult,
    );
    // Studio rental blend (~48% blended across domestic + international)
    final revMid = SimMath.round2(estWwMid * 0.48);
    final revLow = SimMath.round2(revMid * 0.52);
    final revHigh = SimMath.round2(revMid * 1.72);
    final breakevenWw = SimMath.round2(totalCost / 0.48);
    final financingNeed = SimMath.round2((upfront + prodAdj * 0.3 - comp.cashM).clamp(0.0, 10000.0));

    final risks = <String>[];
    if (!spec.insured) risks.add('Uninsured shoot: overruns hit 100% of cash.');
    if (upfront > comp.cashM * 0.45) risks.add('Upfront dev/cast fees consume >45% of liquid cash.');
    if (spec.ageRating == 'R' || spec.ageRating == 'NC-17') risks.add('${spec.ageRating} rating trims teen/family turnout.');
    if (spec.releaseStrategy == ReleaseStrategy.dayAndDate) risks.add('Day-and-date erodes legs & lifts piracy risk.');
    if (state.economy.strikeActive) risks.add('Active guild strike raises delay & overrun risk (+20%).');
    if (trend < 0.9) risks.add('${gDef.name} demand is currently soft (${trend.toStringAsFixed(2)}×).');
    if (risks.isEmpty) risks.add('Well-balanced risk profile for current market cycle.');

    final tradeoffs = <String>[
      if (loc.taxRebateRate >= 0.20) 'Tax rebate saves ~${SimMath.formatMoney(estRebate)} on wrap.' else 'Low tax rebate location (${loc.name}).',
      spec.plfEnabled ? 'PLF/IMAX boosts ticket price yield.' : 'No PLF limits event-opening upside.',
      spec.theatricalWindowDays >= 45 ? '${spec.theatricalWindowDays}d window protects box office & Pay-1 value.' : 'Short window rushes streaming but hurts legs.',
    ];

    final quads = switch (spec.targetAudience) {
      'family' => const {'Four-Quad': 0.22, 'Under 25': 0.26, 'Over 25': 0.14, 'Family': 0.30, 'Prestige': 0.08},
      'adult_prestige' => const {'Four-Quad': 0.10, 'Under 25': 0.12, 'Over 25': 0.36, 'Family': 0.04, 'Prestige': 0.38},
      'young_adult' => const {'Four-Quad': 0.18, 'Under 25': 0.44, 'Over 25': 0.20, 'Family': 0.08, 'Prestige': 0.10},
      'regional' => const {'Four-Quad': 0.32, 'Under 25': 0.28, 'Over 25': 0.26, 'Family': 0.10, 'Prestige': 0.04},
      _ => const {'Four-Quad': 0.34, 'Under 25': 0.24, 'Over 25': 0.22, 'Family': 0.12, 'Prestige': 0.08},
    };

    return ProjectForecast(
      availableCashM: comp.cashM,
      existingCommitmentsM: comp.contentCommitmentsM,
      upfrontCashNeededM: upfront,
      totalProjectCostM: totalCost,
      qualityLow: SimMath.round1((qMid - 11).clamp(15, 95)),
      qualityMid: SimMath.round1(qMid),
      qualityHigh: SimMath.round1((qMid + 11).clamp(20, 98)),
      revenueLowM: revLow,
      revenueMidM: revMid,
      revenueHighM: revHigh,
      worstCaseProfitM: SimMath.round2(revLow - totalCost),
      breakevenWorldwideM: breakevenWw,
      financingNeededM: financingNeed,
      opportunityCostNote: 'Locks ~${sDef.preWeeks + sDef.shootWeeks + sDef.postWeeks}w production slot & ${SimMath.formatMoney(prodAdj)} working capital.',
      risks: risks,
      tradeoffs: tradeoffs,
      quadrantShares: quads,
    );
  }

  /// Interactive production actions: creative meeting, rewrite, emergency budget, cast swap, restoration.
  static SimResult<String> holdCreativeMeeting(WorldState state, int movieId) {
    final m = state.movieById(movieId);
    if (m == null || (m.phase != ProductionPhase.preProduction && m.phase != ProductionPhase.shooting && m.phase != ProductionPhase.postProduction)) {
      return const SimResult.failure('Movie must be in active production.');
    }
    if (m.creativeConflictPenalty <= 0 && m.scriptQuality >= 88) {
      return const SimResult.failure('Team alignment is already strong.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    const cost = 0.35;
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return const SimResult.failure('Workshop costs \$0.35M.');
    }
    comp.ledger.spend(TxCategory.production, cost);
    m.creativeConflictPenalty = (m.creativeConflictPenalty - 2.0).clamp(0.0, 12.0);
    m.scriptQuality = SimMath.clamp(m.scriptQuality + 2.0, 20, 98);
    return SimResult.success(m.title, 'Creative alignment restored on "${m.title}" (+2 script, −2 clash penalty).');
  }

  static SimResult<String> rewriteScript(WorldState state, int movieId) {
    final m = state.movieById(movieId);
    if (m == null || (m.phase != ProductionPhase.preProduction && m.phase != ProductionPhase.shooting)) {
      return const SimResult.failure('Script rewrites only apply in pre-production or shooting.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    final cost = SimMath.round2((m.budgetBaselineM * 0.045).clamp(0.5, 6.0));
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Script rewrite costs ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.development, cost);
    m.spentM = SimMath.round2(m.spentM + cost);
    m.scriptQuality = SimMath.clamp(m.scriptQuality + state.rng.rangeDouble(3.0, 7.0), 25, 98);
    m.delaysDays += 7;
    m.phaseDaysElapsed -= 7;
    return SimResult.success(m.title, 'Rewrote "${m.title}" (+quality, +7d delay, ${SimMath.formatMoney(cost)}).');
  }

  static SimResult<String> injectEmergencyBudget(WorldState state, int movieId, double extraM) {
    final m = state.movieById(movieId);
    if (m == null || (m.phase != ProductionPhase.shooting && m.phase != ProductionPhase.postProduction)) {
      return const SimResult.failure('Emergency budget applies during shooting or post-production.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    final amt = SimMath.round2(extraM.clamp(0.5, 45.0));
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < amt) {
      return SimResult.failure('Need ${SimMath.formatMoney(amt)}.');
    }
    comp.ledger.spend(TxCategory.production, amt);
    m.spentM = SimMath.round2(m.spentM + amt);
    m.budgetM = SimMath.round2(m.budgetM + amt);
    m.delaysDays = (m.delaysDays - 7).clamp(0, 365);
    m.phaseDaysElapsed += 7;
    m.scriptQuality = SimMath.clamp(m.scriptQuality + (amt / 12.0).clamp(0.5, 4.0), 20, 99);
    return SimResult.success(m.title, 'Injected ${SimMath.formatMoney(amt)} into "${m.title}" (accelerated wrap & quality).');
  }

  static SimResult<String> replaceCastMember(WorldState state, int movieId, int oldTalentId, int newTalentId) {
    final m = state.movieById(movieId);
    if (m == null || (m.phase != ProductionPhase.preProduction && m.phase != ProductionPhase.shooting)) {
      return const SimResult.failure('Recasting is only possible before post-production.');
    }
    final nextT = state.talentById(newTalentId);
    if (nextT == null || nextT.retired || nextT.injuryDaysLeft > 0 || !nextT.isAvailableOn(state.calendar.dayIndex)) {
      return const SimResult.failure('Replacement talent unavailable.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    if (nextT.contractedCompanyId.isNotEmpty && nextT.contractedCompanyId != comp.id && nextT.contractProjectsLeft > 0) {
      return SimResult.failure('${nextT.name} is under exclusive contract elsewhere.');
    }
    final penalty = SimMath.round2(nextT.salaryM * 1.15);
    if (!state.sandboxMode && comp.cashM < penalty) {
      return SimResult.failure('Recasting fee requires ${SimMath.formatMoney(penalty)}.');
    }
    comp.ledger.spend(TxCategory.talentFee, penalty);
    m.leadCastIds.remove(oldTalentId);
    m.leadCastIds.add(newTalentId);
    m.profitShareByTalentId.remove(oldTalentId);
    final oldT = state.talentById(oldTalentId);
    if (oldT != null && oldT.bookedProjectTitle == m.title) {
      oldT.bookedUntilDay = state.calendar.dayIndex;
      oldT.bookedProjectTitle = '';
    }
    nextT.bookedUntilDay = state.calendar.dayIndex + 70;
    nextT.bookedProjectTitle = m.title;
    nextT.careerEarningsM = SimMath.round2(nextT.careerEarningsM + penalty);
    m.delaysDays += 7;
    m.phaseDaysElapsed -= 7;
    m.creativeConflictPenalty = (m.creativeConflictPenalty - 3.0).clamp(0.0, 12.0);
    return SimResult.success(nextT.name, 'Recast lead with ${nextT.name} (${SimMath.formatMoney(penalty)}, +7d delay).');
  }

  /// v48-restored Film Restoration & Anniversary Re-release!
  static SimResult<double> restoreAndRerelease(WorldState state, int movieId) {
    final m = state.movieById(movieId);
    if (m == null || m.phase != ProductionPhase.released || m.inTheaters) {
      return const SimResult.failure('Only closed released films can be restored.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    if (state.calendar.year - m.releaseYear < 2) {
      return const SimResult.failure('Wait at least 2 years after release before a restoration run.');
    }
    const restoreCost = 1.4;
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < restoreCost) {
      return const SimResult.failure('4K restoration requires \$1.4M.');
    }
    comp.ledger.spend(TxCategory.marketing, restoreCost, idempotencyKey: 'rest_c_${m.id}_${state.calendar.year}');
    final gross = SimMath.round2(
      (m.worldwideGrossM * 0.045 * (0.6 + m.audienceScore / 120.0)).clamp(0.6, 28.0),
    );
    final rental = SimMath.round2(gross * 0.48);
    if (!comp.ledger.earn(TxCategory.theatricalDomestic, rental, idempotencyKey: 'rest_r_${m.id}_${state.calendar.year}')) {
      return const SimResult.failure('Already restored this movie this year.');
    }
    m.domesticGrossM = SimMath.round2(m.domesticGrossM + gross * 0.65);
    m.intlGrossM = SimMath.round2(m.intlGrossM + gross * 0.35);
    m.studioRentalsTotalM = SimMath.round2(m.studioRentalsTotalM + rental);
    state.emitNews(
      category: NewsCategory.boxOfficeRecord,
      headline: '"${m.title}" 4K restoration returns to theaters',
      detail: 'Classic re-release earned ${SimMath.formatMoney(gross)} (${SimMath.formatMoney(rental)} studio rental).',
      sourceEntityType: 'movie',
      sourceEntityId: '${m.id}',
    );
    return SimResult.success(SimMath.round2(rental - restoreCost), 'Restoration netted ${SimMath.formatMoney(rental - restoreCost)}!');
  }

  /// Weekly production step called once per week (every 7th day) for every movie.
  static void tickWeekly(WorldState state) {
    final day = state.calendar.dayIndex;
    for (final m in state.movies) {
      final comp = state.companyById(m.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;

      if (m.phase != ProductionPhase.preProduction &&
          m.phase != ProductionPhase.shooting &&
          m.phase != ProductionPhase.postProduction &&
          m.phase != ProductionPhase.reshoot) {
        continue;
      }

      // Weekly phase burn routed strictly through the ledger with idempotency
      final weeklyKey = 'prod_${m.id}_w${state.calendar.weekIndex}';
      var phaseTotalWeeks = switch (m.phase) {
        ProductionPhase.preProduction => m.preWeeks,
        ProductionPhase.shooting => m.shootWeeks,
        ProductionPhase.postProduction => m.postWeeks,
        ProductionPhase.reshoot => 3,
        _ => 1,
      };
      if (phaseTotalWeeks < 1) phaseTotalWeeks = 1;

      final phaseBudgetShare = switch (m.phase) {
        ProductionPhase.preProduction => 0.12,
        ProductionPhase.shooting => 0.66,
        ProductionPhase.postProduction => 0.22,
        ProductionPhase.reshoot => 0.0, // paid upfront
        _ => 0.0,
      };

      final burn = SimMath.round2(m.budgetBaselineM * phaseBudgetShare / phaseTotalWeeks);
      if (burn > 0 && comp.ledger.spend(
            m.phase == ProductionPhase.postProduction
                ? TxCategory.postProduction
                : TxCategory.production,
            burn,
            idempotencyKey: weeklyKey,
          )) {
        m.spentM = SimMath.round2(m.spentM + burn);
        comp.contentCommitmentsM = (comp.contentCommitmentsM - burn).clamp(0.0, 50000.0);
      }

      // Production risks during shooting: overruns, delays, creative conflicts, tax rebates!
      if (m.phase == ProductionPhase.shooting) {
        final producer = state.talentById(m.crewIds['producer'] ?? 0);
        final riskBase = SimMath.clamp(
          0.16 - ((producer?.skill ?? 52.0) - 52.0) / 320.0 + (state.economy.strikeActive ? 0.20 : 0.0),
          0.03,
          0.42,
        );
        if (state.rng.chance(riskBase)) {
          var overrun = SimMath.round2(m.budgetBaselineM * state.rng.rangeDouble(0.015, 0.048));
          if (m.insured) {
            final claim = SimMath.round2(overrun * 0.55);
            comp.ledger.earn(
              TxCategory.insuranceClaim,
              claim,
              idempotencyKey: 'insclaim_${m.id}_w${state.calendar.weekIndex}',
            );
            overrun = SimMath.round2(overrun - claim);
          }
          comp.ledger.spend(
            TxCategory.production,
            overrun,
            idempotencyKey: 'ovr_${m.id}_w${state.calendar.weekIndex}',
          );
          m.spentM = SimMath.round2(m.spentM + overrun);
          m.overrunM = SimMath.round2(m.overrunM + overrun);
          m.budgetM = SimMath.round2(m.budgetM + overrun);
          if (state.rng.chance(0.45)) {
            m.delaysDays += 7;
            m.phaseDaysElapsed -= 7; // pushes wrap back by 1 week
          }
          if (comp.isPlayer && overrun >= 0.8) {
            state.emitNews(
              category: NewsCategory.productionDelay,
              headline: 'Overrun on "${m.title}" (+${SimMath.formatMoney(overrun)})',
              detail: m.insured
                  ? 'Production insurance softened the hit.'
                  : 'Consider assigning an experienced producer or buying insurance.',
              sourceEntityType: 'movie',
              sourceEntityId: '${m.id}',
            );
          }
        }

        // Creative differences on high-ego star/director sets
        if (state.rng.chance(0.05) && comp.isPlayer) {
          m.creativeConflictPenalty = SimMath.clamp(m.creativeConflictPenalty + 2.5, 0, 12);
          state.pendingDecisions.add(PendingDecision(
            id: state.ids.next(),
            category: NewsCategory.talentDispute,
            title: 'Creative clash on "${m.title}"',
            prompt: 'Director and lead disagree sharply on the third act. How do you intervene?',
            createdDay: day,
            expiresDay: day + 21,
            relatedEntityType: 'movie',
            relatedEntityId: m.id,
            options: const [
              DecisionOption(id: 'back_director', label: 'Back director\'s vision', description: 'Critics appreciate cohesion; small morale dip.', cashDeltaM: 0, repDelta: 1, qualityDelta: 3, delayDays: 0),
              DecisionOption(id: 'script_doctor', label: 'Hire script doctor (-\$1.8M)', description: 'Fix third act with a 1-week pause.', cashDeltaM: -1.8, repDelta: 0, qualityDelta: 5, delayDays: 7),
              DecisionOption(id: 'push_through', label: 'Ignore & stay on schedule', description: 'Saves cash, hurts cut quality.', cashDeltaM: 0, repDelta: -1, qualityDelta: -4, delayDays: 0),
            ],
          ));
        }

        // Accrue regional tax incentives during shooting (paid cleanly on wrap!)
        final loc = ContentData.location(m.locationId);
        final rawRebate = burn * loc.taxRebateRate;
        final room = (loc.rebateCapM - m.taxIncentiveAccruedM).clamp(0.0, loc.rebateCapM);
        final gain = rawRebate.clamp(0.0, room);
        m.taxIncentiveAccruedM = SimMath.round2(m.taxIncentiveAccruedM + gain);
      }

      // Advance phase clock
      m.phaseDaysElapsed += 7;
      final neededDays = phaseTotalWeeks * 7;
      if (m.phaseDaysElapsed >= neededDays) {
        m.phaseDaysElapsed = 0;
        if (m.phase == ProductionPhase.preProduction) {
          m.phase = ProductionPhase.shooting;
        } else if (m.phase == ProductionPhase.shooting) {
          m.phase = ProductionPhase.postProduction;
          if (m.taxIncentiveAccruedM > 0) {
            comp.ledger.earn(
              TxCategory.taxIncentive,
              m.taxIncentiveAccruedM,
              idempotencyKey: 'tax_${m.id}',
            );
          }
        } else if (m.phase == ProductionPhase.postProduction || m.phase == ProductionPhase.reshoot) {
          final wasReshoot = m.phase == ProductionPhase.reshoot;
          evaluateFinalQuality(state, m);
          if (wasReshoot) {
            final lift = state.rng.rangeDouble(3.5, 8.5);
            m.audienceScore = SimMath.clamp(m.audienceScore + lift, 5, 99);
            m.criticScore = SimMath.clamp(m.criticScore + lift * 0.6, 5, 99);
            m.qualityOverall = SimMath.round1((m.audienceScore + m.criticScore) / 2.0);
          }
          m.postProduction.finalDelivered = true;
          m.phase = ProductionPhase.ready;
          // Free attached talent only if booked to THIS movie (never clobber another!)
          for (final tid in m.allAttachedTalentIds) {
            final t = state.talentById(tid);
            if (t != null && t.bookedUntilDay > day && t.bookedProjectTitle == m.title) {
              t.bookedUntilDay = day;
              t.bookedProjectTitle = '';
            }
          }
          if (comp.isPlayer) {
            state.emitNews(
              category: NewsCategory.upcomingRelease,
              headline: '"${m.title}" wrapped & ready for release',
              detail: 'Final internal cut quality: ${m.qualityOverall.round()}/100. Choose release window & marketing.',
              sourceEntityType: 'movie',
              sourceEntityId: '${m.id}',
              priority: 'important',
            );
          }
        }
      }
    }
  }

  /// Computes quality from creative craft, crew roles, theme fit, format, and post — NOT budget alone!
  static void evaluateFinalQuality(WorldState state, MovieEntity m) {
    final gDef = ContentData.genre(m.genreId);
    final loc = ContentData.location(m.locationId);
    final cam = ContentData.cameraFormat(m.cameraFormatId);
    final dir = state.talentById(m.crewIds['director'] ?? 0);
    final writer = state.talentById(m.crewIds['writer'] ?? 0);
    final dp = state.talentById(m.crewIds['cinematographer'] ?? 0);
    final ed = state.talentById(m.crewIds['editor'] ?? 0);
    final comp = state.talentById(m.crewIds['composer'] ?? 0);
    final pd = state.talentById(m.crewIds['production_designer'] ?? 0);
    final vfx = state.talentById(m.crewIds['vfx_supervisor'] ?? 0);
    final stunt = state.talentById(m.crewIds['stunt_team'] ?? 0);

    final leads = m.leadCastIds.map(state.talentById).whereType<TalentMember>().toList();
    final castSkill = leads.isEmpty
        ? 55.0
        : leads.fold(0.0, (s, t) => s + t.skill * (1.0 - t.fatigue * 0.002)) / leads.length;

    final scriptEff = m.scriptQuality * 0.72 + (writer?.skill ?? 58.0) * 0.28;
    final dirScore = (dir?.skill ?? 58.0) * (dir?.fitForGenre(m.genreId) ?? 1.0);

    // Supporting craft crew average
    final crewList = [dp, ed, comp, pd, vfx, stunt].whereType<TalentMember>().toList();
    final craftCrewScore = crewList.isEmpty
        ? 58.0
        : crewList.fold(0.0, (s, t) => s + t.skill) / crewList.length;

    // Post-production effort (0.3..1.3 normalized around 0.7)
    final post = m.postProduction;
    final postAvg = (post.editingEffort + post.musicEffort + post.soundDesignEffort +
            post.colorGradingEffort + post.vfxEffort) /
        5.0;
    final postBonus = (postAvg - 0.7) * 14.0;

    // Production method synergy
    var methodBonus = 0.0;
    if (m.productionMethod == 'virtual_stage' && (m.genreId == 'scifi' || m.genreId == 'fantasy')) {
      methodBonus = 3.5;
    } else if (m.productionMethod == 'practical' && (m.genreId == 'action' || m.genreId == 'drama')) {
      methodBonus = 3.0;
    }

    // Theme compatibility
    final themeBonus = m.themeId.isEmpty
        ? 0.0
        : (ContentData.theme(m.themeId)?.qualityBonusFor(m.genreId) ?? 0.0);

    // Mild budget adequacy factor (underfunded hurts slightly; throwing money never guarantees a masterpiece!)
    final sDef = ContentData.scaleDef(m.scale);
    final budgetRatio = SimMath.clamp(m.budgetM / (sDef.defaultBudget * gDef.budgetBias), 0.65, 1.15);
    final budgetAdj = (budgetRatio - 0.90) * 12.0;

    final coreCraft = 0.29 * scriptEff +
        0.24 * dirScore +
        0.20 * castSkill +
        0.15 * craftCrewScore +
        0.12 * (55.0 + budgetAdj * 2.5) +
        postBonus +
        methodBonus +
        themeBonus +
        loc.craftBonus +
        cam.craftBonus -
        m.creativeConflictPenalty +
        state.rng.gauss(stdDev: 4.2);

    final overall = SimMath.clamp(coreCraft, 12, 96);
    final rCrit = ContentData.ratingCriticBonus[m.ageRating] ?? 0.0;
    final critic = SimMath.clamp(overall + gDef.criticBias + rCrit + state.rng.gauss(stdDev: 3.5), 8, 99);
    final starAudBoost = SimMath.clamp(
      leads.fold(0.0, (s, t) => s + t.starPower) * 0.9,
      0.0,
      7.5,
    );
    final aud = SimMath.clamp(overall + gDef.audienceBias + starAudBoost + state.rng.gauss(stdDev: 3.5), 8, 99);

    m.criticScore = SimMath.round1(critic);
    m.audienceScore = SimMath.round1(aud);
    m.qualityOverall = SimMath.round1((overall + critic + aud) / 3.0);
    m.wordOfMouth = SimMath.round4(SimMath.clamp(aud / 100.0 * 0.72 + critic / 100.0 * 0.28, 0.15, 0.96));
  }
}
