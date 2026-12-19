/// Phase 4: Deterministic Strategic Rival AI & Fog-of-War Intelligence (`bow_sim` v52).
///
/// Replaces pure random dice rolls with explicit rule-based plans across 10
/// archetypes, financially justified competitive responses, strategy evolution,
/// and competitor intelligence profiles that hide exact unreleased budgets.
library;

import '../core/math_utils.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../models/company.dart';
import '../models/enums.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';
import 'box_office_system.dart';
import 'marketing_campaign_system.dart';
import 'ott_system.dart';

class StrategicRivalSystem {
  StrategicRivalSystem._();

  static const Map<String, String> archetypeLabels = {
    'blockbuster': 'Blockbuster Specialist',
    'horror': 'Independent Horror Studio',
    'prestige': 'Prestige Film Studio',
    'family': 'Family Entertainment Co.',
    'regional': 'Regional Movie Studio',
    'premium_ott': 'Premium Streaming Platform',
    'ad_ott': 'Ad-Supported Streamer',
    'franchise': 'Franchise-Focused Studio',
    'low_price_ott': 'Low-Price Streamer',
    'sports_ott': 'Sports-Focused Platform',
  };

  /// Ensures every active rival owns a persistent [RivalStrategyProfile].
  static RivalStrategyProfile profileFor(WorldState state, CompanyEntity comp) {
    final existing = state.rivalProfiles[comp.id];
    if (existing != null) return existing;

    final arch = switch (comp.strategy) {
      RivalStrategy.blockbuster => comp.id.contains('titan') ? 'franchise' : 'blockbuster',
      RivalStrategy.horrorSpecialist => 'horror',
      RivalStrategy.prestige => 'prestige',
      RivalStrategy.family => 'family',
      RivalStrategy.regional => 'regional',
      RivalStrategy.premiumOtt => 'premium_ott',
      RivalStrategy.adOtt => comp.id.contains('pulse') ? 'low_price_ott' : 'ad_ott',
      RivalStrategy.sportsOtt => 'sports_ott',
    };
    final strengths = switch (arch) {
      'horror' => const ['horror', 'thriller'],
      'prestige' => const ['drama', 'war', 'documentary'],
      'family' => const ['animation', 'family', 'comedy'],
      'regional' => const ['action', 'drama', 'musical'],
      'sports_ott' => const ['sports', 'action'],
      'franchise' => const ['scifi', 'action', 'fantasy'],
      _ => const ['action', 'scifi', 'thriller'],
    };
    final created = RivalStrategyProfile(
      archetypeId: arch,
      riskTolerance: arch == 'horror' || arch == 'low_price_ott' ? 0.35 : 0.65,
      contentBudgetPct: comp.kind == CompanyKind.streamer ? 0.44 : 0.34,
      genreStrengths: strengths,
      regionalPriorities: [comp.homeMarketId],
      targetMarketShareBo: comp.kind == CompanyKind.streamer ? 0.04 : 0.16,
      targetMarketShareOtt: comp.kind == CompanyKind.streamer ? 0.22 : 0.05,
      nextYearPlan: 'Build core ${strengths.first} slate while defending margins.',
      lastPivotYear: state.calendar.year,
    );
    state.rivalProfiles[comp.id] = created;
    return created;
  }

