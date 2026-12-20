/// First-class OTT Streaming Platform business system.
/// Handles platform creation/expansion/closure, independent pricing per tier,
/// tech/reliability upgrades, password-sharing crackdown, daily engagement, and
/// monthly finite-market cohort billing with causal metric explanations.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/markets_data.dart';
import '../models/content_lifecycle_models.dart';
import '../models/enums.dart';
import '../models/ott.dart';
import '../models/v51_models.dart';
import '../models/world_state.dart';
import 'audience_cohort_system.dart';
import 'content_lifecycle_system.dart';
import 'rights_system.dart';
import 'rules_ott.dart';
import 'streaming_empire_system.dart';
import 'world_factory.dart';

class OttSystem {
  OttSystem._();

  /// Launches a brand-new OTT platform for the player or an AI company.
  static SimResult<OttPlatform> launchPlatform(
    WorldState state, {
    required String companyId,
    required String name,
    required String brandIdentity,
    required String primaryMarketId,
    required double initialTechInvestmentM,
    required double initialMarketingM,
    List<String> extraMarkets = const [],
    List<String> supportedLanguages = const ['English'],
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company not active.');
    }
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      return const SimResult.failure('Enter a valid platform name.');
    }
    final techInit = initialTechInvestmentM.clamp(0.0, 250.0);
    final mktInit = initialMarketingM.clamp(0.0, 150.0);
    final launchFee = SimMath.round2(18.0 + techInit + mktInit);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < launchFee) {
      return SimResult.failure(
          'Launching "$cleanName" needs ${SimMath.formatMoney(launchFee)}.');
    }
    final launchKey = 'ott_launch_${comp.id}_${cleanName}_${state.calendar.dayIndex}';
    if (!comp.ledger.spend(TxCategory.ottTech, launchFee, idempotencyKey: launchKey)) {
      return const SimResult.failure('Platform with this name already launched today.');
    }
    final plat = WorldFactory.buildDefaultPlatform(
      id: state.ids.next(),
      ownerCompanyId: comp.id,
      name: cleanName,
      brandIdentity: brandIdentity,
      primaryMarketId: primaryMarketId,
      initialPaidSubsM: SimMath.clamp(0.08 + mktInit * 0.04, 0.05, 0.85),
      launchedDay: state.calendar.dayIndex,
      extraMarkets: extraMarkets,
    );
    plat.techLevel = SimMath.clampInt(1 + (techInit / 8.0).floor(), 1, 6);
    plat.monthlyMarketingBudgetM = SimMath.round2(mktInit.clamp(0.5, 40.0));
    plat.supportedLanguages = List.of(supportedLanguages);
    state.registerPlatform(plat);

    state.emitNews(
      category: NewsCategory.subscriptionWar,
      headline: '${comp.name} launches streaming service "$cleanName"',
      detail: 'Initial market: ${MarketsData.byId(primaryMarketId).name}. Investment: ${SimMath.formatMoney(launchFee)}.',
      sourceEntityType: 'ott',
      sourceEntityId: '${plat.id}',
      priority: 'important',
    );
    return SimResult.success(plat, 'Launched "$cleanName".');
  }

  /// Toggles an active subscription plan or updates its independent monthly price.
  static SimResult<OttPlatform> configurePlan(
    WorldState state, {
    required int platformId,
    required SubscriptionPlanType planType,
    required bool active,
    required double monthlyPriceUsd,
    double? adLoadMinutesPerHour,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final idx = plat.plans.indexWhere((p) => p.type == planType);
    if (idx < 0) return const SimResult.failure('Plan not available.');
    final plan = plat.plans[idx];
    final prevPrice = plan.monthlyPriceUsd;
    plan.active = active;
    plan.monthlyPriceUsd = planType.isFree ? 0.0 : SimMath.clamp(monthlyPriceUsd, 0.99, 99.99);
    if (adLoadMinutesPerHour != null) {
      plan.adLoadMinutesPerHour = planType.hasAds
          ? SimMath.clamp(adLoadMinutesPerHour, 1.0, 14.0)
          : 0.0;
    }
    if ((plan.monthlyPriceUsd - prevPrice).abs() >= 1.5 && plat.ownerCompanyId == state.playerCompanyId) {
      state.emitNews(
        category: NewsCategory.priceChange,
        headline: '${plat.name} changes ${planType.label} price to \$${plan.monthlyPriceUsd.toStringAsFixed(2)}',
        detail: plan.monthlyPriceUsd > prevPrice
            ? 'Higher ARPU expected; watch monthly churn closely.'
            : 'Lower pricing should boost additions in sensitive regions.',
        sourceEntityType: 'ott',
        sourceEntityId: '${plat.id}',
      );
    }
    return SimResult.success(plat, 'Updated ${planType.label} plan.');
  }

  /// Expands the platform into a new global market territory.
  static SimResult<OttPlatform> launchMarket(
    WorldState state, {
    required int platformId,
    required String marketId,
    double priceIndex = 1.0,
    double localizationInvestmentM = 2.0,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final comp = state.companyById(plat.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner company missing.');
    final t = plat.territories[marketId];
    if (t == null) return const SimResult.failure('Unknown market.');
    if (t.launched) return const SimResult.failure('Already active in this market.');
    final cost = SimMath.round2(3.5 + localizationInvestmentM);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Market launch requires ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.ottMarketing, cost, idempotencyKey: 'ott_mkt_${plat.id}_$marketId');
    t.launched = true;
    t.priceIndex = SimMath.clamp(priceIndex, 0.18, 1.5);
    t.localizationScore = SimMath.clamp(0.45 + localizationInvestmentM * 0.08, 0.4, 0.98);
    t.marketingBudgetMonthlyM = 1.2;
    return SimResult.success(plat, '${plat.name} expanded into ${MarketsData.byId(marketId).name}.');
  }

  /// Updates regional price index, monthly marketing budget, and optional localization boost.
  static SimResult<OttTerritoryState> configureMarket(
    WorldState state, {
    required int platformId,
    required String marketId,
    double? priceIndex,
    double? monthlyMarketingM,
    double localizationBoostCostM = 0.0,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final t = plat.territories[marketId];
    if (t == null || !t.launched) return const SimResult.failure('Market not launched.');
    final comp = state.companyById(plat.ownerCompanyId)!;
    if (localizationBoostCostM > 0) {
      if (comp.isPlayer && !state.sandboxMode && comp.cashM < localizationBoostCostM) {
        return SimResult.failure('Localization requires ${SimMath.formatMoney(localizationBoostCostM)}.');
      }
      comp.ledger.spend(TxCategory.ottMarketing, localizationBoostCostM);
      t.localizationScore = SimMath.clamp(t.localizationScore + 0.14, 0.1, 1.0);
    }
    if (priceIndex != null) t.priceIndex = SimMath.clamp(priceIndex, 0.18, 1.8);
    if (monthlyMarketingM != null) {
      t.marketingBudgetMonthlyM = SimMath.round2(SimMath.clamp(monthlyMarketingM, 0.0, 40.0));
    }
    return SimResult.success(t, 'Updated ${MarketsData.byId(marketId).shortName} settings.');
  }

  /// Updates platform-wide monthly tech & marketing investment budgets.
  static SimResult<OttPlatform> setPlatformBudgets(
    WorldState state, {
    required int platformId,
    double? monthlyMarketingM,
    double? monthlyTechM,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    if (monthlyMarketingM != null) {
      plat.monthlyMarketingBudgetM = SimMath.round2(SimMath.clamp(monthlyMarketingM, 0.2, 80.0));
    }
    if (monthlyTechM != null) {
      plat.monthlyTechInvestmentM = SimMath.round2(SimMath.clamp(monthlyTechM, 0.2, 40.0));
    }
    return SimResult.success(plat, 'Updated platform operating budgets.');
  }

  /// Upgrades streaming tech (recommendation AI, compression, CDN reliability).
  static SimResult<OttPlatform> upgradeTech(WorldState state, int platformId) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    if (plat.techLevel >= 10) return const SimResult.failure('Tech is already maxed.');
    final comp = state.companyById(plat.ownerCompanyId)!;
    final cost = SimMath.round2(8.0 + plat.techLevel * 6.5);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Tech upgrade needs ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.ottTech, cost, idempotencyKey: 'ott_tech_${plat.id}_${plat.techLevel + 1}');
    plat.techLevel++;
    plat.reliability = SimMath.clamp(plat.reliability + 0.008, 0.85, 0.998);
    plat.satisfaction = SimMath.clamp(plat.satisfaction + 0.04, 0.1, 0.99);
    if (plat.techLevel >= 4) plat.maxQuality = StreamingQuality.uhd;
    if (plat.techLevel >= 8) plat.maxQuality = StreamingQuality.imaxEnhanced;
    return SimResult.success(plat, '${plat.name} upgraded to Tech Level ${plat.techLevel}.');
  }

  /// Toggles password-sharing crackdown (short-term conversion lift, churn spike).
  static SimResult<OttPlatform> toggleSharingCrackdown(WorldState state, int platformId, bool enable) {
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    plat.sharingCrackdownActive = enable;
    if (enable) {
      plat.crackdownGraceDays = 90;
      plat.satisfaction = SimMath.clamp(plat.satisfaction - 0.08, 0.1, 0.99);
    }
    return SimResult.success(plat, enable ? 'Sharing crackdown enabled.' : 'Sharing crackdown paused.');
  }

  /// Sells or shuts down an OTT platform cleanly.
  static SimResult<double> sellPlatform(WorldState state, int platformId) {
    final plat = state.platformById(platformId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform not active.');
    final comp = state.companyById(plat.ownerCompanyId)!;
    final salePrice = SimMath.round2(
      (plat.totalPaidSubscribersM * SimMath.clamp(plat.currentArpuUsd * 9.5, 18.0, 120.0)).clamp(5.0, 18000.0),
    );
    comp.ledger.earn(TxCategory.divestiture, salePrice, idempotencyKey: 'ott_sell_${plat.id}');
    plat.active = false;
    // Deactivate contracts & output deals bound to sold platform so exclusivity is released!
    for (final c in state.contracts) {
      if (c.active && c.licenseePlatformId == plat.id) c.active = false;
    }
    for (final d in state.outputDeals) {
      if (d.active && d.platformId == plat.id) d.active = false;
    }
    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '${comp.name} sells ${plat.name} for ${SimMath.formatMoney(salePrice)}',
      detail: 'Divested ${SimMath.formatMillions(plat.totalPaidSubscribersM)} paid subscribers.',
      sourceEntityType: 'ott',
      sourceEntityId: '${plat.id}',
    );
    return SimResult.success(salePrice, 'Sold ${plat.name} for ${SimMath.formatMoney(salePrice)}.');
  }

  /// Hosts a live PPV / special event by acquiring legitimate BroadcastEventRight,
  /// creating its canonical ContentTitle + LicenseContract + ProgrammingSlot, and
  /// executing it through `BroadcastRightsSystem` (zero flat sub shortcuts!).
  static SimResult<double> scheduleLiveEventPpv(
    WorldState state, {
    required int platformId,
    required String eventTitle,
    required String contentKind, // sports, concert, standup, awards
    required double productionFeeM,
    required double ppvPriceUsd,
  }) {
    final acq = BroadcastRightsSystem.acquireBroadcastRights(
      state,
      platformId: platformId,
      eventTitle: eventTitle,
      eventKind: contentKind,
      eventDay: state.calendar.dayIndex,
      rightsFeeM: productionFeeM,
      ppvPriceUsd: ppvPriceUsd,
      exclusive: true,
    );
    if (!acq.ok || acq.value == null) return SimResult.failure(acq.error);
    final ev = acq.value!;
    final plat = state.platformById(platformId)!;
    final res = BroadcastRightsSystem.executeBroadcast(state, ev);
    state.programmingSlots.add(ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: ev.title,
      slotType: 'sports_live',
      scheduledDay: state.calendar.dayIndex,
      genreId: ev.genreId,
      sourceType: ProgrammingSourceType.liveEvent,
      contentId: ev.contentTitleId,
      productionId: ev.id,
      contractId: ev.licenseContractId,
      releaseStrategy: 'live_broadcast',
      eligibleTerritories: List.of(ev.territories),
      deliveryStatus: DeliveryStatus.delivered,
      premiereStatus: PremiereStatus.premiered,
      launched: true,
      actualPremiereDay: state.calendar.dayIndex,
      lastImpactSubsM: res.subLiftM,
      lastImpactSummary: res.summary,
    ));

    state.emitNews(
      category: NewsCategory.streamingMilestone,
      headline: '${plat.name} airs live event "${ev.title}"',
      detail: res.summary,
      sourceEntityType: 'ott',
      sourceEntityId: '${plat.id}',
    );
    final net = SimMath.round2(res.ppvRevM - ev.rightsFeeM);
    return SimResult.success(net, 'Net event profit: ${SimMath.formatMoney(net)} (${SimMath.formatMoney(res.ppvRevM)} PPV).');
  }

  /// Daily engagement & chart viewership attribution strictly bounded within
  /// active user viewing time capacity (`activeUsersM * 2.6` hrs/day) and
  /// delivered, unexpired catalog rights!
  static void tickDaily(WorldState state) {
    final dayWeight = state.calendar.current.dailyStreamingWeight;
    final today = state.calendar.dayIndex;
    for (final plat in state.platforms) {
      if (!plat.active) continue;
      if (plat.crackdownGraceDays > 0) {
        plat.crackdownGraceDays--;
        if (plat.crackdownGraceDays == 0) plat.sharingCrackdownActive = false;
      }

      final activeUsersM = plat.totalPaidSubscribersM + plat.totalFreeUsersM * 0.65;
      final dau = SimMath.round4(activeUsersM * (0.42 + plat.satisfaction * 0.24));
      plat.currentDauM = dau;
      final maxDailyWatchHoursM = SimMath.round4(activeUsersM * 2.6);
      plat.dailyWatchHoursCapacityM = maxDailyWatchHoursM;
      plat.lastDailyWatchHoursM = 0.0;

      final catalog = RightsSystem.activeCatalogForPlatform(state, plat.id);
      if (catalog.isNotEmpty && maxDailyWatchHoursM > 0.001) {
        final totalAttentionScore = catalog.fold(
          0.0,
          (s, t) => s + _titleAttentionWeight(t, today),
        );
        if (totalAttentionScore > 0.001) {
          // Daily pool strictly bounded to available user viewing time!
          final desiredHoursM = dau * 1.65 * (dayWeight / 0.143);
          final dailyPoolHoursM = desiredHoursM.clamp(0.0, maxDailyWatchHoursM);
          final estDailyAdPoolM = plat.currentAdRevenueMonthlyM / 30.0;
          final estDailySubPoolM = plat.currentSubRevenueMonthlyM / 30.0;
          var usedHours = 0.0;
          final launchedIds = plat.launchedMarketIds;

          for (final t in catalog) {
            final share = _titleAttentionWeight(t, today) / totalAttentionScore;
            final titleHours = SimMath.round4(dailyPoolHoursM * share);
            final effRuntime = (t.runtimeHours * t.completionRate).clamp(0.35, 16.0);
            final views = SimMath.round4(titleHours / effRuntime);
            final ageFromPremiere = today - (t.premiereDayActual > 0 ? t.premiereDayActual : t.releaseDay);

            t.dailyViewsM = views;
            t.weeklyViewsM = SimMath.round4(t.weeklyViewsM + views);
            t.monthlyViewsM = SimMath.round4(t.monthlyViewsM + views);
            t.yearlyViewsM = SimMath.round4(t.yearlyViewsM + views);
            t.totalViewsM = SimMath.round4(t.totalViewsM + views);
            t.totalWatchHoursM = SimMath.round4(t.totalWatchHoursM + titleHours);
            usedHours += titleHours;

            // Track unique, day-1, week-1 & repeat viewing (bounded <= 1.25x activeUsersM)
            final uniqueSlice = views * (ageFromPremiere <= 14 ? 0.85 : 0.42);
            t.uniqueViewersM = SimMath.round4((t.uniqueViewersM + uniqueSlice).clamp(0.0, activeUsersM * 1.25));
            t.repeatViewsM = SimMath.round4(t.repeatViewsM + (views - uniqueSlice).clamp(0.0, views));
            if (ageFromPremiere == 0) t.firstDayViewersM = SimMath.round4(t.firstDayViewersM + views);
            if (ageFromPremiere >= 0 && ageFromPremiere < 7) {
              t.firstWeekViewersM = SimMath.round4(t.firstWeekViewersM + views);
            }

            // Non-additive watch-time attribution (sum <= actual platform daily rev!)
            t.estimatedAdContributionM = SimMath.round4(t.estimatedAdContributionM + estDailyAdPoolM * share);
            t.estimatedSubRevAttributionM = SimMath.round4(t.estimatedSubRevAttributionM + estDailySubPoolM * share);
            for (final mid in launchedIds) {
              final cur = t.regionalPopularity[mid] ?? 0.0;
              t.regionalPopularity[mid] = SimMath.round4(cur + views / (launchedIds.isEmpty ? 1 : launchedIds.length));
            }

            t.trendingScore = SimMath.round2(t.trendingScore * 0.94 + views * 1.1);
            if (views > t.everPremierePeakM) {
              t.everPremierePeakM = views;
              if (views > state.records.biggestOttPremiereViewsM) {
                state.records
                  ..biggestOttPremiereViewsM = views
                  ..biggestOttPremiereTitle = t.title
                  ..biggestOttPremierePlatform = plat.name;
              }
            }
          }
          plat.lastDailyWatchHoursM = SimMath.round4(usedHours.clamp(0.0, maxDailyWatchHoursM));
        }
      }

      // Freshness reflects genuinely delivered available catalog (NEVER unfinished slots!)
      plat.catalogFreshness = ContentFreshnessEngine.computeFreshness(state, plat).score;
    }
  }

  /// Monthly billing, cohort acquisition/churn, ad impressions, ARPU, CAC, LTV, and P&L.
  static void tickMonthly(WorldState state) {
    final activePlatforms = state.platforms.where((p) => p.active).toList();
    if (activePlatforms.isEmpty) return;

    final monthLabel = '${state.calendar.current.monthName} ${state.calendar.year}';
    final day = state.calendar.dayIndex;

    // Precompute average catalog appeal per platform
    final appeals = <int, double>{};
    final origStrengths = <int, double>{};
    for (final p in activePlatforms) {
      final cat = RightsSystem.activeCatalogForPlatform(state, p.id);
      if (cat.isEmpty) {
        appeals[p.id] = 15.0;
        origStrengths[p.id] = 10.0;
      } else {
        final avgQ = cat.fold(0.0, (s, t) => s + t.quality) / cat.length;
        final sizeFactor = (cat.length / 22.0).clamp(0.25, 1.25);
        appeals[p.id] = SimMath.clamp(avgQ * sizeFactor * (0.65 + p.catalogFreshness * 0.35), 10, 98);
        final origs = cat.where((t) => t.isOriginal).toList();
        origStrengths[p.id] = origs.isEmpty
            ? 12.0
            : SimMath.clamp(
                (origs.fold(0.0, (s, t) => s + t.quality) / origs.length) *
                    (origs.length / 8.0).clamp(0.35, 1.15),
                12,
                99,
              );
      }
    }

    for (final p in activePlatforms) {
      final comp = state.companyById(p.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;

      final hasFast = p.plans.any((pl) => pl.active && pl.type == SubscriptionPlanType.fast);
      final hasAvod = p.plans.any((pl) => pl.active && pl.type == SubscriptionPlanType.adSupported);
      final avgAdLoad = p.plans.where((pl) => pl.active && pl.type.hasAds).isEmpty
          ? 0.0
          : p.plans.where((pl) => pl.active && pl.type.hasAds).fold(0.0, (s, pl) => s + pl.adLoadMinutesPerHour) /
              p.plans.where((pl) => pl.active && pl.type.hasAds).length;

      final activeMarkets = p.territories.values.where((t) => t.launched).toList();
      final totalLaunchedCount = activeMarkets.isEmpty ? 1 : activeMarkets.length;
      final baseUsdPrice = p.weightedAvgPaidPriceUsd <= 0 ? 9.99 : p.weightedAvgPaidPriceUsd;

      var totalSubRevM = 0.0;
      var totalAdRevM = 0.0;
      var totalAdImpM = 0.0;
      var totalWatchHrsM = 0.0;
      var totalGrossAddsM = 0.0;
      var totalNetAddsM = 0.0;
      var churnWeightedSum = 0.0;
      var compWeightedSum = 0.0;
      var totalSubsPrev = 0.0;
      var totalAddressableM = 0.0;
      final reasons = <String>{};

      final pendingBoostPoolM = p.pendingSubscribersBoostM;
      p.pendingSubscribersBoostM = 0.0;
      final launchedAddrSum = activeMarkets.fold(0.0, (s, tm) {
        final md = MarketsData.byId(tm.marketId);
        final dm = AudienceCohortSystem.marketState(state, tm.marketId);
        return s + md.householdsMillions * dm.populationMult * dm.streamingAdoption;
      });

      for (final t in activeMarkets) {
        final mDef = MarketsData.byId(t.marketId);
        final dm = AudienceCohortSystem.marketState(state, t.marketId);
        final dynamicCapHH = mDef.householdsMillions * dm.populationMult * dm.streamingAdoption;
        final boostHere = launchedAddrSum > 0.01 ? pendingBoostPoolM * (dynamicCapHH / launchedAddrSum) : 0.0;
        totalAddressableM += dynamicCapHH;
        final rivalPaidSum = activePlatforms
            .where((o) => o.id != p.id)
            .fold(0.0, (s, o) => s + (o.territories[t.marketId]?.paidSubscribersM ?? 0.0));
        final rivalFreeSum = activePlatforms
            .where((o) => o.id != p.id)
            .fold(0.0, (s, o) => s + (o.territories[t.marketId]?.freeUsersM ?? 0.0));
        final rivalsHere = activePlatforms.where((o) => o.id != p.id).toList();
        final rivalAvgAppeal = rivalsHere.isEmpty
            ? 45.0
            : rivalsHere.fold(0.0, (s, o) => s + (appeals[o.id] ?? 45.0)) / rivalsHere.length;
        final rivalAvgPrice = rivalsHere.isEmpty
            ? 9.99
            : rivalsHere.fold(0.0, (s, o) => s + (o.weightedAvgPaidPriceUsd * (o.territories[t.marketId]?.priceIndex ?? 1.0))) /
                rivalsHere.length;

        final effPrice = SimMath.round2(baseUsdPrice * t.priceIndex);
        final res = OttRules.computeMonthlyMarket(OttMarketTickInput(
          addressableHouseholdsM: dynamicCapHH,
          currentPaidSubsM: t.paidSubscribersM,
          currentFreeUsersM: t.freeUsersM,
          totalRivalPaidSubsM: rivalPaidSum,
          totalRivalFreeUsersM: rivalFreeSum,
          catalogAppeal: appeals[p.id] ?? 30.0,
          originalsStrength: origStrengths[p.id] ?? 20.0,
          catalogFreshness: p.catalogFreshness,
          effectivePriceUsd: effPrice,
          affordabilityIndex: mDef.affordabilityIndex * dm.incomeMult.clamp(0.8, 1.4),
          hasFreeAdTier: hasFast,
          hasAdSupportedPaidTier: hasAvod,
          avgAdLoadMinPerHr: avgAdLoad,
          adCpmUsd: mDef.adCpmUsd,
          marketingBudgetM: t.marketingBudgetMonthlyM + p.monthlyMarketingBudgetM / totalLaunchedCount,
          localizationScore: t.localizationScore,
          satisfaction: p.satisfaction,
          reliability: p.reliability,
          techLevel: p.techLevel,
          rivalAvgAppeal: rivalAvgAppeal,
          rivalAvgPriceUsd: rivalAvgPrice,
          crackdownActive: p.sharingCrackdownActive,
          householdSharingRate: p.householdSharingRate,
          eventSubBoostM: boostHere,
        ));

        // Apply post-finale cancellation spike from ended flagship series
        final finaleExtraChurnM = (res.nextPaidSubsM * p.subscriberCohorts.postFinaleChurnBoost).clamp(0.0, res.nextPaidSubsM * 0.14);
        final adjPaidSubsM = (res.nextPaidSubsM - finaleExtraChurnM).clamp(0.0, res.nextPaidSubsM);
        final adjChurnedM = SimMath.round4(res.churnedM + finaleExtraChurnM);

        totalSubsPrev += t.paidSubscribersM;
        t.paidSubscribersM = SimMath.round4(adjPaidSubsM);
        t.freeUsersM = res.nextFreeUsersM;
        t.monthlyGrossAddsM = res.grossAddsM;
        t.monthlyReturningM = res.returningAddsM;
        t.monthlyChurnM = adjChurnedM;
        t.monthlyUpgradesM = res.upgradesM;
        t.monthlyDowngradesM = res.downgradesM;
        t.marketShare = dynamicCapHH > 0 ? SimMath.round4((adjPaidSubsM / dynamicCapHH).clamp(0.0, 1.0)) : res.marketShare;
        t.monthlyWatchHoursM = res.watchHoursM;
        t.monthlyAdRevenueM = res.adRevenueM;
        t.monthlySubRevenueM = res.subRevenueM;

        totalSubRevM += res.subRevenueM;
        totalAdRevM += res.adRevenueM;
        totalAdImpM += res.adImpressionsM;
        totalWatchHrsM += res.watchHoursM;
        totalGrossAddsM += res.grossAddsM;
        totalNetAddsM += t.monthlyNetAddsM;
        churnWeightedSum += (res.churnRateMonthly + p.subscriberCohorts.postFinaleChurnBoost) * adjPaidSubsM;
        compWeightedSum += res.completionRate * (adjPaidSubsM + 0.01);
        reasons.addAll(res.drivers.take(2));
      }

      // v67: Dynamic 8-segment customer-choice plan distribution (replaces fixed weights!).
      final newTotalPaid = p.totalPaidSubscribersM;
      StreamingEmpireSystem.distributePlansByChoice(state, p, newTotalPaid);

      // v63/v68: Real ledger-backed streaming P&L — ZERO mystery contentReplenishM deduction!
      final mKey = '${p.id}_d$day';
      final sponsorshipRevM = StreamingEmpireSystem.settleSponsorships(state, p, mKey);
      final transactionalRevM = StreamingEmpireSystem.settleTransactionalRevenue(state, p, mKey);
      final grossRevM = totalSubRevM + totalAdRevM + sponsorshipRevM + transactionalRevM;
      // Transparent itemized streaming OpEx (CDN/DRM bandwidth, payment/guild
      // residuals, customer support, tech & marketing — NO mystery 44% deduction).
      final bandwidthCostM = SimMath.round2(totalWatchHrsM * 0.032 * p.maxQuality.bandwidthMult);
      final billingResidualsSupportM = SimMath.round2(
        totalSubRevM * 0.22 + newTotalPaid * 1.95 + p.totalFreeUsersM * 0.26,
      );
      final techCostM = SimMath.round2(p.monthlyTechInvestmentM + newTotalPaid * 0.36);
      final territoryMktSum = activeMarkets.fold(0.0, (s, tm) => s + tm.marketingBudgetMonthlyM);
      final mktCostM = SimMath.round2(p.monthlyMarketingBudgetM + territoryMktSum + grossRevM * 0.09);
      final opsCostM = SimMath.round2(1.25 + billingResidualsSupportM);

      if (totalSubRevM > 0) {
        comp.ledger.earn(TxCategory.ottSubscriptions, totalSubRevM, idempotencyKey: 'ott_sub_$mKey');
      }
      if (totalAdRevM > 0) {
        comp.ledger.earn(TxCategory.ottAds, totalAdRevM, idempotencyKey: 'ott_ad_$mKey');
      }
      comp.ledger.spend(TxCategory.ottBandwidth, bandwidthCostM, idempotencyKey: 'ott_bw_$mKey');
      comp.ledger.spend(TxCategory.ottTech, techCostM, idempotencyKey: 'ott_tech_$mKey');
      comp.ledger.spend(TxCategory.ottMarketing, mktCostM, idempotencyKey: 'ott_mkt_$mKey');
      comp.ledger.spend(TxCategory.ottOperations, opsCostM, idempotencyKey: 'ott_ops_$mKey');

      final acc = StreamingEmpireSystem.recordPlatformAccounting(
        state,
        p,
        monthLabel: monthLabel,
        subRevM: totalSubRevM,
        adRevM: totalAdRevM,
        transactionalRevM: transactionalRevM,
        sponsorshipRevM: sponsorshipRevM,
        liveEventRevM: 0.0,
        bandwidthM: bandwidthCostM,
        techM: techCostM,
        marketingM: mktCostM,
        operationsM: opsCostM,
        effectiveFillRate: avgAdLoad > 0 ? 0.56 : 0.48,
        avgAdCpmUsd: activeMarkets.isEmpty
            ? 14.0
            : activeMarkets.fold(0.0, (s, tm) => s + MarketsData.byId(tm.marketId).adCpmUsd) / activeMarkets.length,
      );

      final totalRevM = grossRevM;
      final totalExpM = bandwidthCostM + techCostM + mktCostM + opsCostM + acc.amortizedContentM;
      final opProfitM = acc.accountingProfitM;

      // v64: Normalized non-double-counted monthly title attribution!
      final retainedSubsM = (newTotalPaid - totalGrossAddsM).clamp(0.0, newTotalPaid);
      StreamingEmpireSystem.reconcileMonthlyTitleAttribution(
        state,
        p,
        actualGrossAddsM: totalGrossAddsM,
        actualRetainedSubsM: retainedSubsM,
      );

      p.currentSubRevenueMonthlyM = SimMath.round2(totalSubRevM + transactionalRevM);
      p.currentAdRevenueMonthlyM = SimMath.round2(totalAdRevM + sponsorshipRevM);
      p.currentAdImpressionsMonthlyM = SimMath.round2(totalAdImpM);
      p.currentWatchHoursMonthlyM = SimMath.round2(totalWatchHrsM);
      p.currentChurnRateMonthly = newTotalPaid > 0 ? SimMath.round4(churnWeightedSum / newTotalPaid) : 0.055;
      p.currentCompletionRate = SimMath.round4(compWeightedSum / (newTotalPaid + 0.01 * totalLaunchedCount));
      final totalUsersM = newTotalPaid + p.totalFreeUsersM;
      p.currentArpuUsd = totalUsersM > 0 ? SimMath.round2(totalRevM / totalUsersM) : 0.0;
      p.currentCacUsd = OttRules.cacUsd(mktCostM, totalGrossAddsM);
      final realMargin = totalRevM > 0.01 ? SimMath.clamp(opProfitM / totalRevM, 0.12, 0.72) : 0.42;
      p.currentLtvUsd = OttRules.ltvUsd(p.currentArpuUsd, p.currentChurnRateMonthly, grossMargin: realMargin);
      p.currentMauM = SimMath.round2((newTotalPaid + p.totalFreeUsersM) * 0.88);
      p.currentOperatingProfitMonthlyM = opProfitM;
      p.currentCashBurnMonthlyM = acc.cashFlowM < 0 ? acc.cashFlowM.abs() : 0.0;
      p.globalMarketShare = totalAddressableM > 0 ? SimMath.round4(newTotalPaid / totalAddressableM) : 0.0;
      p.currentContentRoi = totalExpM > 0 ? SimMath.round2(totalRevM / totalExpM) : 1.0;
      // v63 multi-platform fix: aggregate across all active owned platforms (no overwrite!).
      comp.marketShareOtt = SimMath.round4(
        activePlatforms
            .where((o) => o.ownerCompanyId == comp.id)
            .fold(0.0, (s, o) => s + o.globalMarketShare)
            .clamp(0.0, 1.0),
      );

      final explanationList = reasons.take(3).toList();
      p.latestExplanations
        ..clear()
        ..addAll(explanationList);
      AudienceCohortSystem.updateOttCohorts(
        state,
        p,
        grossAddsM: totalGrossAddsM,
        churnedM: totalGrossAddsM - totalNetAddsM > 0 ? totalGrossAddsM - totalNetAddsM : 0,
        primaryJoinReason: explanationList.isNotEmpty ? explanationList.first : 'Balanced catalog & pricing',
        primaryChurnReason: p.currentChurnRateMonthly > 0.07 ? 'Price sensitivity or content gap' : 'Routine churn',
      );

      p.monthlyHistory.add(OttMonthlySnapshot(
        monthLabel: monthLabel,
        endDay: day,
        totalSubscribersM: p.totalSubscribersM,
        paidSubscribersM: newTotalPaid,
        mauM: p.currentMauM,
        dauM: p.currentDauM,
        grossAddsM: SimMath.round4(totalGrossAddsM),
        netAddsM: SimMath.round4(totalNetAddsM),
        churnRateMonthly: p.currentChurnRateMonthly,
        arpuUsd: p.currentArpuUsd,
        cacUsd: p.currentCacUsd,
        ltvUsd: p.currentLtvUsd,
        watchHoursM: p.currentWatchHoursMonthlyM,
        completionRate: p.currentCompletionRate,
        adImpressionsM: p.currentAdImpressionsMonthlyM,
        adRevenueM: p.currentAdRevenueMonthlyM,
        subRevenueM: p.currentSubRevenueMonthlyM,
        operatingProfitM: opProfitM,
        cashBurnM: p.currentCashBurnMonthlyM,
        globalMarketShare: p.globalMarketShare,
        contentRoi: p.currentContentRoi,
        reasons: explanationList,
      ));
      if (p.monthlyHistory.length > 36) p.monthlyHistory.removeAt(0);

      // Satisfaction drifts smoothly with freshness & reliability
      final satTarget = SimMath.clamp(
        0.48 + (appeals[p.id] ?? 40) / 220.0 + (p.reliability - 0.90) * 1.4 - (p.sharingCrackdownActive ? 0.08 : 0.0),
        0.25,
        0.96,
      );
      p.satisfaction = SimMath.round4(p.satisfaction + (satTarget - p.satisfaction) * 0.15);

      // Suppress unused local
      if (totalSubsPrev < -1) continue;
    }
  }

  static double _titleAttentionWeight(dynamic t, int today) {
    final ageDays = (today - (t.releaseDay as int)).clamp(0, 3650);
    final recency = ageDays < 14
        ? 3.2
        : (ageDays < 45 ? 1.9 : (ageDays < 180 ? 1.0 : 0.45));
    return ((t.audienceDemand as double) * 0.7 + (t.quality as double) * 0.3) * recency;
  }
}
