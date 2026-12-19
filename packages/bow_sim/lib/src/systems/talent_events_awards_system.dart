/// Talent aging & careers, festivals & awards seasons, macro economy/events,
/// actionable decision resolution, and progressively unlocked optional expansions.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/world_seed.dart';
import '../models/enums.dart';
import '../models/events_awards.dart';
import '../models/world_state.dart';
import 'world_factory.dart';

class TalentAwardsEventsSystem {
  TalentAwardsEventsSystem._();

  // ── Talent Contracts & Careers ───────────────────────────────────────────
  static SimResult<String> signMultiProjectContract(
    WorldState state, {
    required String companyId,
    required int talentId,
    required int projectsCount,
  }) {
    final comp = state.companyById(companyId);
    final t = state.talentById(talentId);
    if (comp == null || t == null || t.retired) {
      return const SimResult.failure('Talent unavailable.');
    }
    if (t.contractedCompanyId.isNotEmpty && t.contractedCompanyId != comp.id && t.contractProjectsLeft > 0) {
      return SimResult.failure('${t.name} is under exclusive contract elsewhere (${t.contractProjectsLeft} projects left).');
    }
    final retainer = SimMath.round2(t.salaryM * projectsCount * 0.45);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < retainer) {
      return SimResult.failure('Retainer requires ${SimMath.formatMoney(retainer)}.');
    }
    comp.ledger.spend(TxCategory.talentFee, retainer);
    if (t.contractedCompanyId != comp.id) t.contractProjectsLeft = 0;
    t.contractedCompanyId = comp.id;
    t.contractProjectsLeft += projectsCount.clamp(1, 5);
    return SimResult.success(t.name, 'Signed ${t.name} to a $projectsCount-project contract.');
  }

  /// Partners with a talent agency for packaging & fee discounts (once/year, non-compounding).
  static SimResult<String> signAgencyPartnership(WorldState state, String agencyCompanyId) {
    final agency = state.companyById(agencyCompanyId);
    final player = state.playerCompany;
    if (agency == null || agency.kind != CompanyKind.agency) {
      return const SimResult.failure('Select a valid talent agency.');
    }
    const fee = 6.0;
    if (!state.sandboxMode && player.cashM < fee) {
      return const SimResult.failure('Agency packaging retainer requires \$6.0M.');
    }
    if (!player.ledger.spend(TxCategory.talentFee, fee, idempotencyKey: 'ag_deal_${agency.id}_y${state.calendar.year}')) {
      return SimResult.failure('Already partnered with ${agency.name} for ${state.calendar.year}.');
    }
    agency.ledger.earn(TxCategory.otherOperating, fee, idempotencyKey: 'ag_rev_${agency.id}_y${state.calendar.year}');
    var discounted = 0;
    for (final t in state.talent.where((x) => !x.retired && x.agencyId == agency.id)) {
      t.salaryM = SimMath.round2((t.salaryM * 0.94).clamp(0.2, 60.0));
      discounted++;
    }
    return SimResult.success(agency.name, 'Partnered with ${agency.name}: $discounted roster quote(s) reduced 6%.');
  }

  /// Hires an advertising agency to boost active movie awareness (30-day cooldown + diminishing returns).
  static SimResult<String> hireAdAgencyCampaign(WorldState state, String adAgencyId) {
    final adCo = state.companyById(adAgencyId);
    final player = state.playerCompany;
    if (adCo == null || adCo.kind != CompanyKind.adAgency) {
      return const SimResult.failure('Select a valid advertising agency.');
    }
    if (!state.sandboxMode && state.calendar.dayIndex - state.lastAdCampaignDay < 30) {
      final wait = 30 - (state.calendar.dayIndex - state.lastAdCampaignDay);
      return SimResult.failure('Ad agency campaign cooling down ($wait days left).');
    }
    const fee = 8.0;
    if (!state.sandboxMode && player.cashM < fee) {
      return const SimResult.failure('Global ad retainer requires \$8.0M.');
    }
    final active = state.movies
        .where((m) =>
            m.ownerCompanyId == player.id &&
            m.phase != ProductionPhase.released &&
            m.phase != ProductionPhase.cancelled)
        .toList();
    if (active.isEmpty) {
      return const SimResult.failure('Greenlight a movie first so the agency has titles to promote.');
    }
    state.lastAdCampaignDay = state.calendar.dayIndex;
    player.ledger.spend(TxCategory.marketing, fee, idempotencyKey: 'ad_${adCo.id}_d${state.calendar.dayIndex}');
    adCo.ledger.earn(TxCategory.otherOperating, fee, idempotencyKey: 'ad_r_${adCo.id}_d${state.calendar.dayIndex}');
    for (final m in active) {
      final awRoom = (1.0 - m.marketing.awareness).clamp(0.1, 1.0);
      m.marketing.awareness = SimMath.clamp(m.marketing.awareness + 0.14 * awRoom, 0, 0.98);
      m.marketing.reach = SimMath.clamp(m.marketing.reach + 0.16 * (1.0 - m.marketing.reach), 0, 0.98);
      m.marketing.interest = SimMath.clamp(m.marketing.interest + 0.08 * (1.0 - m.marketing.interest), 0, 0.98);
    }
    return SimResult.success(adCo.name, '${adCo.name} boosted awareness across ${active.length} active movie(s).');
  }

  static void tickWeeklyTalentRecovery(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final t in state.talent) {
      if (t.retired) continue;
      if (t.bookedUntilDay < today) {
        t.fatigue = SimMath.clamp(t.fatigue - 2.2, 0, 100);
      }
    }
  }

  /// Called EXACTLY ONCE per year on Jan 1 (fixes v48.4's double aging bug!).
  static void tickYearlyTalentAging(WorldState state) {
    final year = state.calendar.year;
    for (final t in state.talent) {
      if (t.retired) {
        // Occasional veteran comeback!
        if (year - t.retiredYear >= 2 && t.age < 74 && state.rng.chance(0.06)) {
          t.retired = false;
          t.fatigue = 10;
        }
        continue;
      }
      t.age++;
      // Growth while young, peak mid-career, gentle decline late career
      if (t.age < 32) {
        t.skill = SimMath.clamp(t.skill + state.rng.rangeDouble(0.2, 1.4), 20, 99);
      } else if (t.age > 58 && t.role.isActor) {
        t.skill = SimMath.clamp(t.skill - state.rng.rangeDouble(0.1, 0.8), 25, 99);
      }
      // Retirement odds climb cleanly after 66 (actors) / 72 (crew)
      final retireAge = t.role.isActor ? 64 : 72;
      if (t.age >= retireAge && state.rng.chance(0.14 + (t.age - retireAge) * 0.04)) {
        t.retired = true;
        t.retiredYear = year;
      }
    }
    // Keep talent pool fresh for 25–50+ year campaigns!
    final activeCount = state.talent.where((t) => !t.retired).length;
    if (activeCount < 85) {
      for (var i = 0; i < 6; i++) {
        final role = state.rng.pick(TalentRole.values);
        state.registerTalent(WorldFactory.generateTalent(state, role, isStar: state.rng.chance(0.18)));
      }
    }
  }

  // ── Festivals & Awards ───────────────────────────────────────────────────
  static SimResult<FestivalSubmission> submitToFestival(
    WorldState state, {
    required int movieId,
    required String festivalId,
  }) {
    final m = state.movieById(movieId);
    if (m == null) return const SimResult.failure('Movie not found.');
    final fest = WorldSeedData.festivals.firstWhere(
      (f) => f.id == festivalId,
      orElse: () => WorldSeedData.festivals.first,
    );
    if (state.festivalSubmissions.any((s) => s.movieId == movieId && s.festivalId == fest.id)) {
      return SimResult.failure('"${m.title}" was already submitted to ${fest.name}.');
    }
    final comp = state.companyById(m.ownerCompanyId)!;
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < fest.entryFeeM) {
      return SimResult.failure('Entry fee is ${SimMath.formatMoney(fest.entryFeeM)}.');
    }
    comp.ledger.spend(TxCategory.awardsCampaign, fest.entryFeeM);
    var resDay = state.calendar.dayIndexFor(state.calendar.year, fest.month, fest.dayOfMonth);
    if (resDay <= state.calendar.dayIndex) {
      resDay = state.calendar.dayIndexFor(state.calendar.year + 1, fest.month, fest.dayOfMonth);
    }
    final sub = FestivalSubmission(
      id: state.ids.next(),
      festivalId: fest.id,
      movieId: m.id,
      companyId: comp.id,
      resolutionDay: resDay,
    );
    state.festivalSubmissions.add(sub);
    return SimResult.success(sub, 'Submitted "${m.title}" to ${fest.name}.');
  }

  static SimResult<String> launchAwardsCampaign(WorldState state, int movieId, double budgetM) {
    final m = state.movieById(movieId);
    if (m == null) return const SimResult.failure('Movie not found.');
    if (m.awardsCampaignActive) return const SimResult.failure('Campaign already active.');
    final comp = state.companyById(m.ownerCompanyId)!;
    final cost = SimMath.round2(budgetM.clamp(1.5, 25.0));
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Awards campaign requires ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.awardsCampaign, cost, idempotencyKey: 'awc_${m.id}');
    m.awardsCampaignActive = true;
    return SimResult.success(m.title, 'Launched FYC awards campaign (${SimMath.formatMoney(cost)}).');
  }

  static void tickFestivalsDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final sub in state.festivalSubmissions) {
      if (sub.resolved || sub.resolutionDay > today) continue;
      sub.resolved = true;
      final fest = WorldSeedData.festivals.firstWhere(
        (f) => f.id == sub.festivalId,
        orElse: () => WorldSeedData.festivals.first,
      );
      final m = state.movieById(sub.movieId);
      final comp = state.companyById(sub.companyId);
      if (m == null || comp == null) continue;
      final loved = fest.preferredGenres.contains(m.genreId);
      final odds = SimMath.clamp(0.14 + (m.criticScore - 55) / 85.0 + (loved ? 0.16 : 0), 0.05, 0.85);
      if (state.rng.chance(odds)) {
        sub.won = true;
        sub.prizeM = fest.prizeM;
        comp.ledger.earn(TxCategory.festivalPrize, fest.prizeM, idempotencyKey: 'fest_${sub.id}');
        comp.reputation = SimMath.clamp(comp.reputation + 2.5 * fest.prestige, 5, 100);
        m.awardsWinsCount++;
        m.festivalPremieredId = fest.id;
        m.marketing.interest = SimMath.clamp(m.marketing.interest + 0.12, 0, 1);
        state.emitNews(
          category: NewsCategory.awards,
          headline: '"${m.title}" wins top prize at ${fest.name}',
          detail: 'Awarded ${SimMath.formatMoney(fest.prizeM)} and boosted awards prestige.',
          sourceEntityType: 'movie',
          sourceEntityId: '${m.id}',
          priority: 'important',
        );
      }
    }
  }

  static void tickAwardsYearly(WorldState state) {
    for (final show in WorldSeedData.awardShows) {
      tickAwardsForMonth(state, show.month);
    }
  }

  /// Executes every award show scheduled for [month] with multi-category winners,
  /// strict eligibility year filtering, and regional affinity.
  static void tickAwardsForMonth(WorldState state, int month) {
    final year = state.calendar.year;
    final showsThisMonth = WorldSeedData.awardShows.where((s) => s.month == month).toList();
    if (showsThisMonth.isEmpty) return;

    final eligibleYear = month <= 5 ? year - 1 : year;
    final recentMovies = state.movies
        .where((m) => m.phase == ProductionPhase.released && m.releaseYear == eligibleYear)
        .toList();
    final recentSeries = state.series
        .where((s) => s.seasons.any((sn) =>
            sn.phase == ProductionPhase.released &&
            state.calendar.resolve(sn.premiereDay).year == eligibleYear))
        .toList();

    for (final show in showsThisMonth) {
      if (state.awardsHistory.any((a) => a.showId == show.id && a.year == year)) continue;

      if (show.medium == 'tv' && recentSeries.isNotEmpty) {
        final ranked = [...recentSeries]..sort((a, b) => b.avgQuality.compareTo(a.avgQuality));
        for (var ci = 0; ci < show.categories.length; ci++) {
          final win = ranked[ci % ranked.length];
          final comp = state.companyById(win.ownerCompanyId);
          if (comp == null) continue;
          if (ci == 0) {
            comp.awardsCount++;
            comp.reputation = SimMath.clamp(comp.reputation + 2.5 * show.prestige, 5, 100);
            comp.ledger.earn(TxCategory.awardsBonus, show.bonusPrizeM, idempotencyKey: 'aw_${show.id}_$year');
          }
          win.awardsWinsCount++;
          state.awardsHistory.insert(0, AwardRecord(
            year: year,
            showId: show.id,
            showName: show.name,
            category: show.categories[ci],
            winnerCompanyId: comp.id,
            winnerTitle: win.title,
            contentId: win.id,
            isSeries: true,
          ));
        }
        state.emitNews(
          category: NewsCategory.awards,
          headline: '"${ranked.first.title}" tops ${show.name}',
          detail: 'Won ${show.categories.first} and major television honours.',
          sourceEntityType: 'series',
          sourceEntityId: '${ranked.first.id}',
          priority: 'important',
        );
      } else {
        final pool = show.medium == 'regional'
            ? recentMovies.where((m) => m.homeMarketId == show.marketId).toList()
            : recentMovies;
        if (pool.isEmpty) continue;
        final ranked = [...pool]..sort((a, b) {
            final sa = a.criticScore + (a.awardsCampaignActive ? 8 : 0) + (show.medium == 'audience' ? a.worldwideGrossM * 0.04 : 0);
            final sb = b.criticScore + (b.awardsCampaignActive ? 8 : 0) + (show.medium == 'audience' ? b.worldwideGrossM * 0.04 : 0);
            return sb.compareTo(sa);
          });
        for (var ci = 0; ci < show.categories.length; ci++) {
          final win = ranked[ci % ranked.length];
          final comp = state.companyById(win.ownerCompanyId);
          if (comp == null) continue;
          if (ci == 0) {
            comp.awardsCount++;
            comp.reputation = SimMath.clamp(comp.reputation + 3.0 * show.prestige, 5, 100);
            comp.ledger.earn(TxCategory.awardsBonus, show.bonusPrizeM, idempotencyKey: 'aw_${show.id}_$year');
            for (final tid in win.allAttachedTalentIds) {
              final t = state.talentById(tid);
              if (t != null) {
                t.awardsCount++;
                t.reputation = SimMath.clamp(t.reputation + 4.0, 10, 100);
              }
            }
          }
          win.awardsWinsCount++;
          state.awardsHistory.insert(0, AwardRecord(
            year: year,
            showId: show.id,
            showName: show.name,
            category: show.categories[ci],
            winnerCompanyId: comp.id,
            winnerTitle: win.title,
            contentId: win.id,
            isSeries: false,
          ));
        }
        state.emitNews(
          category: NewsCategory.awards,
          headline: '"${ranked.first.title}" wins ${show.categories.first} at ${show.name}',
          detail: '${state.companyById(ranked.first.ownerCompanyId)?.name ?? 'Studio'} earns ${SimMath.formatMoney(show.bonusPrizeM)} bonus.',
          sourceEntityType: 'movie',
          sourceEntityId: '${ranked.first.id}',
          priority: 'important',
        );
      }
    }
    if (state.awardsHistory.length > 200) {
      state.awardsHistory.removeRange(200, state.awardsHistory.length);
    }
  }

  // ── Decisions & Macro Economy ────────────────────────────────────────────
  static SimResult<String> resolveDecision(WorldState state, int decisionId, String optionId) {
    final matches = state.pendingDecisions.where((d) => d.id == decisionId && !d.resolved).toList();
    if (matches.isEmpty) return const SimResult.failure('Decision already resolved.');
    final dec = matches.first;
    final opt = dec.options.firstWhere((o) => o.id == optionId, orElse: () => dec.options.first);
    final comp = state.playerCompany;
    if (opt.cashDeltaM < 0) {
      comp.ledger.spend(TxCategory.prCrisis, -opt.cashDeltaM, idempotencyKey: 'dec_${dec.id}');
    } else if (opt.cashDeltaM > 0) {
      comp.ledger.earn(TxCategory.otherOperating, opt.cashDeltaM, idempotencyKey: 'dec_${dec.id}');
    }
    comp.reputation = SimMath.clamp(comp.reputation + opt.repDelta, 5, 100);
    if (dec.relatedEntityType == 'movie') {
      final m = state.movieById(dec.relatedEntityId);
      if (m != null) {
        m.scriptQuality = SimMath.clamp(m.scriptQuality + opt.qualityDelta, 20, 99);
        m.delaysDays += opt.delayDays;
        m.phaseDaysElapsed -= opt.delayDays;
      }
    }
    dec.resolved = true;
    return SimResult.success(opt.label, 'Resolved: ${opt.label}.');
  }

  static void tickEconomyMonthly(WorldState state) {
    final eco = state.economy;
    eco.gdpGrowth = SimMath.round4(SimMath.clamp(eco.gdpGrowth + state.rng.gauss(stdDev: 0.004) + (0.024 - eco.gdpGrowth) * 0.08, -0.04, 0.06));
    eco.inflationIndex = SimMath.round4(SimMath.clamp(eco.inflationIndex * (1.0 + 0.0022), 0.9, 3.0));
    eco.globalPiracy = SimMath.round1(SimMath.clamp(eco.globalPiracy + state.rng.gauss(stdDev: 0.9), 8, 52));
    eco.genreTrends.updateAll((_, v) => SimMath.round2(SimMath.clamp(v + (1.0 - v) * 0.1 + state.rng.gauss(stdDev: 0.04), 0.72, 1.35)));
    if (eco.disruptionDaysLeft > 0) {
      eco.disruptionDaysLeft = (eco.disruptionDaysLeft - 30).clamp(0, 365);
      if (eco.disruptionDaysLeft == 0) {
        eco.disruptionSeverity = 0;
        eco.strikeActive = false;
        eco.activeDisruptionLabel = '';
      }
    } else if (state.rng.chance(0.025 * state.difficulty.eventRate)) {
      final isStrike = state.rng.chance(0.35);
      eco.strikeActive = isStrike;
      eco.disruptionSeverity = isStrike ? 0.18 : 0.12;
      eco.disruptionDaysLeft = isStrike ? 90 : 45;
      eco.activeDisruptionLabel = isStrike ? 'Industry Guild Strike' : 'Global Weather & Travel Disruption';
      state.emitNews(
        category: NewsCategory.strike,
        headline: eco.activeDisruptionLabel,
        detail: isStrike
            ? 'Shooting delays and overrun risks heightened for ~90 days.'
            : 'Temporary box-office dip expected across affected regions.',
        sourceEntityType: 'market',
        sourceEntityId: 'global',
        priority: 'important',
      );
    }
  }

  // ── Optional Secondary Business Expansions (Phase 7) ─────────────────────
  static const Map<ExpansionType, ({double baseCost, double weeklyRev, double weeklyExp, double unlockRep})> expansionSpecs = {
    ExpansionType.merchandise: (baseCost: 18, weeklyRev: 1.4, weeklyExp: 0.45, unlockRep: 35),
    ExpansionType.music: (baseCost: 35, weeklyRev: 2.3, weeklyExp: 0.75, unlockRep: 42),
    ExpansionType.gaming: (baseCost: 65, weeklyRev: 4.1, weeklyExp: 1.8, unlockRep: 50),
    ExpansionType.animationFacility: (baseCost: 48, weeklyRev: 1.9, weeklyExp: 0.7, unlockRep: 40),
    ExpansionType.vfxFacility: (baseCost: 44, weeklyRev: 1.7, weeklyExp: 0.65, unlockRep: 38),
    ExpansionType.talentAgency: (baseCost: 42, weeklyRev: 2.1, weeklyExp: 0.7, unlockRep: 48),
    ExpansionType.liveTv: (baseCost: 78, weeklyRev: 4.8, weeklyExp: 1.9, unlockRep: 54),
    ExpansionType.sportsBroadcasting: (baseCost: 120, weeklyRev: 7.4, weeklyExp: 3.1, unlockRep: 60),
    ExpansionType.cinemaOwnership: (baseCost: 95, weeklyRev: 5.5, weeklyExp: 2.1, unlockRep: 55),
    ExpansionType.themeParks: (baseCost: 220, weeklyRev: 14.0, weeklyExp: 5.2, unlockRep: 68),
  };

  static SimResult<int> upgradeExpansion(WorldState state, ExpansionType type) {
    final comp = state.playerCompany;
    final spec = expansionSpecs[type]!;
    final lvl = comp.expansions[type.id] ?? 0;
    if (lvl >= 5) return SimResult.failure('${type.label} is already maxed (Lvl 5).');
    if (!state.sandboxMode && comp.reputation < spec.unlockRep) {
      return SimResult.failure('Unlocks at ${spec.unlockRep.round()} reputation.');
    }
    final cost = SimMath.round2(spec.baseCost * SimMath.powSafe(1.55, lvl));
    if (!state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Requires ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.expansionCapex, cost);
    comp.expansions[type.id] = lvl + 1;
    comp.fixedAssetValueM = SimMath.round2(comp.fixedAssetValueM + cost * 0.6);
    if (type == ExpansionType.vfxFacility) {
      comp.facilities['vfx_facility'] = lvl + 1;
    } else if (type == ExpansionType.cinemaOwnership) {
      comp.ownedCinemaScreens += 450;
    }
    return SimResult.success(lvl + 1, 'Upgraded ${type.label} to Level ${lvl + 1}.');
  }

  static void tickExpansionsWeekly(WorldState state) {
    final wIdx = state.calendar.weekIndex;
    for (final comp in state.companies) {
      if (!comp.isActive || comp.expansions.isEmpty) continue;
      comp.expansions.forEach((id, lvl) {
        if (lvl <= 0) return;
        final type = ExpansionType.fromId(id);
        final spec = expansionSpecs[type];
        if (spec == null) return;
        final scale = 1.0 + (lvl - 1) * 0.40;
        final cycleMult = SimMath.clamp(0.78 + state.economy.gdpGrowth * 4.5 + state.rng.gauss(stdDev: 0.14), 0.55, 1.30);
        final franchiseSynergy = type == ExpansionType.themeParks || type == ExpansionType.merchandise
            ? (1.0 + state.franchises.where((f) => f.ownerCompanyId == comp.id).length * 0.08)
            : 1.0;
        comp.ledger.earn(
          TxCategory.expansionRevenue,
          SimMath.round2(spec.weeklyRev * 0.62 * scale * franchiseSynergy * cycleMult),
          idempotencyKey: 'exr_${comp.id}_${id}_w$wIdx',
        );
        comp.ledger.spend(
          TxCategory.expansionExpense,
          SimMath.round2(spec.weeklyExp * 1.24 * scale * state.difficulty.costMult),
          idempotencyKey: 'exe_${comp.id}_${id}_w$wIdx',
        );
      });
    }
  }
}
