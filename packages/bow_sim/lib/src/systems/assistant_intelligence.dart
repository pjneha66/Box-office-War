/// Box Office War v62.0.0 — Shared Assistant Governance, Coordination,
/// Quick Setup Presets & Researched Proposal Engine.
///
/// Centralizes:
///  * Per-business 4-mode control (OFF / Manual / Advisory / Autonomous) so a
///    global role ON switch NEVER overrides an individual business OFF switch.
///  * Granular permission enforcement (`AssistantPermission.*`).
///  * Player protection sets (`protectedMovieIds`, `protectedFranchiseIds`,
///    `protectedScriptIds`, `protectedTalentIds`, `protectedReleaseDays`,
///    `movieStudioPriority`).
///  * Cross-assistant marketing coordination (no duplicated campaigns).
///  * Quick Setup Wizard presets including **Movie Studio Priority**.
///  * Researched `ContentProposal` creation & validation (using real scripts,
///    directors, cast, crew, and `ResearchLabSystem` — zero empty-cast random
///    movie greenlighting!).
library;

import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../data/name_pools.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/v62_models.dart';
import '../models/world_state.dart';
import 'movie_system.dart';
import 'research_lab_system.dart';

class AssistantGovernance {
  AssistantGovernance._();

  /// Effective 4-mode string for a specific business (`off`, `manual`, `advisory`, `autonomous`).
  /// Individual business OFF ALWAYS overrides the role-level switch!
  static String effectiveEntityMode(WorldState state, String entityKey) {
    if (entityKey.isEmpty) return 'autonomous';
    final explicit = state.v62.entityModes[entityKey];
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final ep = state.v61.entityProfiles[entityKey];
    if (ep != null) {
      if (!ep.enabled) return 'off';
      return ep.mode;
    }
    return 'inherit';
  }

  static void setEntityMode(
    WorldState state, {
    required String entityKey,
    required String label,
    required String mode, // off | manual | advisory | autonomous
  }) {
    final norm = const {'off', 'manual', 'advisory', 'autonomous'}.contains(mode) ? mode : 'manual';
    state.v62.entityModes[entityKey] = norm;
    final ep = state.v61.entityProfiles[entityKey];
    if (ep != null) {
      ep.label = label;
      ep.enabled = norm == 'advisory' || norm == 'autonomous';
      ep.mode = norm == 'off' ? 'manual' : norm;
    }
  }

  static void setPermission(
    WorldState state, {
    required String entityKey,
    required String permissionKey,
    required bool allowed,
  }) {
    final denied = state.v62.entityDeniedPermissions.putIfAbsent(entityKey, () => <String>{});
    final allowList = state.v62.entityAllowedPermissions[entityKey];
    if (allowed) {
      denied.remove(permissionKey);
      if (allowList != null && allowList.isNotEmpty) allowList.add(permissionKey);
    } else {
      denied.add(permissionKey);
      allowList?.remove(permissionKey);
    }
  }

  static bool isPermissionAllowed(WorldState state, String entityKey, String permissionKey) {
    if (permissionKey.isEmpty) return true;
    if (entityKey.isNotEmpty) {
      final denied = state.v62.entityDeniedPermissions[entityKey];
      if (denied != null && denied.contains(permissionKey)) return false;
      final allowList = state.v62.entityAllowedPermissions[entityKey];
      if (allowList != null && allowList.isNotEmpty && !allowList.contains(permissionKey)) {
        return false;
      }
    }
    // Check global scope denials on the player root too (e.g. from presets).
    final globalDenied = state.v62.entityDeniedPermissions['global'];
    if (globalDenied != null && globalDenied.contains(permissionKey)) return false;
    return true;
  }

  /// Centralized gate checked by BOTH `_authorize()` AND `approve()`!
  static ({bool allowed, String reason}) checkEntityAndPermission(
    WorldState state, {
    required String entityKey,
    required String permissionKey,
    bool requireAutonomous = true,
  }) {
    if (state.empire.emergencyStop) {
      return (allowed: false, reason: 'global Emergency Stop is engaged');
    }
    if (entityKey.isNotEmpty) {
      final m = effectiveEntityMode(state, entityKey);
      if (m == 'off' || m == 'manual') {
        return (allowed: false, reason: 'automation is turned $m for $entityKey');
      }
      if (requireAutonomous && m == 'advisory') {
        return (allowed: false, reason: '$entityKey is in Advisory mode');
      }
    }
    if (!isPermissionAllowed(state, entityKey, permissionKey)) {
      return (allowed: false, reason: 'permission "$permissionKey" is disabled for ${entityKey.isEmpty ? 'this business' : entityKey}');
    }
    return (allowed: true, reason: 'authorized');
  }