  /// Deterministic quarterly strategic evaluation & financially justified
  /// competitive counter-moves responding to the player's actual actions!
  static void evaluateCompetitiveResponses(WorldState state) {
    final today = state.calendar.dayIndex;
    final playerMoviesSoon = state.movies
        .where((m) =>
            m.ownerCompanyId == state.playerCompanyId &&
            m.plannedReleaseDay > today &&
            m.plannedReleaseDay <= today + 45 &&
            m.phase != ProductionPhase.cancelled)
        .toList();
    final playerPlat = state.playerPrimaryPlatform;

    for (final comp in state.companies) {
      if (comp.isPlayer || !comp.isActive) continue;
      if (comp.kind == CompanyKind.bank || comp.kind == CompanyKind.agency || comp.kind == CompanyKind.adAgency) {
        continue;
      }
      final prof = profileFor(state, comp);

      // 1. Evolve strategy when distressed or missing share targets (rule-based!)
      var pivotedThisQuarter = false;
      if (comp.weeksInDistress >= 3 && state.calendar.year > prof.lastPivotYear) {
        prof.archetypeId = 'horror';
        comp.strategy = RivalStrategy.horrorSpecialist;
        prof.genreStrengths = const ['horror', 'thriller'];
        prof.riskTolerance = 0.28;
        prof.contentBudgetPct = 0.24;
        prof.lastPivotYear = state.calendar.year;
        prof.nextYearPlan = 'Pivot to disciplined low-budget ROI slate to repair balance sheet.';
        prof.logDecision('Pivoted to low-risk lean slate (${state.calendar.year}).');
        pivotedThisQuarter = true;
      }

      // 2. Release-date shift / counterprogramming when ANY larger film clashes with overlapping markets
      final activeUpcoming = state.movies
          .where((m) =>
              m.ownerCompanyId != comp.id &&
              m.plannedReleaseDay > today &&
              m.plannedReleaseDay <= today + 45 &&
              m.phase != ProductionPhase.cancelled)
          .toList();
      final clashPool = playerMoviesSoon.isNotEmpty ? [...playerMoviesSoon, ...activeUpcoming] : activeUpcoming;
      if (clashPool.isNotEmpty) {
        for (final rm in state.movies.where((m) => m.ownerCompanyId == comp.id && m.phase == ProductionPhase.ready && m.plannedReleaseDay > today)) {
          final clash = clashPool.where((pm) =>
              (pm.plannedReleaseDay - rm.plannedReleaseDay).abs() <= 4 &&
              pm.budgetM >= rm.budgetM * 1.15 &&
              pm.targetMarkets.any((mk) => rm.targetMarkets.contains(mk))).toList();
          if (clash.isNotEmpty && comp.cashM > 20) {
            final newDay = state.calendar.nextFridayOnOrAfter(rm.plannedReleaseDay + 14);
            final moveRes = BoxOfficeSystem.scheduleRelease(
              state,
              movieId: rm.id,
              releaseDay: newDay,
              strategy: rm.releaseStrategy,
              theatricalWindowDays: rm.theatricalWindowDays,
              targetMarkets: rm.targetMarkets,
              plfEnabled: rm.plfEnabled,
            );
            if (moveRes.ok) {
              prof.logDecision('Shifted "${rm.title}" +2w away from "${clash.first.title}" clash.');
              break;
            }
          }
          // Financially justified marketing push when defending opening weekend!
          if (rm.plannedReleaseDay - today <= 21 && comp.cashM > 45 && rm.marketing.awareness < 0.55) {
            final mktRes = MarketingCampaignSystem.runGatedStage(state, movieId: rm.id, stageId: 'digital_ads');
            if (mktRes.ok) {
              prof.logDecision('Escalated digital ads on "${rm.title}" against rival window.');
            }
          }
        }
      }

      // 3. Streaming price response & underserved regional expansion
      final ownedPlats = state.platformsOwnedBy(comp.id);
      if (ownedPlats.isNotEmpty && playerPlat != null) {
        final plat = ownedPlats.first;
        final playerPrice = playerPlat.weightedAvgPaidPriceUsd;
        final myStd = plat.plans.where((p) => p.type == SubscriptionPlanType.standard).toList();
        if (myStd.isNotEmpty &&
            playerPrice > 0 &&
            playerPrice < myStd.first.monthlyPriceUsd - 2.0 &&
            plat.currentChurnRateMonthly > 0.055 &&
            comp.cashM > 35) {
          final nextPx = SimMath.round2((myStd.first.monthlyPriceUsd - 0.75).clamp(4.99, 24.99));
          final pxRes = OttSystem.configurePlan(state, platformId: plat.id, planType: SubscriptionPlanType.standard, active: true, monthlyPriceUsd: nextPx);
          if (pxRes.ok) {
            prof.logDecision('Cut Standard price to \$${nextPx.toStringAsFixed(2)} matching price pressure.');
          }
        }

        // Expand into highest-growth unlaunched markets (contests player markets too!)
        if (comp.cashM > 140 && plat.currentOperatingProfitMonthlyM >= 0) {
          final missing = MarketsData.markets
              .where((m) => !(plat.territories[m.id]?.launched ?? false))
              .toList()
            ..sort((a, b) => b.growthRateAnnual.compareTo(a.growthRateAnnual));
          if (missing.isNotEmpty) {
            final launchRes = OttSystem.launchMarket(state, platformId: plat.id, marketId: missing.first.id, priceIndex: missing.first.affordabilityIndex);
            if (launchRes.ok) {
              prof.logDecision('Entered ${missing.first.shortName} streaming market.');
            }
          }
        }
      }

      // 4. Refresh deterministic next-year business plan (preserve pivot message!)
      if (!pivotedThisQuarter) {
        final gName = ContentData.genre(prof.genreStrengths.first).name;
        prof.nextYearPlan = comp.cashM < 30
            ? 'Preserve liquidity, draw low-risk debt only if needed, hold greenlights.'
            : 'Target ${(prof.targetMarketShareBo * 100).round()}% BO share via $gName releases; defend ${MarketsData.byId(comp.homeMarketId).shortName}.';
      }
    }
  }

