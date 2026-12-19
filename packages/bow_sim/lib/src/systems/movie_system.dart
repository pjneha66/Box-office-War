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
    for (final tid in attached) {
      final t = state.talentById(tid);
      if (t == null) continue;
      if (!t.isAvailableOn(state.calendar.dayIndex)) {
        return SimResult.failure('${t.name} is currently unavailable.');
      }
      talentFeesM += t.quoteFee(scaleMultiplier: scaleFeeMult, companyId: comp.id);
      bookedList.add(t);
    }

    // Facilities reduce dev/production cost modestly
    final stageLvl = comp.facilities['soundstage'] ?? 0;
    final vfxLvl = comp.facilities['vfx_facility'] ?? 0;
    final costDiscount = SimMath.clamp(stageLvl * 0.03 + vfxLvl * 0.025, 0.0, 0.22);
    final devCost = SimMath.round2(sDef.devCost * (1.0 - costDiscount));
    final insuranceCost = spec.insured ? SimMath.round2(spec.budgetM * 0.022) : 0.0;
    final upfrontTotal = SimMath.round2(devCost + talentFeesM + cam.costM + insuranceCost);

    if (comp.isPlayer && !state.sandboxMode && comp.cashM < upfrontTotal) {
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

    for (final t in bookedList) {
      t.bookedUntilDay = state.calendar.dayIndex + totalDays + 10;
      t.bookedProjectTitle = cleanTitle;
      final paid = t.quoteFee(scaleMultiplier: scaleFeeMult, companyId: comp.id);
      t.careerEarningsM = SimMath.round2(t.careerEarningsM + paid);
      t.fatigue = SimMath.clamp(t.fatigue + 12, 0, 100);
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
    final comp = state.companyById(m.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company not found.');
    final extraDubs = (dubbingLanguages.length - m.postProduction.dubbingLanguages.length).clamp(0, 12);
    final dubCost = extraDubs * 0.45;
    if (dubCost > 0 && comp.isPlayer && !state.sandboxMode && comp.cashM < dubCost) {
      return SimResult.failure('Dubbing requires ${SimMath.formatMoney(dubCost)}.');
    }
    if (dubCost > 0) {
      comp.ledger.spend(TxCategory.postProduction, dubCost);
      m.spentM = SimMath.round2(m.spentM + dubCost);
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

  /// Unlocks & selects an alternate / director's cut (lifts critics, minor audience risk).
  static SimResult<MovieEntity> selectCut(WorldState state, int movieId, String cutName) {
    final m = state.movieById(movieId);
    if (m == null || m.phase != ProductionPhase.ready) {
      return const SimResult.failure('Cut can only be switched while ready.');
    }
    if (cutName != 'theatrical' && cutName != 'directors' && cutName != 'extended') {
      return const SimResult.failure('Unknown cut option.');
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
          // Free attached talent cleanly
          for (final tid in m.allAttachedTalentIds) {
            final t = state.talentById(tid);
            if (t != null && t.bookedUntilDay > day) {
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