  // ── Player asset protections ───────────────────────────────────────────────

  static void protectMovie(WorldState state, int movieId, bool protect) {
    if (protect) {
      state.v62.protections.protectedMovieIds.add(movieId);
    } else {
      state.v62.protections.protectedMovieIds.remove(movieId);
    }
  }

  static void protectFranchise(WorldState state, int franchiseId, bool protect) {
    if (protect) {
      state.v62.protections.protectedFranchiseIds.add(franchiseId);
    } else {
      state.v62.protections.protectedFranchiseIds.remove(franchiseId);
    }
  }

  static void protectTalent(WorldState state, int talentId, bool protect) {
    if (protect) {
      state.v62.protections.protectedTalentIds.add(talentId);
    } else {
      state.v62.protections.protectedTalentIds.remove(talentId);
    }
  }

  static void protectScript(WorldState state, int scriptId, bool protect) {
    if (protect) {
      state.v62.protections.protectedScriptIds.add(scriptId);
    } else {
      state.v62.protections.protectedScriptIds.remove(scriptId);
    }
  }

  static void protectReleaseDay(WorldState state, int dayIndex, bool protect) {
    if (protect) {
      state.v62.protections.protectedReleaseDays.add(dayIndex);
    } else {
      state.v62.protections.protectedReleaseDays.remove(dayIndex);
    }
  }

  static bool isMovieProtected(WorldState state, MovieEntity m) {
    final p = state.v62.protections;
    if (p.protectedMovieIds.contains(m.id)) return true;
    if (m.franchiseId > 0 && p.protectedFranchiseIds.contains(m.franchiseId)) return true;
    if (p.movieStudioPriority &&
        m.ownerCompanyId == state.playerCompanyId &&
        m.releaseStrategy != ReleaseStrategy.directToOtt) {
      return true;
    }
    return false;
  }

  static bool isTalentProtected(WorldState state, int talentId) =>
      state.v62.protections.protectedTalentIds.contains(talentId);

  // ── Shared marketing coordination ──────────────────────────────────────────

  static bool canRunMarketing(
    WorldState state, {
    required String targetKey,
    required String roleId,
    int cooldownDays = 28,
  }) {
    final existing = state.v62.marketingCoord[targetKey];
    if (existing == null) return true;
    if (state.calendar.dayIndex < existing.cooldownUntilDay) {
      return false;
    }
    return true;
  }

  static void recordMarketingRun(
    WorldState state, {
    required String targetKey,
    required String roleId,
    required double spendM,
    int cooldownDays = 30,
  }) {
    state.v62.marketingCoord[targetKey] = SharedMarketingEntry(
      targetKey: targetKey,
      ownerRoleId: roleId,
      lastDay: state.calendar.dayIndex,
      spendM: SimMath.round2(spendM),
      cooldownUntilDay: state.calendar.dayIndex + cooldownDays,
    );
  }

  // ── Quick Setup Wizard & Strategy Presets ──────────────────────────────────

