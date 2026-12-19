/// v60 Game Development & Publishing system.
///
/// Complete offline pipeline:
///   concept → design → prototype → production → alpha → beta → QA →
///   release prep → launch → live ops / post-launch support → end of support.
///
/// Costs are paid through the company ledger; revenue is recognised only when
/// a real game launches. High budgets improve expected quality with strong
/// diminishing returns and never guarantee success — delays, scope creep,
/// bugs, creative problems and crunch all feed deterministic RNG rolls isolated
/// to each project's own timeline.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../core/rng.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/world_state.dart';
import 'era_system.dart';

class GameProjectSpec {
  const GameProjectSpec({
    required this.title,
    required this.genreId,
    required this.platforms,
    required this.monetization,
    required this.budgetM,
    required this.teamSize,
    this.engineId = 'inhouse',
    this.artDirection = 'stylized',
    this.scope = 'medium',
    this.storyFocus = 55.0,
    this.playabilityFocus = 55.0,
    this.techFocus = 55.0,
    this.marketingBudgetM = 0.0,
    this.isLiveService = false,
    this.franchiseId = 0,
    this.sequelOfId = 0,
  });

  final String title;
  final String genreId;
  final List<String> platforms;
  final GameMonetization monetization;
  final double budgetM;
  final int teamSize;
  final String engineId;
  final String artDirection;
  final String scope;
  final double storyFocus;
  final double playabilityFocus;
  final double techFocus;
  final double marketingBudgetM;
  final bool isLiveService;
  final int franchiseId;
  final int sequelOfId;
}

class GameForecast {
  const GameForecast({
    required this.expectedQuality,
    required this.expectedUnitsM,
    required this.expectedLifetimeRevenueM,
    required this.expectedServerCostM,
    required this.productionCostM,
    required this.riskScore,
    required this.verdict,
  });

  final double expectedQuality;
  final double expectedUnitsM;
  final double expectedLifetimeRevenueM;
  final double expectedServerCostM;
  final double productionCostM;
  final double riskScore; // 0..1
  final String verdict;

  double get expectedNetM =>
      SimMath.round2(expectedLifetimeRevenueM - productionCostM - expectedServerCostM);
}

class GameStudioSystem {
  GameStudioSystem._();

  static const Map<GameStudioTier, double> foundCostM = {
    GameStudioTier.indie: 2.5,
    GameStudioTier.mobile: 6.0,
    GameStudioTier.midSize: 18.0,
    GameStudioTier.aaa: 60.0,
  };

  static const Map<String, double> engineCostMult = {
    'inhouse': 1.0,
    'unity_like': 1.08,
    'unreal_like': 1.22,
    'proprietary': 1.38,
  };

  static const Map<String, double> engineQualityBonus = {
    'inhouse': 0.0,
    'unity_like': 2.0,
    'unreal_like': 4.5,
    'proprietary': 6.5,
  };

  static const List<GameProjectStage> stageOrder = [
    GameProjectStage.concept,
    GameProjectStage.design,
    GameProjectStage.prototype,
    GameProjectStage.production,
    GameProjectStage.alpha,
    GameProjectStage.beta,
    GameProjectStage.qa,
    GameProjectStage.releasePrep,
  ];

  static const Map<String, double> scopeMult = {
    'small': 0.65,
    'medium': 1.0,
    'large': 1.55,
    'aaaa': 2.2,
  };

  // ── Studio lifecycle ───────────────────────────────────────────────────────

