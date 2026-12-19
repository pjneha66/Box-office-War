/// v60 Social Media Platform system.
///
/// Original fictional platforms only — no real-world network is copied. Every
/// platform must be genuinely built (concept → prototype → backend → mobile
/// app → recommendation systems → creator tools → ad tools → beta → launch)
/// and then competes for the same finite household attention as movies, OTT,
/// games and live entertainment.
///
/// User growth is a bounded logistic model: addressable market × product
/// appeal × network effect × marketing, minus churn and capped by
/// infrastructure capacity. There is no unbounded or free user growth.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/markets_data.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/world_state.dart';
import 'era_system.dart';

class SocialPlatformSystem {
  SocialPlatformSystem._();

  static const Map<SocialStage, double> stageCostM = {
    SocialStage.concept: 1.2,
    SocialStage.prototype: 2.4,
    SocialStage.backend: 4.5,
    SocialStage.mobileApp: 3.5,
    SocialStage.recommendations: 5.0,
    SocialStage.creatorTools: 3.0,
    SocialStage.adTools: 2.6,
    SocialStage.beta: 2.0,
    SocialStage.launched: 0.0,
    SocialStage.scaling: 0.0,
  };

  static const List<SocialStage> stageOrder = [
    SocialStage.concept,
    SocialStage.prototype,
    SocialStage.backend,
    SocialStage.mobileApp,
    SocialStage.recommendations,
    SocialStage.creatorTools,
    SocialStage.adTools,
    SocialStage.beta,
  ];

  static const Map<int, double> upgradeBaseCostM = {
    2: 3.5,
    3: 6.0,
    4: 9.5,
    5: 14.0,
    6: 20.0,
    7: 28.0,
    8: 38.0,
    9: 50.0,
    10: 66.0,
  };

  // ── Creation & product development ────────────────────────────────────────

  static SimResult<SocialPlatform> foundPlatform(
    WorldState state, {
    required String companyId,
    required String name,
    required SocialCategory category,
    required String primaryMarketId,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company is not active.');
    }
    if (comp.isPlayer && !EraSystem.isAvailable(state, BusinessLine.socialPlatform)) {
      return const SimResult.failure(
          'Social platforms unlock in the Social Video era (2014+).');
    }
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a platform name.');
    if (state.empire.socialPlatforms.where((p) => p.ownerCompanyId == companyId).length >= 4) {
      return const SimResult.failure('A company may operate at most 4 social platforms.');
    }
    final market = MarketsData.markets.where((m) => m.id == primaryMarketId);
    if (market.isEmpty) return const SimResult.failure('Unknown launch market.');
    const setup = 1.5;
    if (!comp.ledger.spend(TxCategory.socialProduct, setup,
        idempotencyKey: 'soc_found_${companyId}_${clean.toLowerCase()}_${state.calendar.dayIndex}')) {
      return const SimResult.failure('Could not fund platform setup.');
    }
    final plat = SocialPlatform(
      id: state.ids.next(),
      ownerCompanyId: companyId,
      name: clean,
      category: category,
      stage: SocialStage.concept,
      stageDaysLeft: SimMath.clampInt(
          (SocialStage.concept.baseDays * (0.85 + state.rng.nextDouble() * 0.3)).round(), 7, 40),
      markets: [primaryMarketId],
      visualSeed: state.ids.next(),
    );
    state.empire.socialPlatforms.add(plat);
    state.emitNews(
      category: NewsCategory.streamingMilestone,
      headline: '${comp.name} begins building "$clean"',
      detail: 'An original ${category.label} platform targeting ${MarketsData.byId(primaryMarketId).name}.',
      sourceEntityType: 'social',
      sourceEntityId: '${plat.id}',
    );
    return SimResult.success(plat, 'Started "$clean" product development.');
  }