  static SimResult<String> applyPreset(
    WorldState state, {
    required AssistantRole role,
    required AssistantStrategyPreset preset,
    String entityKey = '',
    String entityLabel = '',
    AssistantMode? mode,
    double? monthlyBudgetM,
    double? annualBudgetM,
    double? reserveCashM,
  }) {
    final prof = state.empire.assistant(role);
    final chosenMode = mode ?? prof.mode;
    prof.mode = chosenMode;
    prof.enabled = chosenMode == AssistantMode.advisory || chosenMode == AssistantMode.autonomous;
    prof.strategy = preset.id;

    switch (preset) {
      case AssistantStrategyPreset.movieStudioPriority:
        state.v62.protections.movieStudioPriority = true;
        state.v62.movieStudioPresetApplied = true;
        // Protect all current theatrical player films & keep cash reserve strong!
        for (final m in state.movies) {
          if (m.ownerCompanyId == state.playerCompanyId &&
              m.releaseStrategy != ReleaseStrategy.directToOtt &&
              m.phase != ProductionPhase.released &&
              m.phase != ProductionPhase.cancelled) {
            state.v62.protections.protectedMovieIds.add(m.id);
          }
        }
        prof.primaryObjective = AssistantObjective.stableCash;
        prof.secondaryObjective = AssistantObjective.maximizeProfit;
        prof.limits.minCashReserveM = SimMath.round2(reserveCashM ?? 85.0);
        prof.limits.riskTolerance = 0.35;
        prof.restrictions.addAll(const ['no_new_debt', 'no_equity', 'protect_franchises']);
      case AssistantStrategyPreset.conservative:
        prof.primaryObjective = AssistantObjective.stableCash;
        prof.secondaryObjective = AssistantObjective.cutCosts;
        prof.limits.riskTolerance = 0.25;
        prof.restrictions.addAll(const ['no_new_debt', 'no_equity', 'no_gambles']);
      case AssistantStrategyPreset.balanced:
        prof.primaryObjective = AssistantObjective.maximizeProfit;
        prof.secondaryObjective = AssistantObjective.stableCash;
        prof.limits.riskTolerance = 0.48;
      case AssistantStrategyPreset.aggressiveGrowth:
        prof.primaryObjective = role == AssistantRole.social
            ? AssistantObjective.growUsers
            : AssistantObjective.maximizeSubscribers;
        prof.secondaryObjective = AssistantObjective.marketShare;
        prof.limits.riskTolerance = 0.68;
      case AssistantStrategyPreset.maxProfit:
        prof.primaryObjective = AssistantObjective.maximizeProfit;
        prof.secondaryObjective = AssistantObjective.cutCosts;
        prof.limits.riskTolerance = 0.42;
      case AssistantStrategyPreset.premiumContent:
        prof.primaryObjective = AssistantObjective.premiumContent;
        prof.secondaryObjective = AssistantObjective.brandReputation;
        prof.limits.riskTolerance = 0.50;
      case AssistantStrategyPreset.regionalExpansion:
        prof.primaryObjective = AssistantObjective.expandInternational;
        prof.secondaryObjective = AssistantObjective.marketShare;
        prof.limits.riskTolerance = 0.55;
      case AssistantStrategyPreset.debtRecovery:
        prof.primaryObjective = AssistantObjective.reduceDebt;
        prof.secondaryObjective = AssistantObjective.distressRecovery;
        prof.limits.riskTolerance = 0.20;
        prof.restrictions.addAll(const ['no_new_debt', 'no_acquisitions', 'no_gambles']);
    }

    if (monthlyBudgetM != null) {
      prof.limits.monthlyLimitM = SimMath.round2(SimMath.clamp(monthlyBudgetM, 0, 100000));
    }
    if (annualBudgetM != null) {
      prof.limits.annualLimitM = SimMath.round2(SimMath.clamp(annualBudgetM, 0, 1000000));
    }
    if (reserveCashM != null) {
      prof.limits.minCashReserveM = SimMath.round2(SimMath.clamp(reserveCashM, 0, 100000));
    }
    if (entityKey.isNotEmpty) {
      setEntityMode(
        state,
        entityKey: entityKey,
        label: entityLabel.isEmpty ? entityKey : entityLabel,
        mode: chosenMode.id,
      );
      if (annualBudgetM != null) {
        final ep = state.v61.entityProfiles[entityKey];
        if (ep != null) ep.annualBudgetM = SimMath.round2(SimMath.clamp(annualBudgetM, 0, 50000));
      }
      if (preset == AssistantStrategyPreset.movieStudioPriority) {
        setPermission(state, entityKey: entityKey, permissionKey: AssistantPermission.changeReleaseDates, allowed: false);
        state.v61.entityProfiles[entityKey]?.policies.add('protect_theatrical');
      }
    }
    return SimResult.success(preset.id, 'Applied "${preset.label}" to ${entityLabel.isEmpty ? role.label : entityLabel}.');
  }

  // ── Researched Production Proposal Builder (zero empty-cast random films!) ─