  /// Generates a fog-of-war competitor intelligence profile (never leaks exact
  /// unreleased budgets or internal scripts!).
  static RivalIntelligenceProfile buildIntelligence(WorldState state, String companyId) {
    final comp = state.companyById(companyId)!;
    final prof = profileFor(state, comp);
    final plat = state.platformsOwnedBy(comp.id).isEmpty ? null : state.platformsOwnedBy(comp.id).first;
    final activeProd = state.movies
        .where((m) =>
            m.ownerCompanyId == comp.id &&
            (m.phase == ProductionPhase.preProduction ||
                m.phase == ProductionPhase.shooting ||
                m.phase == ProductionPhase.postProduction))
        .length;
    final low = (activeProd - 1).clamp(0, 20);
    final high = activeProd + 1;
    final dated = state.movies
        .where((m) => m.ownerCompanyId == comp.id && m.phase == ProductionPhase.ready && m.plannedReleaseDay > state.calendar.dayIndex)
        .map((m) => '${m.title} (${state.calendar.resolve(m.plannedReleaseDay).shortLabel})')
        .take(5)
        .toList();
    final franchises = state.franchises
        .where((f) => f.ownerCompanyId == comp.id)
        .map((f) => '${f.name} (${SimMath.formatMoney(f.totalGrossM)})')
        .take(5)
        .toList();
    final health = comp.weeksInDistress >= 3
        ? 'Distressed'
        : (comp.cashM > 180 ? 'Strong Reserves' : (comp.cashM > 60 ? 'Stable' : 'Tight Cash'));
    final subTrend = plat == null
        ? 'No OTT platform'
        : (plat.monthlyHistory.length >= 2
            ? (plat.monthlyHistory.last.netAddsM >= 0
                ? 'Growing (+${SimMath.formatMillions(plat.monthlyHistory.last.netAddsM)}/mo)'
                : 'Contracting (${SimMath.formatMillions(plat.monthlyHistory.last.netAddsM)}/mo)')
            : '${SimMath.formatMillions(plat.totalPaidSubscribersM)} paid');

    return RivalIntelligenceProfile(
      companyId: comp.id,
      name: comp.name,
      archetypeLabel: archetypeLabels[prof.archetypeId] ?? comp.strategy.label,
      financialHealthLabel: health,
      creditRating: comp.creditRating,
      marketShareBo: comp.marketShareBo,
      marketShareOtt: comp.marketShareOtt,
      subscriberTrendLabel: subTrend,
      nextYearPlan: prof.nextYearPlan,
      successfulFranchises: franchises,
      upcomingDatedReleases: dated,
      activeProdRangeLabel: '$low–$high projects (unreleased terms confidential)',
      recentDecisions: List.of(prof.recentDecisions),
    );
  }
}