  static SimResult<SocialPlatform> investLevel(
    WorldState state,
    int platformId, {
    required String track, // infra | moderation | recsys | adtech | creatorTools
  }) {
    final plat = state.empire.socialById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final comp = state.companyById(plat.ownerCompanyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Owner company inactive.');
    final current = switch (track) {
      'infra' => plat.infraLevel,
      'moderation' => plat.moderationLevel,
      'recsys' => plat.recsysLevel,
      'adtech' => plat.adTechLevel,
      'creatorTools' => plat.creatorToolsLevel,
      _ => 0,
    };
    final max = track == 'moderation' ? 5 : 10;
    if (current >= max) return const SimResult.failure('Already at maximum level.');
    if (current == 0) return const SimResult.failure('Unknown capability.');
    final base = upgradeBaseCostM[current + 1] ?? 66.0;
    final cost = SimMath.round2(base * (track == 'infra' ? 1.15 : 1.0));
    if (!comp.ledger.spend(TxCategory.socialProduct, cost,
        idempotencyKey: 'soc_up_${plat.id}_${track}_${current + 1}')) {
      return SimResult.failure('Needs ${SimMath.formatMoney(cost)} to upgrade ${track}.');
    }
    switch (track) {
      case 'infra':
        plat.infraLevel++;
      case 'moderation':
        plat.moderationLevel++;
      case 'recsys':
        plat.recsysLevel++;
      case 'adtech':
        plat.adTechLevel++;
      case 'creatorTools':
        plat.creatorToolsLevel++;
    }
    return SimResult.success(plat, 'Upgraded $track to level ${current + 1}.');
  }

  static SimResult<SocialPlatform> setBudgets(
    WorldState state,
    int platformId, {
    double? creatorFundMonthlyM,
    double? marketingMonthlyM,
    double? moderationBudgetMonthlyM,
  }) {
    final plat = state.empire.socialById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    if (creatorFundMonthlyM != null) {
      plat.creatorFundMonthlyM = SimMath.round2(SimMath.clamp(creatorFundMonthlyM, 0, 80));
    }
    if (marketingMonthlyM != null) {
      plat.marketingMonthlyM = SimMath.round2(SimMath.clamp(marketingMonthlyM, 0, 120));
    }
    if (moderationBudgetMonthlyM != null) {
      plat.moderationBudgetMonthlyM = SimMath.round2(SimMath.clamp(moderationBudgetMonthlyM, 0, 60));
    }
    return SimResult.success(plat, 'Updated monthly budgets for ${plat.name}.');
  }

  static SimResult<SocialPlatform> expandMarket(
    WorldState state,
    int platformId,
    String marketId,
  ) {
    final plat = state.empire.socialById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    if (!plat.isLive) return const SimResult.failure('Launch the platform before regional expansion.');
    if (plat.markets.contains(marketId)) return const SimResult.failure('Already live in that market.');
    final m = MarketsData.byId(marketId);
    if (m.id != marketId) return const SimResult.failure('Unknown market.');
    final comp = state.companyById(plat.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company missing.');
    final cost = SimMath.round2(2.5 + m.populationMillions * 0.035 + m.affordabilityIndex * 1.2);
    if (!comp.ledger.spend(TxCategory.socialProduct, cost,
        idempotencyKey: 'soc_mkt_${plat.id}_$marketId')) {
      return SimResult.failure('Market expansion needs ${SimMath.formatMoney(cost)}.');
    }
    plat.markets.add(marketId);
    plat.stage = SocialStage.scaling;
    plat.contentQuality = SimMath.clamp(plat.contentQuality + 2.0, 0, 100);
    return SimResult.success(plat, 'Expanded ${plat.name} into ${m.name}.');
  }

  // ── Capacity / quality helpers ────────────────────────────────────────────

  static double capacityMauM(SocialPlatform p) => SimMath.round2(1.5 + SimMath.powSafe(p.infraLevel.toDouble(), 1.4) * 3.2);

  static double appealScore(SocialPlatform p) {
    final product = p.recsysLevel * 4.0 +
        p.creatorToolsLevel * 3.0 +
        p.adTechLevel * 1.2 +
        p.moderationLevel * 3.5 +
        p.infraLevel * 2.5;
    return SimMath.clamp(product + p.contentQuality * 0.35 + p.satisfaction * 0.2, 5.0, 100.0);
  }

  /// Addressable monthly-active users across the platform's live markets.
  static double addressableMauM(WorldState state, SocialPlatform p) {
    var total = 0.0;
    for (final mid in p.markets) {
      final m = MarketsData.byId(mid);
      if (m.id != mid) continue;
      // Smartphone / broadband reach follows streaming adoption in the market.
      total += m.populationMillions * 0.56 * (0.35 + m.streamingAdoption * 0.65);
    }
    return SimMath.round2(total);
  }

  // ── Daily tick: product pipeline ──────────────────────────────────────────

  static void tickDaily(WorldState state) {
    if (state.empire.socialPlatforms.isEmpty) return;
    for (final p in state.empire.socialPlatforms) {
      if (p.isLive) continue;
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      p.stageDaysLeft--;
      if (p.stageDaysLeft > 0) continue;

      final cost = SimMath.round2((stageCostM[p.stage] ?? 1.0) *
          (0.85 + state.rng.nextDouble() * 0.3) *
          (p.category == SocialCategory.shortVideo ? 1.25 : 1.0));
      if (!comp.ledger.spend(TxCategory.socialProduct, cost,
          idempotencyKey: 'soc_stage_${p.id}_${p.stage.id}')) {
        // Insufficient funds: development stalls until funded.
        p.stageDaysLeft = 7;
        continue;
      }

      final idx = stageOrder.indexOf(p.stage);
      if (idx < 0) continue;
      if (idx >= stageOrder.length - 1) {
        _launch(state, p);
      } else {
        final next = stageOrder[idx + 1];
        // Each completed stage improves the underlying product.
        switch (p.stage) {
          case SocialStage.backend:
            p.infraLevel = SimMath.clampInt(p.infraLevel + 1, 1, 10);
          case SocialStage.recommendations:
            p.recsysLevel = SimMath.clampInt(p.recsysLevel + 1, 1, 10);
          case SocialStage.creatorTools:
            p.creatorToolsLevel = SimMath.clampInt(p.creatorToolsLevel + 1, 1, 10);
          case SocialStage.adTools:
            p.adTechLevel = SimMath.clampInt(p.adTechLevel + 1, 1, 10);
          case SocialStage.beta:
            p.moderationLevel = SimMath.clampInt(p.moderationLevel + 1, 1, 5);
          default:
            break;
        }
        p.stage = next;
        p.stageDaysLeft = SimMath.clampInt(
            (next.baseDays * (0.8 + state.rng.nextDouble() * 0.4) *
                    (p.category == SocialCategory.shortVideo ? 1.2 : 1.0))
                .round(),
            5,
            120);
      }
    }
  }

  static void _launch(WorldState state, SocialPlatform p) {
    final comp = state.companyById(p.ownerCompanyId);
    p.stage = SocialStage.launched;
    p.stageDaysLeft = 0;
    p.launchedDay = state.calendar.dayIndex;
    p.contentQuality = SimMath.clamp(42 + p.recsysLevel * 2.0 + p.creatorToolsLevel * 1.6, 20, 90);
    p.satisfaction = SimMath.clamp(42 + p.moderationLevel * 5.0 + p.infraLevel * 3.0, 20, 90);
    p.reputation = SimMath.clamp(45 + p.recsysLevel * 2.0, 20, 80);
    // Seed a small genuine beta cohort (no free users).
    final addressable = addressableMauM(state, p);
    p.betaUsersM = SimMath.round4(addressable * 0.006 + 0.05);
    p.mauM = p.betaUsersM;
    p.registeredUsersM = SimMath.round2(p.mauM * 1.5);
    p.dauM = SimMath.round2(p.mauM * 0.42);
    p.creatorsK = SimMath.round1(p.mauM * 2.0);
    p.engagementMinutes = SimMath.round1(18 + p.recsysLevel * 2.5 + p.category.engagementMult * 6);
    p.retention30 = SimMath.round2(SimMath.clamp(0.22 + p.creatorToolsLevel * 0.02, 0.1, 0.6));
    p.churnMonthly = 0.09;
    comp?.reputation = SimMath.round1(SimMath.clamp((comp.reputation) + 1.5, 0, 100));
    state.emitNews(
      category: NewsCategory.streamingMilestone,
      headline: '${comp?.name ?? 'Independent team'} launches social platform "${p.name}"',
      detail: 'Original ${p.category.label} experience debuting in '
          '${p.markets.map((m) => MarketsData.byId(m).shortName).join(', ')}.',
      sourceEntityType: 'social',
      sourceEntityId: '${p.id}',
      priority: 'important',
    );
  }

  // ── Monthly tick: network growth, creator economy & monetization ──────────

  static void tickMonthly(WorldState state) {
    if (state.empire.socialPlatforms.isEmpty) return;
    final monthKey = state.calendar.year * 12 + state.calendar.current.month;

    // Rival platform scale in each market (finite audience competition).
    final rivalMauByMarket = <String, double>{};
    for (final p in state.empire.socialPlatforms) {
      if (!p.isLive) continue;
      if (_isPlayerControlled(state, p.ownerCompanyId)) continue;
      for (final m in p.markets) {
        rivalMauByMarket[m] = (rivalMauByMarket[m] ?? 0.0) + p.mauM / p.markets.length;
      }
    }

    for (final p in state.empire.socialPlatforms) {
      if (!p.isLive) continue;
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      final playerControlled = _isPlayerControlled(state, p.ownerCompanyId);

      final addressable = addressableMauM(state, p);
      final appeal = appealScore(p);
      final appealFrac = SimMath.clamp(appeal / 100.0, 0.05, 1.0);
      final capacity = capacityMauM(p);

      // Competition caps the share any single platform can capture.
      var rivalPressure = 0.0;
      for (final m in p.markets) {
        final pop = MarketsData.byId(m).householdsMillions;
        final rivals = rivalMauByMarket[m] ?? 0.0;
        rivalPressure += SimMath.clamp(rivals / (pop * 0.55 + 0.5), 0.0, 1.0) / p.markets.length;
      }
      final maxShare = SimMath.clamp(0.62 - rivalPressure * 0.32, 0.12, 0.62);
      final ceiling = addressable * maxShare;

      // Churn: satisfaction, capacity overrun, and ads fatigue.
      final capacityOverrun = p.mauM > capacity ? (p.mauM - capacity) / capacity : 0.0;
      final adFatigue = p.adTechLevel > 6 ? (p.adTechLevel - 6) * 0.004 : 0.0;
      final targetChurn = SimMath.clamp(
        0.105 - p.retention30 * 0.09 - p.moderationLevel * 0.006 + capacityOverrun * 0.12 + adFatigue +
            (60 - p.contentQuality).clamp(0, 60) * 0.0009,
        0.015,
        0.35,
      );
      p.churnMonthly = SimMath.round4(SimMath.lerp(p.churnMonthly, targetChurn, 0.35));

      // Net adds = f(room × appeal × marketing × creator supply) − churned users.
      final room = (ceiling - p.mauM).clamp(0.0, ceiling);
      final creatorSupply = SimMath.clamp(p.creatorsK / (p.mauM * 6.0 + 1.0), 0.2, 1.6);
      final marketingBoost = SimMath.clamp(p.marketingMonthlyM * 0.028, 0.0, 0.30);
      final viral = 0.012 + appealFrac * 0.055 + creatorSupply * 0.028 + marketingBoost;
      final adds = room * SimMath.clamp(viral, 0.0, 0.42);
      final churned = p.mauM * p.churnMonthly;
      p.mauM = SimMath.round4(SimMath.clamp(p.mauM + adds - churned, 0.0, capacity * 1.15));
      final reg = p.registeredUsersM + adds * 1.7;
      p.registeredUsersM = SimMath.round2(reg > p.mauM * 1.22 ? reg : p.mauM * 1.22);
      p.dauM = SimMath.round2(p.mauM * SimMath.clamp(0.32 + appealFrac * 0.28 + p.creatorToolsLevel * 0.012, 0.15, 0.78));

      // Creator ecosystem.
      final creatorTargetK = p.mauM * (4.0 + p.creatorToolsLevel * 1.4) * (1.0 + SimMath.clamp(p.creatorFundMonthlyM * 0.03, 0, 0.9)) *
          SimMath.clamp(p.creatorToolsLevel / 5.0, 0.3, 1.5);
      p.creatorsK = SimMath.round1(SimMath.lerp(p.creatorsK, creatorTargetK, 0.25) + (p.creatorFundMonthlyM > 0 ? adds * 1.2 : 0));
      p.engagementMinutes = SimMath.round1(SimMath.clamp(
        16 + p.recsysLevel * 2.1 + p.creatorToolsLevel * 1.4 + p.contentQuality * 0.16,
        8,
        95,
      ));
      p.contentQuality = SimMath.round1(SimMath.clamp(
        p.contentQuality + (p.creatorsK > p.mauM * 3 ? 0.6 : -0.4),
        10,
        96,
      ));
      p.satisfaction = SimMath.round1(SimMath.clamp(
        28 + p.moderationLevel * 8.5 + p.infraLevel * 4.2 + p.contentQuality * 0.22 - capacityOverrun * 45 - adFatigue * 900,
        5,
        98,
      ));
      p.retention30 = SimMath.round2(SimMath.clamp(
        0.18 + p.retention30 * 0.3 + p.recsysLevel * 0.014 + p.creatorToolsLevel * 0.008 - capacityOverrun * 0.08,
        0.05,
        0.72,
      ));
      p.userGeneratedContentM = SimMath.round2(p.creatorsK * 0.004 + p.mauM * 0.035);

      // Revenue & costs — all through the ledger, once per month.
      double adRevenue = 0.0;
      double subGmv = 0.0;
      double creatorPayouts = 0.0;
      double infraCost = 0.0;
      double moderationCost = 0.0;

      if (playerControlled || p.mauM > 0.05) {
        final adArpu = p.engagementMinutes * 0.0115 * (0.35 + p.adTechLevel * 0.165);
        adRevenue = SimMath.round2(p.mauM * adArpu * (0.75 + p.satisfaction / 250.0));
        // Creator subscription economy (platform collects GMV then remits creators).
        final subConv = SimMath.clamp(0.012 + p.creatorToolsLevel * 0.0035 + p.creatorFundMonthlyM * 0.0004, 0.005, 0.085);
        final avgPrice = 5.99;
        subGmv = SimMath.round2(p.mauM * 1e6 * subConv * avgPrice / 1e6);
        creatorPayouts = SimMath.round2(subGmv * 0.82 + p.creatorFundMonthlyM);
        infraCost = SimMath.round2((0.25 + p.mauM * 0.075) * (1.28 - p.infraLevel * 0.065) + p.mauM * capacityOverrun * 0.05);
        moderationCost = SimMath.round2(0.18 * p.moderationLevel + p.mauM * 0.012 + p.moderationBudgetMonthlyM);
      }
      p.adRevenueM = SimMath.round2(adRevenue);
      p.subscriptionRevenueM = SimMath.round2(subGmv);
      p.creatorPayoutsM = SimMath.round2(creatorPayouts);
      p.infraCostM = SimMath.round2(infraCost);
      p.moderationCostM = SimMath.round2(moderationCost);
      final marketing = SimMath.round2(p.marketingMonthlyM);

      if (adRevenue > 0) {
        comp.ledger.earn(TxCategory.socialAds, adRevenue, idempotencyKey: 'soc_ad_${p.id}_$monthKey');
      }
      if (subGmv > 0) {
        comp.ledger.earn(TxCategory.socialSubscriptions, subGmv, idempotencyKey: 'soc_sub_${p.id}_$monthKey');
      }
      if (creatorPayouts > 0) {
        comp.ledger.spend(TxCategory.socialCreatorPayouts, creatorPayouts,
            idempotencyKey: 'soc_pay_${p.id}_$monthKey');
      }
      if (infraCost > 0) {
        comp.ledger.spend(TxCategory.socialInfra, infraCost, idempotencyKey: 'soc_inf_${p.id}_$monthKey');
      }
      if (moderationCost > 0) {
        comp.ledger.spend(TxCategory.socialModeration, moderationCost,
            idempotencyKey: 'soc_mod_${p.id}_$monthKey');
      }
      if (marketing > 0) {
        comp.ledger.spend(TxCategory.socialMarketing, marketing,
            idempotencyKey: 'soc_mkt_${p.id}_$monthKey');
      }

      final net = adRevenue + subGmv - creatorPayouts - infraCost - moderationCost - marketing;
      p.totalRevenueM = SimMath.round2(p.totalRevenueM + adRevenue + subGmv);
      p.totalCostM = SimMath.round2(p.totalCostM + creatorPayouts + infraCost + moderationCost + marketing);
      p.reputation = SimMath.round1(SimMath.clamp(
        p.reputation + (p.satisfaction - 55) * 0.01 + (net > 0 ? 0.15 : -0.1),
        5,
        98,
      ));
      p.lastTickMonth = monthKey;
    }
  }

  static bool _isPlayerControlled(WorldState state, String companyId) {
    if (companyId == state.playerCompanyId) return true;
    final c = state.companyById(companyId);
    return c != null && c.parentCompanyId == state.playerCompanyId;
  }
}