  static ContentProposal? buildResearchedMovieProposal(
    WorldState state, {
    required String companyId,
    required AssistantRole role,
    required String entityKey,
    required String kind, // movie | ott_movie
    required String genreId,
    required String marketId,
    required MovieScale scale,
    required double budgetM,
    int platformId = 0,
    int releaseOffsetDays = 160,
    String targetAudience = 'four_quadrant',
    String language = 'English',
  }) {
    final today = state.calendar.dayIndex;
    // Pick an available real director (not protected, not retired, not injured).
    final director = state.talent.where((t) =>
        !t.retired &&
        t.injuryDaysLeft <= 0 &&
        t.role == TalentRole.director &&
        t.isAvailableOn(today) &&
        !isTalentProtected(state, t.id) &&
        (t.contractedCompanyId.isEmpty || t.contractedCompanyId == companyId || t.contractProjectsLeft <= 0)).toList()
      ..sort((a, b) => (b.skill / (b.salaryM + 1)).compareTo(a.skill / (a.salaryM + 1)));
    final actors = state.talent.where((t) =>
        !t.retired &&
        t.injuryDaysLeft <= 0 &&
        t.role == TalentRole.leadActor &&
        t.isAvailableOn(today) &&
        !isTalentProtected(state, t.id) &&
        (t.contractedCompanyId.isEmpty || t.contractedCompanyId == companyId || t.contractProjectsLeft <= 0)).toList()
      ..sort((a, b) => (b.starPower / (b.salaryM + 1)).compareTo(a.starPower / (a.salaryM + 1)));
    if (director.isEmpty || actors.isEmpty) return null;

    final chosenDir = director.first;
    final chosenCast = actors.take(scale == MovieScale.indie ? 1 : 2).map((a) => a.id).toList();
    final castCost = actors.take(scale == MovieScale.indie ? 1 : 2).fold(0.0, (s, a) => s + a.salaryM);

    // v62.1: Attach essential unprotected crew beyond director (writer, DP, editor, composer).
    final crewMap = <String, int>{'director': chosenDir.id};
    var crewCost = chosenDir.salaryM;
    for (final roleSpec in const [
      (TalentRole.writer, 'writer'),
      (TalentRole.cinematographer, 'cinematographer'),
      (TalentRole.editor, 'editor'),
      (TalentRole.composer, 'composer'),
    ]) {
      final pick = state.talent
          .where((t) =>
              !t.retired &&
              t.injuryDaysLeft <= 0 &&
              t.role == roleSpec.$1 &&
              t.isAvailableOn(today) &&
              !isTalentProtected(state, t.id) &&
              (t.contractedCompanyId.isEmpty || t.contractedCompanyId == companyId || t.contractProjectsLeft <= 0))
          .toList()
        ..sort((a, b) => (b.skill / (b.salaryM + 1)).compareTo(a.skill / (a.salaryM + 1)));
      if (pick.isNotEmpty) {
        crewMap[roleSpec.$2] = pick.first.id;
        crewCost += pick.first.salaryM;
      }
    }

    // Prefer a real owned/developed screenplay project if ready, otherwise market option.
    final devScript = state.v61.scriptProjects.where((sp) =>
        sp.ownerCompanyId == companyId &&
        sp.status != 'greenlit' &&
        sp.status != 'abandoned' &&
        sp.revisionDaysLeft == 0 &&
        !state.v62.protections.protectedScriptIds.contains(sp.id)).firstOrNull;
    final marketScript = state.scriptMarket.where((s) =>
        !s.ownedByPlayer && s.genreId == genreId && s.scriptQuality >= 58).firstOrNull;

    final title = devScript?.title ??
        marketScript?.title ??
        '${NamePools.rivalMoviePrefixes[(state.ids.nextValue + today) % NamePools.rivalMoviePrefixes.length]} '
            '${NamePools.rivalMovieNouns[(state.ids.nextValue * 3 + genreId.hashCode.abs()) % NamePools.rivalMovieNouns.length]}';
    final synopsis = devScript?.logline.isNotEmpty == true
        ? devScript!.logline
        : (marketScript?.logline.isNotEmpty == true
            ? marketScript!.logline
            : 'A $language $genreId feature targeted at ${MarketsData.byId(marketId).shortName} $targetAudience audiences.');
    final scriptQ = devScript?.overallQuality ?? marketScript?.scriptQuality ?? 64.0;
    final scriptSrc = devScript != null
        ? 'studio_screenplay'
        : (marketScript != null ? 'script_market' : 'original_brief');

    final report = ResearchLabSystem.analyzeMovieConcept(
      state,
      title: title,
      genreId: genreId,
      marketId: marketId,
      scale: scale,
      budgetM: budgetM,
      castIds: chosenCast,
      plannedReleaseDay: today + releaseOffsetDays,
    );
    final sDef = ContentData.scaleDef(scale);
    final durDays = (sDef.preWeeks + sDef.shootWeeks + sDef.postWeeks) * 7;
    final mktEst = SimMath.round2(budgetM * (kind == 'ott_movie' ? 0.14 : 0.28));
    final risk = report.downsideRevenueM >= report.breakEvenGrossM
        ? 0.24
        : (report.baseRevenueM >= report.breakEvenGrossM ? 0.42 : 0.68);
    final prop = ContentProposal(
      id: state.ids.next(),
      roleId: role.id,
      entityKey: entityKey,
      kind: kind,
      payerCompanyId: companyId,
      title: title,
      synopsis: synopsis,
      genreId: genreId,
      language: language,
      targetRegion: marketId,
      targetAudience: targetAudience,
      scriptSource: scriptSrc,
      scriptProjectId: devScript?.id ?? 0,
      scriptQuality: scriptQ,
      directorTalentId: chosenDir.id,
      crewIds: crewMap,
      castTalentIds: chosenCast,
      scaleId: scale.id,
      budgetM: SimMath.round2(budgetM),
      talentCostM: SimMath.round2(crewCost + castCost),
      marketingBudgetM: mktEst,
      durationDays: durDays,
      releaseStrategy: kind == 'ott_movie' ? ReleaseStrategy.directToOtt.id : ReleaseStrategy.theatricalExclusive.id,
      premiereTargetDay: today + releaseOffsetDays,
      platformId: platformId,
      expectedDownsideM: report.downsideRevenueM,
      expectedBaseM: report.baseRevenueM,
      expectedUpsideM: report.upsideRevenueM,
      expectedSubsImpactM: kind == 'ott_movie' ? SimMath.round2((scriptQ / 100.0) * 0.42 + (chosenCast.length * 0.08)) : 0.0,
      riskScore: risk,
      rationale: 'Research: ${report.verdict} (Base ${SimMath.formatMoney(report.baseRevenueM)}, Downside ${SimMath.formatMoney(report.downsideRevenueM)}, BE ${SimMath.formatMoney(report.breakEvenGrossM)}). Director ${chosenDir.name}, Crew ${crewMap.length}, Cast ${chosenCast.length}, Script Q${scriptQ.round()}.',
      status: 'proposed',
      createdDay: today,
      expiresDay: today + 21,
    );
    state.v62.proposals.insert(0, prop);
    if (state.v62.proposals.length > 48) {
      state.v62.proposals.removeRange(48, state.v62.proposals.length);
    }
    return prop;
  }