  static SimResult<GameStudio> foundStudio(
    WorldState state, {
    required String companyId,
    required String name,
    required GameStudioTier tier,
    String engineId = 'inhouse',
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company is not active.');
    }
    if (comp.isPlayer && !EraSystem.isAvailable(state, BusinessLine.gameStudio)) {
      return const SimResult.failure('Game studios unlock in the Mobile Gaming era (2010+).');
    }
    if (state.empire.gameStudios.where((s) => s.ownerCompanyId == companyId).length >= 6) {
      return const SimResult.failure('A company may operate at most 6 game studios.');
    }
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a studio name.');
    final cost = foundCostM[tier]!;
    final key = 'gstudio_${companyId}_${clean.toLowerCase()}_${state.calendar.dayIndex}';
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost, idempotencyKey: key)) {
      return const SimResult.failure('Studio already founded today or insufficient funds.');
    }
    final studio = GameStudio(
      id: state.ids.next(),
      ownerCompanyId: companyId,
      name: clean,
      tier: tier,
      staff: tier.baseStaff,
      reputation: comp.reputation * 0.55,
      techLevel: tier == GameStudioTier.aaa ? 4 : (tier == GameStudioTier.midSize ? 3 : 2),
      engineId: engineId,
      foundedDay: state.calendar.dayIndex,
      visualSeed: state.ids.next(),
    );
    state.empire.gameStudios.add(studio);
    state.emitNews(
      category: NewsCategory.upcomingRelease,
      headline: '${comp.name} founds ${tier.label} "$clean"',
      detail: 'Setup investment ${SimMath.formatMoney(cost)}; ${studio.staff} developers on staff.',
      sourceEntityType: 'game_studio',
      sourceEntityId: '${studio.id}',
    );
    return SimResult.success(studio, 'Founded $clean.');
  }

  static SimResult<GameStudio> expandStudio(
    WorldState state,
    int studioId, {
    required int addStaff,
  }) {
    final studio = state.empire.studioById(studioId);
    if (studio == null) return const SimResult.failure('Studio not found.');
    final comp = state.companyById(studio.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company missing.');
    final add = addStaff.clamp(1, 400);
    if (studio.staff + add > studio.tier.maxStaff) {
      return SimResult.failure('${studio.tier.label} caps at ${studio.tier.maxStaff} staff.');
    }
    final cost = SimMath.round2(add * 0.035);
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost,
        idempotencyKey: 'gstudio_exp_${studio.id}_${studio.staff}_${state.calendar.dayIndex}')) {
      return const SimResult.failure('Could not fund hiring.');
    }
    studio.staff += add;
    return SimResult.success(studio, 'Hired $add developers.');
  }

  static SimResult<GameStudio> upgradeTech(WorldState state, int studioId) {
    final studio = state.empire.studioById(studioId);
    if (studio == null) return const SimResult.failure('Studio not found.');
    if (studio.techLevel >= 10) return const SimResult.failure('Studio tech is already maxed.');
    final comp = state.companyById(studio.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company missing.');
    final cost = SimMath.round2(4.0 + studio.techLevel * 3.5);
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost,
        idempotencyKey: 'gstudio_tech_${studio.id}_${studio.techLevel}')) {
      return SimResult.failure('Tech upgrade needs ${SimMath.formatMoney(cost)}.');
    }
    studio.techLevel++;
    return SimResult.success(studio, 'Studio tech upgraded to level ${studio.techLevel}.');
  }

  // ── Forecasting & benchmarks ───────────────────────────────────────────────

  /// Minimum sensible budget for a project at the studio's tier.
  static double minBudgetM(GameStudioTier tier, GameGenre genre, int platformCount) {
    final base = switch (tier) {
      GameStudioTier.indie => 0.6,
      GameStudioTier.mobile => 1.5,
      GameStudioTier.midSize => 6.0,
      GameStudioTier.aaa => 28.0,
    };
    return SimMath.round2(base * genre.costIntensity * (1.0 + 0.12 * (platformCount - 1)));
  }

  static double benchmarkBudgetM(GameStudioTier tier, String genreId, String scope, int platformCount) {
    final genre = GameGenre.fromId(genreId);
    final base = switch (tier) {
      GameStudioTier.indie => 1.8,
      GameStudioTier.mobile => 4.5,
      GameStudioTier.midSize => 16.0,
      GameStudioTier.aaa => 70.0,
    };
    return SimMath.round2(
        base * genre.costIntensity * (scopeMult[scope] ?? 1.0) * (1.0 + 0.10 * (platformCount - 1)));
  }

  static double _platformReach(WorldState state, List<String> platformIds) {
    var reach = 0.0;
    for (final id in platformIds) {
      final p = GamePlatform.fromId(id);
      reach += p.revenueShare * p.addressableShare;
    }
    return SimMath.clamp(reach, 0.1, 3.2);
  }

  /// Recommended headcount for a project of [scope] at this studio tier.
  static int recommendedTeamSize(GameStudioTier tier, String scope) =>
      _teamNeed(tier, scope).round().clamp(2, 6000);

  static double _teamNeed(GameStudioTier tier, String scope) {
    final base = switch (tier) {
      GameStudioTier.indie => 8,
      GameStudioTier.mobile => 20,
      GameStudioTier.midSize => 55,
      GameStudioTier.aaa => 140,
    };
    return base * (scopeMult[scope] ?? 1.0);
  }

  /// Deterministic 0..100 quality estimate for a prospective project.
  static double expectedQuality(WorldState state, GameStudio studio, GameProjectSpec spec) {
    final tier = studio.tier;
    final bench = benchmarkBudgetM(tier, spec.genreId, spec.scope, spec.platforms.length);
    final budgetRatio = spec.budgetM / bench;
    // Diminishing returns: overspending past ~1.5x adds little.
    final budgetScore = 58.0 + 26.0 * (1.0 - 1.0 / (1.0 + budgetRatio * 0.9));
    final teamRatio = spec.teamSize / _teamNeed(tier, spec.scope);
    final teamScore = 14.0 * SimMath.clamp(teamRatio, 0.2, 1.15);
    final engineScore = (engineQualityBonus[spec.engineId] ?? 0.0) + (studio.techLevel - 1) * 1.4;
    final focus = (spec.storyFocus + spec.playabilityFocus + spec.techFocus) / 3.0;
    final focusScore = (focus - 50.0) * 0.18;
    final repScore = (studio.reputation - 40.0) * 0.08;
    return SimMath.clamp(
      budgetScore * 0.62 + teamScore + engineScore + focusScore + repScore + 6.0,
      8.0,
      96.0,
    );
  }

  static GameForecast forecast(WorldState state, GameStudio studio, GameProjectSpec spec) {
    final q = expectedQuality(state, studio, spec);
    // Expected outcome is below the optimistic ceiling: quality variance is real.
    final expectedQ = q - 4.0;
    final genre = GameGenre.fromId(spec.genreId);
    final reach = _platformReach(state, spec.platforms);
    final grossAll = (spec.budgetM + spec.marketingBudgetM * 0.9) * 3.35;
    final qualityFactor = SimMath.clamp(SimMath.powSafe(expectedQ / 62.0, 2.15), 0.12, 2.8);
    final monetMult = switch (spec.monetization) {
      GameMonetization.premium => 1.0,
      GameMonetization.freeToPlay => 1.25,
      GameMonetization.adSupported => 0.8,
      GameMonetization.subscription => 0.72,
    };
    final baseDemand = (0.65 + spec.budgetM * 0.045) * genre.demandMult * reach * qualityFactor * monetMult;
    final units = SimMath.clamp(baseDemand, 0.02, 180.0);
    const commission = 0.2;
    final lifetime = SimMath.round2(grossAll * qualityFactor * genre.demandMult * reach * monetMult * 0.55 * (1 - commission) * 1.35);
    final serverCost = spec.monetization == GameMonetization.premium || !spec.isLiveService
        ? 0.0
        : SimMath.round2(lifetime * 0.11);
    final risk = SimMath.clamp(0.72 - (spec.teamSize / (_teamNeed(studio.tier, spec.scope) + 1)) * 0.22 + (1 - spec.budgetM / (benchmarkBudgetM(studio.tier, spec.genreId, spec.scope, spec.platforms.length) + 0.01)) * 0.2, 0.1, 0.95);
    final net = lifetime - spec.budgetM - spec.marketingBudgetM - serverCost;
    final verdict = net > spec.budgetM * 0.5
        ? 'Strong upside'
        : net > 0
            ? 'Modest upside'
            : 'High risk of loss';
    return GameForecast(
      expectedQuality: SimMath.round1(expectedQ),
      expectedUnitsM: SimMath.round2(units),
      expectedLifetimeRevenueM: lifetime,
      expectedServerCostM: serverCost,
      productionCostM: SimMath.round2(spec.budgetM + spec.marketingBudgetM),
      riskScore: SimMath.round2(risk),
      verdict: verdict,
    );
  }

  // ── Greenlight & pipeline actions ──────────────────────────────────────────

  static SimResult<GameProject> greenlight(
    WorldState state, {
    required int studioId,
    required GameProjectSpec spec,
  }) {
    final studio = state.empire.studioById(studioId);
    if (studio == null) return const SimResult.failure('Studio not found.');
    final comp = state.companyById(studio.ownerCompanyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Owner company is not active.');
    if (comp.isPlayer && !EraSystem.isAvailable(state, BusinessLine.gameStudio)) {
      return const SimResult.failure('Game development is not yet available in this era.');
    }
    final clean = spec.title.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a game title.');
    final genre = GameGenre.fromId(spec.genreId);
    if (spec.platforms.isEmpty) return const SimResult.failure('Select at least one platform.');
    final minBudget = minBudgetM(studio.tier, genre, spec.platforms.length);
    if (spec.budgetM < minBudget) {
      return SimResult.failure('${studio.tier.label} minimum budget for this genre is ${SimMath.formatMoney(minBudget)}.');
    }
    if (spec.budgetM > 600) return const SimResult.failure('Budget exceeds the \$600M project ceiling.');
    final team = spec.teamSize.clamp(1, studio.staff);
    final active = state.empire.gameProjects.where((p) =>
        p.studioId == studio.id && p.stage.isPreLaunch && !p.cancelled).length;
    final maxConcurrent = studio.tier == GameStudioTier.indie ? 1 : (studio.tier == GameStudioTier.mobile ? 2 : 3);
    if (active >= maxConcurrent) {
      return SimResult.failure('${studio.name} already has $active projects in development (max $maxConcurrent).');
    }

    final q = expectedQuality(state, studio, GameProjectSpec(
      title: clean,
      genreId: spec.genreId,
      platforms: spec.platforms,
      monetization: spec.monetization,
      budgetM: spec.budgetM,
      teamSize: team,
      engineId: spec.engineId,
      artDirection: spec.artDirection,
      scope: spec.scope,
      storyFocus: spec.storyFocus,
      playabilityFocus: spec.playabilityFocus,
      techFocus: spec.techFocus,
      marketingBudgetM: spec.marketingBudgetM,
      isLiveService: spec.isLiveService,
      franchiseId: spec.franchiseId,
      sequelOfId: spec.sequelOfId,
    ));

    final timeMult = (scopeMult[spec.scope] ?? 1.0) * genre.costIntensity;
    final speed = SimMath.clamp(team / _teamNeed(studio.tier, spec.scope), 0.35, 1.5);
    final totalDays = (SimMath.clampInt((310 * timeMult / (0.6 + speed * 0.6)).round(), 90, 1400));
    final firstStage = stageOrder.first;
    final firstDays = SimMath.clampInt((firstStage.baseDays * timeMult / (0.6 + speed * 0.6)).round(), 5, 180);

    final project = GameProject(
      id: state.ids.next(),
      studioId: studio.id,
      ownerCompanyId: comp.id,
      title: clean,
      genreId: genre.id,
      platforms: List.of(spec.platforms),
      monetization: spec.monetization,
      stage: firstStage,
      stageDaysLeft: firstDays,
      budgetM: SimMath.round2(spec.budgetM),
      teamSize: team,
      engineId: spec.engineId,
      artDirection: spec.artDirection,
      scope: spec.scope,
      storyQuality: SimMath.round1(SimMath.clamp(spec.storyFocus + (q - 55) * 0.45, 5, 95)),
      techQuality: SimMath.round1(SimMath.clamp(spec.techFocus + (q - 55) * 0.45 + (engineQualityBonus[spec.engineId] ?? 0) * 0.5, 5, 95)),
      gameplayQuality: SimMath.round1(SimMath.clamp(spec.playabilityFocus + (q - 55) * 0.45, 5, 95)),
      bugLevel: SimMath.round1(6 + genre.costIntensity * 8),
      qualityOverall: SimMath.round1(q),
      isLiveService: spec.isLiveService ||
          spec.monetization == GameMonetization.freeToPlay ||
          spec.monetization == GameMonetization.adSupported,
      franchiseId: spec.franchiseId,
      sequelOfId: spec.sequelOfId,
      visualSeed: state.ids.next(),
      hype: SimMath.round1(SimMath.clamp(spec.marketingBudgetM * 2.2, 0, 35)),
    );
    state.empire.gameProjects.add(project);
    state.emitNews(
      category: NewsCategory.upcomingRelease,
      headline: '${studio.name} greenlights "$clean"',
      detail: '${genre.label} for ${spec.platforms.map((p) => GamePlatform.fromId(p).label).join(', ')} · '
          'budget ${SimMath.formatMoney(spec.budgetM)} · ETA ~${(totalDays / 30).round()} months.',
      sourceEntityType: 'game_project',
      sourceEntityId: '${project.id}',
    );
    return SimResult.success(project, 'Greenlit "$clean".');
  }

  static SimResult<GameProject> addMarketing(
    WorldState state,
    int projectId,
    double amountM,
  ) {
    final p = state.empire.projectById(projectId);
    if (p == null) return const SimResult.failure('Game project not found.');
    if (p.cancelled) return const SimResult.failure('Project was cancelled.');
    final comp = state.companyById(p.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company missing.');
    final amt = SimMath.round2(SimMath.clamp(amountM, 0.1, 100.0));
    if (!comp.ledger.spend(TxCategory.gameMarketing, amt,
        idempotencyKey: 'gmark_${p.id}_${state.calendar.dayIndex}_${(amt * 100).round()}')) {
      return const SimResult.failure('Marketing already booked today or insufficient funds.');
    }
    p.marketingSpendM = SimMath.round2(p.marketingSpendM + amt);
    // Diminishing-returns hype: first dollars matter most.
    final gain = 38.0 * (amt / (amt + 5.0 + p.hype * 0.28));
    p.hype = SimMath.round1(SimMath.clamp(p.hype + gain, 0, 100));
    return SimResult.success(p, 'Added ${SimMath.formatMoney(amt)} marketing (hype ${p.hype.round()}).');
  }

  /// Dedicated QA pass: reduces defect load depending on studio QA level.
  static SimResult<GameProject> runQaPass(WorldState state, int projectId) {
    final p = state.empire.projectById(projectId);
    if (p == null) return const SimResult.failure('Game project not found.');
    if (!p.stage.isPreLaunch || p.stage.index < GameProjectStage.beta.index) {
      return const SimResult.failure('QA passes are available from beta onward.');
    }
    final studio = state.empire.studioById(p.studioId);
    final comp = state.companyById(p.ownerCompanyId);
    if (studio == null || comp == null) return const SimResult.failure('Studio missing.');
    final cost = SimMath.round2(0.8 + p.budgetM * 0.035 + p.teamSize * 0.01);
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost,
        idempotencyKey: 'gqa_${p.id}_${state.calendar.dayIndex}')) {
      return const SimResult.failure('QA pass already run today or insufficient funds.');
    }
    final reduction = SimMath.clamp(0.35 + studio.qualityAssuranceLevel * 0.09, 0.3, 0.8);
    p.bugLevel = SimMath.round1(p.bugLevel * (1.0 - reduction));
    studio.qualityAssuranceLevel = SimMath.clampInt(studio.qualityAssuranceLevel + (studio.qualityAssuranceLevel < 5 ? 1 : 0), 1, 5);
    return SimResult.success(p, 'QA pass cut defects to ${p.bugLevel.round()} / 100.');
  }

  static SimResult<GameProject> cancelProject(WorldState state, int projectId, {String reason = ''}) {
    final p = state.empire.projectById(projectId);
    if (p == null) return const SimResult.failure('Game project not found.');
    if (p.cancelled) return const SimResult.failure('Project is already cancelled.');
    if (p.stage.isLive) return const SimResult.failure('Live games are retired through end of support.');
    p.cancelled = true;
    p.stage = GameProjectStage.cancelled;
    p.stageDaysLeft = 0;
    return SimResult.success(p, 'Cancelled "${p.title}".${reason.isEmpty ? '' : ' $reason'}');
  }

  /// Retires a live game at any point.
  static SimResult<GameProject> retireGame(WorldState state, int projectId) {
    final p = state.empire.projectById(projectId);
    if (p == null) return const SimResult.failure('Game project not found.');
    if (!p.stage.isLive) return const SimResult.failure('Only live games can be retired.');
    p.stage = GameProjectStage.endOfSupport;
    p.mauM = 0.0;
    return SimResult.success(p, 'Retired "${p.title}".');
  }

  // ── Simulation ticks ───────────────────────────────────────────────────────

  /// Daily: advances every pre-launch project's stage timeline and resolves
  /// development events (delays, scope creep, creative problems, crunch).
  static void tickDaily(WorldState state) {
    if (state.empire.gameProjects.isEmpty) return;
    final rng = state.rng;
    for (final p in state.empire.gameProjects) {
      if (p.cancelled || !p.stage.isPreLaunch) continue;
      // Out-of-cash projects stall and accumulate defects.
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null) continue;
      if (comp.cashM < 0.05 && p.spentM < p.budgetM) {
        p.bugLevel = SimMath.clamp(p.bugLevel + 0.35, 0, 100);
        p.delayDays += 1;
        continue;
      }
      p.stageDaysLeft--;
      if (p.stageDaysLeft > 0) continue;

      // Resolve one development event per stage boundary.
      _resolveStageEvent(state, p, rng);

      final idx = stageOrder.indexOf(p.stage);
      if (idx < 0 || idx >= stageOrder.length - 1) {
        // releasePrep finished → launch.
        _launch(state, p);
      } else {
        final next = stageOrder[idx + 1];
        final speed = SimMath.clamp(p.teamSize / _teamNeed(studioTierOf(state, p), p.scope), 0.35, 1.5);
        final base = next.baseDays * (scopeMult[p.scope] ?? 1.0) * GameGenre.fromId(p.genreId).costIntensity;
        p.stage = next;
        p.stageDaysLeft = SimMath.clampInt((base / (0.6 + speed * 0.6)).round() + p.delayDays.clamp(0, 30), 3, 300);
      }
    }
  }

  static GameStudioTier studioTierOf(WorldState state, GameProject p) =>
      state.empire.studioById(p.studioId)?.tier ?? GameStudioTier.indie;

  static void _resolveStageEvent(WorldState state, GameProject p, SeededRng rng) {
    final roll = rng.nextDouble();
    final quality = p.qualityOverall;
    // Well-funded, well-staffed projects with high quality suffer fewer incidents.
    final incidentChance = SimMath.clamp(0.26 - (quality - 55) * 0.0035, 0.06, 0.34);
    if (roll > incidentChance) return;
    final kind = rng.nextDouble();
    if (kind < 0.32) {
      // Scope creep
      p.stageDaysLeft += 10 + rng.rangeInt(0, 18);
      p.delayDays += 12;
      p.bugLevel = SimMath.clamp(p.bugLevel + 3.5, 0, 100);
    } else if (kind < 0.58) {
      // Technical debt spike
      p.bugLevel = SimMath.clamp(p.bugLevel + 9.0, 0, 100);
      p.techQuality = SimMath.clamp(p.techQuality - 4.0, 5, 99);
    } else if (kind < 0.78) {
      // Creative problem
      p.storyQuality = SimMath.clamp(p.storyQuality - 5.0, 5, 99);
      p.gameplayQuality = SimMath.clamp(p.gameplayQuality - 2.5, 5, 99);
    } else {
      // Crunch: burns extra cash and morale, small delay
      final crunch = SimMath.round2(p.budgetM * 0.045 + 0.15);
      final comp = state.companyById(p.ownerCompanyId);
      comp?.ledger.spend(TxCategory.gameDevelopment, crunch,
          idempotencyKey: 'gcrunch_${p.id}_${state.calendar.dayIndex}');
      p.spentM = SimMath.round2(p.spentM + crunch);
      p.delayDays += 4;
      p.bugLevel = SimMath.clamp(p.bugLevel + 2.0, 0, 100);
    }
    _recomputeQuality(p);
  }

  static void _recomputeQuality(GameProject p) {
    p.qualityOverall = SimMath.round1(SimMath.clamp(
      p.storyQuality * 0.30 + p.gameplayQuality * 0.40 + p.techQuality * 0.30,
      5.0,
      99.0,
    ));
  }

  /// Weekly: studio payroll + development budget burn.
  static void tickWeekly(WorldState state) {
    final week = state.calendar.weekIndex;
    for (final studio in state.empire.gameStudios) {
      final comp = state.companyById(studio.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      final payroll = SimMath.round2(studio.monthlyPayrollM * 12.0 / 52.0);
      final paid = comp.ledger.spend(TxCategory.gameStudioPayroll, payroll,
          idempotencyKey: 'gpay_${studio.id}_w$week');
      if (paid) studio.totalCostM = SimMath.round2(studio.totalCostM + payroll);
    }

    for (final p in state.empire.gameProjects) {
      if (p.cancelled || !p.stage.isPreLaunch) continue;
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null) continue;
      // Planned development burn spread across the project's expected timeline.
      final rawTotalDays =
          310.0 * (scopeMult[p.scope] ?? 1.0) * GameGenre.fromId(p.genreId).costIntensity;
      final totalDays = rawTotalDays < 60.0 ? 60.0 : rawTotalDays;
      final weeklyBurn = SimMath.round2(
          SimMath.clamp(p.budgetM * 7.0 / totalDays, 0.03, p.budgetM * 0.2));
      final remaining = SimMath.round2(p.budgetM - p.spentM);
      if (remaining <= 0.01) continue;
      final rawCharge = weeklyBurn < remaining ? weeklyBurn : remaining;
      final charge = SimMath.round2(rawCharge);
      final ok = comp.ledger.spend(TxCategory.gameDevelopment, charge,
          idempotencyKey: 'gdev_${p.id}_w$week');
      if (ok) {
        p.spentM = SimMath.round2(p.spentM + charge);
        final owningStudio = studioOfProject(state, p);
        if (owningStudio != null) {
          owningStudio.totalCostM = SimMath.round2(owningStudio.totalCostM + charge);
        }
      } else {
        p.bugLevel = SimMath.clamp(p.bugLevel + 1.2, 0, 100);
      }
    }
  }

  static GameStudio? studioOfProject(WorldState state, GameProject p) =>
      state.empire.studioById(p.studioId);

  static void _launch(WorldState state, GameProject p) {
    final studio = state.empire.studioById(p.studioId);
    final comp = state.companyById(p.ownerCompanyId);
    if (studio == null || comp == null) return;
    _recomputeQuality(p);
    final rng = state.rng;
    // Unresolved bugs drag the shipped game down and drive refunds.
    final bugPenalty = p.bugLevel * 0.42;
    final finalQ = SimMath.clamp(p.qualityOverall - bugPenalty, 5.0, 99.0);

    // Budget alone never guarantees success — a quality roll + market fit.
    final noise = rng.rangeDouble(0.80, 1.22);
    final fit = _genreFit(state, p.genreId);
    final qScaled = SimMath.clamp(finalQ * fit * noise, 5.0, 99.0);
    p.qualityOverall = SimMath.round1(qScaled);
    p.criticScore = SimMath.round1(SimMath.clamp(qScaled * 0.92 + rng.rangeDouble(-6, 6), 5, 99));
    p.userScore = SimMath.round1(SimMath.clamp(qScaled * 0.96 + p.hype * 0.06 + rng.rangeDouble(-5, 5), 5, 99));
    p.refundRate = SimMath.round4(SimMath.clamp(0.015 + (72 - qScaled).clamp(0, 70) * 0.006, 0.01, 0.42));
    p.stage = GameProjectStage.launched;
    p.stageDaysLeft = 0;
    p.launchDay = state.calendar.dayIndex;
    p.lastSalesDay = p.launchDay;
    p.salesCurve = 1.0;
    p.salesWindowMonths = 0;
    p.hype = SimMath.round1(SimMath.clamp(p.hype + qScaled * 0.18, 0, 100));

    studio.gamesShipped++;
    studio.reputation = SimMath.round1(SimMath.clamp(studio.reputation + (qScaled - 55) * 0.16, 5, 100));
    comp.reputation = SimMath.round1(SimMath.clamp(comp.reputation + (qScaled - 55) * 0.05, 0, 100));
    state.emitNews(
      category: NewsCategory.upcomingRelease,
      headline: '${studio.name} launches "${p.title}"',
      detail: 'Critics ${p.criticScore.round()} · Users ${p.userScore.round()} · '
          '${p.platforms.map((e) => GamePlatform.fromId(e).label).join(', ')} · ${p.monetization.label}.',
      sourceEntityType: 'game_project',
      sourceEntityId: '${p.id}',
      priority: p.criticScore >= 80 ? 'important' : 'normal',
    );
  }

  static double _genreFit(WorldState state, String genreId) {
    // Map game genres onto the shared cultural trend engine where possible.
    final trend = state.economy.genreTrends[genreId];
    if (trend != null) return SimMath.clamp(trend, 0.85, 1.18);
    final aliases = {
      'open_world': 'action',
      'multiplayer': 'action',
      'casual': 'comedy',
      'sports': 'documentary',
      'racing': 'action',
      'simulation': 'scifi',
      'puzzle': 'family',
      'platformer': 'animation',
    };
    final mapped = state.economy.genreTrends[aliases[genreId] ?? 'drama'] ?? 1.0;
    return SimMath.clamp(mapped, 0.88, 1.15);
  }

  /// Monthly: sales curves, live-service monetization, platform fees, servers.
  static void tickMonthly(WorldState state) {
    final monthKey = state.calendar.year * 12 + state.calendar.current.month;
    for (final p in state.empire.gameProjects) {
      if (p.cancelled) continue;
      if (p.stage == GameProjectStage.endOfSupport) continue;
      if (!p.stage.isLive) continue;
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      if (p.lastSalesDay == 0) continue; // launched but not yet ticked

      final studio = state.empire.studioById(p.studioId);
      final genre = GameGenre.fromId(p.genreId);
      final reach = _platformReach(state, p.platforms);
      final qualityFactor = SimMath.clamp(SimMath.powSafe(p.qualityOverall / 62.0, 2.1), 0.1, 2.8);

      double grossRevenue = 0.0;
      double commission = 0.0;
      double serverCost = 0.0;

      if (p.monetization == GameMonetization.premium) {
        // Units curve decays fast after launch month.
        final launchUnits = SimMath.clamp(
          (0.55 + p.budgetM * 0.042) * genre.demandMult * reach * qualityFactor * (0.75 + p.hype / 220.0),
          0.02,
          180.0,
        );
        final monthUnits = launchUnits * p.salesCurve * 0.34;
        final price = p.scope == 'small' ? 12.0 : (p.scope == 'aaaa' ? 55.0 : 29.99);
        grossRevenue = monthUnits * price * (1.0 - p.refundRate);
        for (final pid in p.platforms) {
          commission += monthUnits * price * GamePlatform.fromId(pid).commissionRate /
              p.platforms.length * (1.0 - p.refundRate);
        }
        p.unitsSoldM = SimMath.round2(p.unitsSoldM + monthUnits);
        p.salesCurve *= 0.58;
        p.salesWindowMonths++;
      } else {
        // Live-service install base.
        final targetMau = SimMath.clamp(
          (2.2 + p.budgetM * 0.30) * reach * (0.55 + p.qualityOverall / 90.0) * (0.70 + p.hype / 160.0),
          0.05,
          420.0,
        );
        if (p.mauM <= 0.001) {
          p.mauM = SimMath.round2(targetMau * 0.22 * (0.55 + p.qualityOverall / 120.0));
        } else {
          final growth = 1.0 + SimMath.clamp((p.qualityOverall - 52.0) * 0.004, -0.035, 0.045) +
              SimMath.clamp((p.marketingSpendM > p.budgetM * 0.15 ? 0.012 : 0.0), 0, 0.012);
          p.mauM = SimMath.round2(SimMath.clamp(p.mauM * growth, 0.01, targetMau));
        }
        final mau = p.mauM;
        final arpu = switch (p.monetization) {
          GameMonetization.freeToPlay => 0.55 + p.qualityOverall * 0.011 + p.gameplayQuality * 0.004,
          GameMonetization.adSupported => 0.30 + p.qualityOverall * 0.006,
          GameMonetization.subscription => 0.42 + p.qualityOverall * 0.008,
          _ => 0.5,
        };
        grossRevenue = mau * arpu;
        for (final pid in p.platforms) {
          commission += grossRevenue * (GamePlatform.fromId(pid).commissionRate * 0.85);
        }
        serverCost = SimMath.round2(mau * 0.028 * (1.15 - p.techQuality * 0.004));
        p.unitsSoldM = SimMath.round2(p.unitsSoldM + mau * 0.015);
        p.salesWindowMonths++;
      }

      // DLC / expansion drop in months 4 and 10 for well-received premium games.
      if (p.monetization == GameMonetization.premium &&
          p.qualityOverall >= 60 &&
          (p.salesWindowMonths == 4 || p.salesWindowMonths == 10)) {
        final dlc = SimMath.round2((1.2 + p.budgetM * 0.05) * qualityFactor);
        comp.ledger.earn(TxCategory.gameDlc, dlc, idempotencyKey: 'gdlc_${p.id}_${p.salesWindowMonths}');
        grossRevenue += dlc;
      }

      serverCost = SimMath.round2(serverCost);
      commission = SimMath.round2(commission);
      grossRevenue = SimMath.round2(grossRevenue);

      final earnCat = switch (p.monetization) {
        GameMonetization.premium => TxCategory.gameSales,
        GameMonetization.freeToPlay => TxCategory.gameMicrotransactions,
        GameMonetization.adSupported => TxCategory.gameSales,
        GameMonetization.subscription => TxCategory.gameSubscriptions,
      };
      if (grossRevenue > 0) {
        comp.ledger.earn(earnCat, grossRevenue, idempotencyKey: 'grev_${p.id}_$monthKey');
      }
      if (commission > 0) {
        comp.ledger.spend(TxCategory.gamePlatformFees, commission,
            idempotencyKey: 'gfee_${p.id}_$monthKey');
      }
      if (serverCost > 0) {
        comp.ledger.spend(TxCategory.gameServerCosts, serverCost,
            idempotencyKey: 'gsrv_${p.id}_$monthKey');
      }

      p.revenueThisMonthM = SimMath.round2(grossRevenue - commission - serverCost);
      p.revenueM = SimMath.round2(p.revenueM + grossRevenue);
      p.lifetimeRevenueM = SimMath.round2(p.lifetimeRevenueM + grossRevenue - commission - serverCost);
      p.serverCostM = SimMath.round2(p.serverCostM + serverCost);
      if (studio != null) {
        studio.totalRevenueM = SimMath.round2(studio.totalRevenueM + grossRevenue - commission);
      }

      // Lifecycle: premium games leave support after their sales tail; live
      // services decline once the install base stalls.
      if (p.monetization == GameMonetization.premium && p.salesWindowMonths >= 9) {
        p.stage = GameProjectStage.endOfSupport;
      } else if (p.isLiveService) {
        p.liveServiceMonths++;
        if (p.mauM < 0.08 || p.liveServiceMonths > 72) {
          p.stage = GameProjectStage.endOfSupport;
        } else {
          p.stage = GameProjectStage.liveOps;
        }
      }
    }
  }

  /// Monthly studio-level marketing commitments.
  static void tickMonthlyMarketing(WorldState state) {
    final monthKey = state.calendar.year * 12 + state.calendar.current.month;
    for (final studio in state.empire.gameStudios) {
      if (studio.marketingBudgetMonthlyM <= 0.01) continue;
      final comp = state.companyById(studio.ownerCompanyId);
      if (comp == null) continue;
      final amt = SimMath.round2(studio.marketingBudgetMonthlyM);
      if (comp.ledger.spend(TxCategory.gameMarketing, amt,
          idempotencyKey: 'gstmkt_${studio.id}_$monthKey')) {
        studio.totalCostM = SimMath.round2(studio.totalCostM + amt);
      }
    }
  }
}