  /// v62.1: Lets the player edit a pending `ContentProposal` and re-runs
  /// `ResearchLabSystem.analyzeMovieConcept` to refresh forecasts honestly.
  static SimResult<ContentProposal> updateProposal(
    WorldState state,
    int proposalId, {
    String? title,
    String? synopsis,
    String? genreId,
    String? language,
    double? budgetM,
    String? releaseStrategy,
  }) {
    final prop = state.v62.proposals.where((p) => p.id == proposalId).firstOrNull;
    if (prop == null) return const SimResult.failure('Proposal not found.');
    if (prop.status != 'proposed') return const SimResult.failure('Only pending proposals can be edited.');
    if (title != null) {
      final clean = title.trim();
      if (clean.length < 2) return const SimResult.failure('Title must be at least 2 characters.');
      prop.title = clean;
    }
    if (synopsis != null) {
      final clean = synopsis.trim();
      if (clean.length < 8) return const SimResult.failure('Synopsis must be at least 8 characters.');
      prop.synopsis = clean;
    }
    if (genreId != null && genreId.trim().isNotEmpty) prop.genreId = genreId.trim();
    if (language != null && language.trim().isNotEmpty) prop.language = language.trim();
    if (budgetM != null) {
      if (!budgetM.isFinite || budgetM < 0.5 || budgetM > 600.0) {
        return const SimResult.failure('Budget must be between \$0.5M and \$600M.');
      }
      prop.budgetM = SimMath.round2(budgetM);
    }
    if (releaseStrategy != null && releaseStrategy.trim().isNotEmpty) {
      prop.releaseStrategy = releaseStrategy.trim();
    }
    if (!prop.isCompleteForMovie) {
      return const SimResult.failure('Edited proposal is incomplete (requires title, synopsis, script, director & cast).');
    }
    final report = ResearchLabSystem.analyzeMovieConcept(
      state,
      title: prop.title,
      genreId: prop.genreId,
      marketId: prop.targetRegion,
      scale: MovieScale.fromId(prop.scaleId),
      budgetM: prop.budgetM,
      castIds: prop.castTalentIds,
      plannedReleaseDay: prop.premiereTargetDay > state.calendar.dayIndex
          ? prop.premiereTargetDay
          : state.calendar.dayIndex + 150,
    );
    prop.expectedDownsideM = report.downsideRevenueM;
    prop.expectedBaseM = report.baseRevenueM;
    prop.expectedUpsideM = report.upsideRevenueM;
    prop.riskScore = report.downsideRevenueM >= report.breakEvenGrossM
        ? 0.24
        : (report.baseRevenueM >= report.breakEvenGrossM ? 0.42 : 0.68);
    prop.marketingBudgetM = SimMath.round2(prop.budgetM * (prop.kind == 'ott_movie' ? 0.14 : 0.28));
    prop.rationale =
        'Updated Research: ${report.verdict} (Base ${SimMath.formatMoney(report.baseRevenueM)}, Downside ${SimMath.formatMoney(report.downsideRevenueM)}, BE ${SimMath.formatMoney(report.breakEvenGrossM)}). Crew ${prop.crewIds.length}, Cast ${prop.castTalentIds.length}, Script Q${prop.scriptQuality.round()}.';
    return SimResult.success(prop, 'Updated proposal "${prop.title}" & refreshed forecast.');
  }

  /// Executes a validated `ContentProposal` (rejects incomplete proposals!).
  static SimResult<MovieEntity> executeProposal(WorldState state, int proposalId) {
    final prop = state.v62.proposals.where((p) => p.id == proposalId).firstOrNull;
    if (prop == null) return const SimResult.failure('Proposal not found.');
    if (prop.status == 'executed') return const SimResult.failure('Proposal already executed.');
    if (!prop.isCompleteForMovie) {
      return const SimResult.failure('Incomplete proposal rejected (requires title, synopsis, script, director & cast).');
    }
    final execCrew = Map<String, int>.of(prop.crewIds)..putIfAbsent('director', () => prop.directorTalentId);
    final res = MovieSystem.greenlightMovie(
      state,
      companyId: prop.payerCompanyId,
      spec: MovieCreationSpec(
        title: prop.title,
        genreId: prop.genreId,
        logline: prop.synopsis,
        language: prop.language,
        homeMarketId: prop.targetRegion,
        targetAudience: prop.targetAudience,
        scale: MovieScale.fromId(prop.scaleId),
        budgetM: prop.budgetM,
        scriptQuality: prop.scriptQuality,
        crewIds: execCrew,
        leadCastIds: prop.castTalentIds,
        releaseStrategy: ReleaseStrategy.fromId(prop.releaseStrategy),
        theatricalWindowDays: prop.kind == 'ott_movie' ? 0 : 45,
        targetMarkets: prop.kind == 'ott_movie' ? [prop.targetRegion] : [prop.targetRegion, 'us_ca', 'uk'],
      ),
    );
    if (res.ok && res.value != null) {
      if (prop.platformId > 0) res.value!.directOttPlatformId = prop.platformId;
      if (prop.scriptProjectId > 0) {
        final sp = state.v61.scriptProjects.where((s) => s.id == prop.scriptProjectId).firstOrNull;
        if (sp != null) {
          sp.status = 'greenlit';
          sp.linkedMovieId = res.value!.id;
        }
      }
      prop.status = 'executed';
      prop.createdEntityId = res.value!.id;
    }
    return res;
  }
}
