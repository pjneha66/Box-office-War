/// Constructs a complete, balanced, living entertainment industry world for
/// any of the 7 career origins, configurable start year, region, and seed.
library;

import '../core/calendar.dart';
import '../core/ids.dart';
import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/rng.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../data/name_pools.dart';
import '../data/world_seed.dart';
import '../models/company.dart';
import '../models/enums.dart';
import '../models/events_awards.dart';
import '../models/finance.dart';
import '../models/franchise.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/talent.dart';
import '../models/world_state.dart';

class WorldFactory {
  WorldFactory._();

  static WorldState createWorld({
    required String companyName,
    CareerOrigin origin = CareerOrigin.indieProducer,
    DifficultyLevel difficulty = DifficultyLevel.normal,
    int startYear = 2025,
    String primaryMarketId = 'us_ca',
    String seed = 'BOW50',
    double? customCashM,
    double? customDebtM,
    double? customRep,
    String ottPlatformName = '',
  }) {
    final rng = SeededRng.fromSeedString(seed);
    final ids = IdGenerator(startAt: 1000);
    final calendar = GameCalendar(startYear: startYear.clamp(1980, 2100), dayIndex: 1);
    final oDef = ContentData.originDef(origin);
    final cleanName = companyName.trim().isEmpty ? 'Horizon Pictures' : companyName.trim();
    final market = MarketsData.byId(primaryMarketId);

    // Genre trends initialized deterministically
    final genreTrends = <String, double>{};
    for (final g in ContentData.genres) {
      genreTrends[g.id] = SimMath.round2(0.88 + rng.nextDouble() * 0.24);
    }

    final state = WorldState(
      calendar: calendar,
      rng: rng,
      ids: ids,
      origin: origin,
      difficulty: difficulty,
      primaryMarketId: market.id,
      economy: MacroEconomyState(
        gdpGrowth: 0.025,
        inflationIndex: 1.0,
        baseInterestRate: 0.055,
        globalPiracy: market.piracyBaseline,
        genreTrends: genreTrends,
      ),
      playerCompanyId: 'player',
      sandboxMode: oDef.isSandbox,
    );

    // 1. Player Company
    final startCash = customCashM ?? oDef.startingCash;
    final startDebt = customDebtM ?? oDef.startingDebt;
    final startRep = customRep ?? oDef.startingRep;
    final player = CompanyEntity(
      id: 'player',
      name: cleanName,
      kind: switch (origin) {
        CareerOrigin.indieOttStartup || CareerOrigin.establishedStreamer => CompanyKind.streamer,
        CareerOrigin.cinemaDistributor => CompanyKind.distributor,
        CareerOrigin.conglomerate => CompanyKind.conglomerate,
        _ => CompanyKind.studio,
      },
      strategy: origin == CareerOrigin.indieOttStartup || origin == CareerOrigin.establishedStreamer
          ? RivalStrategy.premiumOtt
          : RivalStrategy.blockbuster,
      homeMarketId: market.id,
      isPlayer: true,
      ledger: CompanyLedger(initialCash: startCash),
      reputation: startRep,
      aggression: 0.7,
      weeklyOverheadM: oDef.weeklyOverhead,
      ownedCinemaScreens: oDef.startsWithCinemaScreens,
      fixedAssetValueM: origin == CareerOrigin.conglomerate
          ? 240
          : (origin == CareerOrigin.establishedStudio ? 120 : 25),
      leadershipName: 'You (CEO)',
      languages: market.languages.take(3).toList(),
    );
    if (startDebt > 0) {
      player.loans.add(LoanRecord(
        id: ids.next(),
        lenderName: 'Meridian Media Bank',
        principalM: startDebt,
        balanceM: startDebt,
        annualRate: 0.068,
        startDay: 1,
        maturityDay: 1 + 365 * 5,
      ));
    }
    state.registerCompany(player);

    // 2. Cinema chains
    for (final ch in WorldSeedData.cinemaChains) {
      state.cinemaChains.add(CinemaChainEntity(
        id: ch.id,
        name: ch.name,
        marketId: ch.marketId,
        screens: ch.screens,
        plfScreens: ch.plfScreens,
        studioShare: ch.defaultStudioShare,
        valuationM: ch.valuationM,
      ));
    }

    // 3. Player initial OTT platform & catalog if origin starts with one
    if (oDef.startsWithOtt) {
      final pName = ottPlatformName.trim().isEmpty ? '$cleanName+' : ottPlatformName.trim();
      final brand = origin == CareerOrigin.indieOttStartup ? 'prestige' : 'mass_market';
      final plat = buildDefaultPlatform(
        id: ids.next(),
        ownerCompanyId: player.id,
        name: pName,
        brandIdentity: brand,
        primaryMarketId: market.id,
        initialPaidSubsM: oDef.initialOttSubsM,
        launchedDay: 1,
      );
      state.registerPlatform(plat);
      seedCatalogTitles(
        state: state,
        ownerCompanyId: player.id,
        platformId: plat.id,
        count: oDef.initialCatalogCount,
        primaryMarketId: market.id,
        languages: player.languages,
      );
    } else if (oDef.initialCatalogCount > 0) {
      seedCatalogTitles(
        state: state,
        ownerCompanyId: player.id,
        platformId: 0,
        count: oDef.initialCatalogCount,
        primaryMarketId: market.id,
        languages: player.languages,
      );
    }

    // 4. Rival companies & streaming platforms (full living industry!)
    for (final rc in WorldSeedData.companies) {
      final comp = CompanyEntity(
        id: rc.id,
        name: rc.name,
        kind: rc.kind,
        strategy: rc.strategy,
        homeMarketId: rc.homeMarketId,
        isPlayer: false,
        ledger: CompanyLedger(initialCash: rc.cashM),
        reputation: rc.rep,
        aggression: rc.aggression,
        weeklyOverheadM: rc.overheadWeeklyM,
        ownedCinemaScreens: rc.cinemaScreens,
        fixedAssetValueM: rc.cashM * 0.65,
        leadershipName: '${rng.pick(NamePools.firstNames)} ${rng.pick(NamePools.lastNames)}',
        languages: List.of(rc.languages),
      );
      if (rc.debtM > 0) {
        comp.loans.add(LoanRecord(
          id: ids.next(),
          lenderName: 'Meridian Media Bank',
          principalM: rc.debtM,
          balanceM: rc.debtM,
          annualRate: 0.064,
          startDay: 1,
          maturityDay: 1 + 365 * 5,
        ));
      }
      state.registerCompany(comp);

      if (rc.hasOtt) {
        final brand = switch (rc.strategy) {
          RivalStrategy.adOtt => 'mass_market',
          RivalStrategy.sportsOtt => 'sports',
          RivalStrategy.family => 'family',
          _ => 'prestige',
        };
        final plat = buildDefaultPlatform(
          id: ids.next(),
          ownerCompanyId: comp.id,
          name: rc.ottPlatformName,
          brandIdentity: brand,
          primaryMarketId: rc.homeMarketId,
          initialPaidSubsM: rc.initialSubsM,
          launchedDay: 1,
          extraMarkets: rc.homeMarketId == 'us_ca'
              ? const ['uk', 'europe', 'india', 'latam', 'australia', 'se_asia']
              : const ['us_ca', 'uk', 'europe', 'se_asia'],
        );
        state.registerPlatform(plat);
        seedCatalogTitles(
          state: state,
          ownerCompanyId: comp.id,
          platformId: plat.id,
          count: 14,
          primaryMarketId: rc.homeMarketId,
          languages: rc.languages,
        );
      } else if (rc.kind == CompanyKind.studio || rc.kind == CompanyKind.indieProd) {
        seedCatalogTitles(
          state: state,
          ownerCompanyId: comp.id,
          platformId: 0,
          count: 8,
          primaryMarketId: rc.homeMarketId,
          languages: rc.languages,
        );
      }
    }

    // 5. Seed talent roster across all 12 roles
    seedTalentRoster(state);

    // 6. Seed franchise for Established Studio / Conglomerate
    if (origin == CareerOrigin.establishedStudio || origin == CareerOrigin.conglomerate) {
      state.registerFranchise(FranchiseEntity(
        id: ids.next(),
        name: 'The Meridian Saga',
        ownerCompanyId: player.id,
        primaryGenreId: 'scifi',
        isSharedUniverse: origin == CareerOrigin.conglomerate,
        fanbaseScore: 68,
        continuityScore: 84,
        fatigue: 0.12,
        commercialValueM: 145,
        lastReleaseDay: 1,
        entriesCount: 2,
        totalGrossM: 420,
      ));
    }

    // 7. Refresh script marketplace
    refreshScriptMarket(state, targetCount: 10);

    // 8. Opening industry news linked to player entity
    state.emitNews(
      category: NewsCategory.upcomingRelease,
      headline: '$cleanName launches operations',
      detail: 'Origin: ${oDef.origin.label}. Objective: ${oDef.objectiveTitle} — ${oDef.objectiveDesc}',
      sourceEntityType: 'company',
      sourceEntityId: player.id,
      priority: 'important',
    );

    return state;
  }

  /// Creates a balanced multi-tier OTT platform with realistic pricing.
  static OttPlatform buildDefaultPlatform({
    required int id,
    required String ownerCompanyId,
    required String name,
    required String brandIdentity,
    required String primaryMarketId,
    required double initialPaidSubsM,
    required int launchedDay,
    List<String> extraMarkets = const [],
  }) {
    final isAdFocused = brandIdentity == 'mass_market';
    final plans = <SubscriptionPlan>[
      SubscriptionPlan(type: SubscriptionPlanType.fast, active: isAdFocused, monthlyPriceUsd: 0.0, adLoadMinutesPerHour: 8.0, maxQuality: StreamingQuality.hd, maxStreams: 1),
      SubscriptionPlan(type: SubscriptionPlanType.adSupported, active: true, monthlyPriceUsd: 5.99, adLoadMinutesPerHour: 4.0, maxQuality: StreamingQuality.hd, maxStreams: 2, subscribersM: initialPaidSubsM * 0.30),
      SubscriptionPlan(type: SubscriptionPlanType.mobileOnly, active: true, monthlyPriceUsd: 3.99, adLoadMinutesPerHour: 2.0, maxQuality: StreamingQuality.sd, maxStreams: 1, subscribersM: initialPaidSubsM * 0.15),
      SubscriptionPlan(type: SubscriptionPlanType.basic, active: false, monthlyPriceUsd: 8.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.hd, maxStreams: 1),
      SubscriptionPlan(type: SubscriptionPlanType.standard, active: true, monthlyPriceUsd: 12.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.hd, maxStreams: 2, subscribersM: initialPaidSubsM * 0.35),
      SubscriptionPlan(type: SubscriptionPlanType.premium, active: true, monthlyPriceUsd: 18.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.uhd, maxStreams: 4, subscribersM: initialPaidSubsM * 0.14),
      SubscriptionPlan(type: SubscriptionPlanType.family, active: false, monthlyPriceUsd: 21.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.uhd, maxStreams: 6),
      SubscriptionPlan(type: SubscriptionPlanType.annual, active: true, monthlyPriceUsd: 10.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.uhd, maxStreams: 3, subscribersM: initialPaidSubsM * 0.06),
      SubscriptionPlan(type: SubscriptionPlanType.bundle, active: false, monthlyPriceUsd: 15.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.hd, maxStreams: 3),
      SubscriptionPlan(type: SubscriptionPlanType.ppv, active: false, monthlyPriceUsd: 19.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.uhd, maxStreams: 1),
      SubscriptionPlan(type: SubscriptionPlanType.tvod, active: true, monthlyPriceUsd: 4.99, adLoadMinutesPerHour: 0.0, maxQuality: StreamingQuality.uhd, maxStreams: 1),
    ];

    final territories = <String, OttTerritoryState>{};
    final allTarget = <String>{primaryMarketId, ...extraMarkets}.toList();
    final primaryWeight = allTarget.length == 1 ? 1.0 : 0.48;
    final restWeight = allTarget.length <= 1 ? 0.0 : (1.0 - primaryWeight) / (allTarget.length - 1);

    for (final m in MarketsData.markets) {
      final isLaunched = allTarget.contains(m.id);
      final isPrimary = m.id == primaryMarketId;
      final subs = isLaunched
          ? SimMath.round4(initialPaidSubsM * (isPrimary ? primaryWeight : restWeight))
          : 0.0;
      territories[m.id] = OttTerritoryState(
        marketId: m.id,
        launched: isLaunched,
        priceIndex: SimMath.clamp(m.affordabilityIndex, 0.22, 1.15),
        localizationScore: isPrimary ? 0.92 : (isLaunched ? 0.62 : 0.25),
        marketingBudgetMonthlyM: isPrimary ? 2.4 : (isLaunched ? 0.8 : 0.0),
        paidSubscribersM: subs,
        freeUsersM: (isLaunched && isAdFocused) ? SimMath.round4(subs * 0.85) : 0.0,
      );
    }

    return OttPlatform(
      id: id,
      ownerCompanyId: ownerCompanyId,
      name: name,
      brandIdentity: brandIdentity,
      launchedDay: launchedDay,
      techLevel: initialPaidSubsM >= 20 ? 5 : (initialPaidSubsM >= 5 ? 3 : 2),
      monthlyMarketingBudgetM: initialPaidSubsM >= 20 ? 9.0 : (initialPaidSubsM >= 5 ? 3.5 : 1.5),
      monthlyTechInvestmentM: initialPaidSubsM >= 20 ? 3.5 : (initialPaidSubsM >= 5 ? 1.4 : 0.6),
      plans: plans,
      territories: territories,
    );
  }

  /// Generates fictional catalog titles (movies, series, docs, anime, etc.)
  /// with proper ownership and optional exclusive license attached to [platformId].
  static void seedCatalogTitles({
    required WorldState state,
    required String ownerCompanyId,
    required int platformId,
    required int count,
    required String primaryMarketId,
    required List<String> languages,
  }) {
    final rng = state.rng;
    final types = [
      ContentType.movie,
      ContentType.movie,
      ContentType.webSeries,
      ContentType.tvShow,
      ContentType.documentary,
      ContentType.animation,
      ContentType.anime,
      ContentType.standup,
    ];
    for (var i = 0; i < count; i++) {
      final genre = rng.pick(ContentData.genres);
      final cType = rng.pick(types);
      final quality = SimMath.round1(52 + rng.nextDouble() * 38);
      final titleText = '${rng.pick(NamePools.rivalMoviePrefixes)} ${rng.pick(NamePools.rivalMovieNouns)}';
      final t = ContentTitle(
        id: state.ids.next(),
        title: titleText,
        contentType: cType,
        ownerCompanyId: ownerCompanyId,
        productionCompanyId: ownerCompanyId,
        releaseDay: -rng.rangeInt(30, 900),
        genreId: genre.id,
        language: languages.isEmpty ? 'English' : rng.pick(languages),
        availableTerritories: const ['ALL'],
        quality: quality,
        audienceDemand: SimMath.round1(35 + quality * 0.52 + rng.nextDouble() * 14),
        catalogValueM: SimMath.round2(2.0 + quality * 0.14 + rng.nextDouble() * 8.0),
        isOriginal: i % 3 == 0,
        runtimeHours: cType == ContentType.webSeries || cType == ContentType.tvShow ? 7.5 : 1.9,
      );
      state.registerTitle(t);
      if (platformId > 0) {
        state.contracts.add(LicenseContract(
          id: state.ids.next(),
          titleId: t.id,
          licensorCompanyId: ownerCompanyId,
          licenseePlatformId: platformId,
          licenseeCompanyId: ownerCompanyId,
          scope: t.isOriginal ? RightsScope.permanentOwnership : RightsScope.exclusiveWorldwide,
          territories: const ['ALL'],
          startDay: 1,
          expiryDay: t.isOriginal ? 0 : rng.rangeInt(180, 730),
          feeUpfrontM: 0.0,
          autoRenew: false,
        ));
      }
    }
  }

  static void seedTalentRoster(WorldState state) {
    const counts = {
      TalentRole.leadActor: 18,
      TalentRole.supportingActor: 14,
      TalentRole.director: 10,
      TalentRole.writer: 10,
      TalentRole.producer: 8,
      TalentRole.showrunner: 6,
      TalentRole.cinematographer: 5,
      TalentRole.editor: 5,
      TalentRole.composer: 5,
      TalentRole.productionDesigner: 4,
      TalentRole.vfxSupervisor: 4,
      TalentRole.stuntTeam: 4,
    };
    counts.forEach((role, count) {
      for (var i = 0; i < count; i++) {
        state.registerTalent(generateTalent(state, role, isStar: i < 3));
      }
    });
  }

  static TalentMember generateTalent(WorldState state, TalentRole role, {bool isStar = false}) {
    final rng = state.rng;
    final customNames = state.customDatabase['talentNames'];
    final name = (customNames != null && customNames.isNotEmpty && rng.chance(0.4))
        ? rng.pick(customNames)
        : '${rng.pick(NamePools.firstNames)} ${rng.pick(NamePools.lastNames)}';
    final market = rng.pick(MarketsData.markets);
    final lang = market.languages.isNotEmpty ? rng.pick(market.languages) : 'English';
    final skill = SimMath.round1(SimMath.clamp(
      (isStar ? 70 : 48) + rng.nextDouble() * (isStar ? 24 : 36),
      28,
      96,
    ));
    final starPower = role.isActor
        ? SimMath.round2((isStar ? 4.8 : 1.1) + rng.nextDouble() * (isStar ? 4.2 : 3.2))
        : (role == TalentRole.director || role == TalentRole.showrunner
            ? SimMath.round2(0.8 + rng.nextDouble() * (isStar ? 3.5 : 1.8))
            : SimMath.round2(0.3 + rng.nextDouble() * 0.9));
    final salary = SimMath.round2(
      role == TalentRole.leadActor
          ? (1.2 + starPower * 2.1 + skill * 0.04)
          : role == TalentRole.director || role == TalentRole.showrunner
              ? (1.4 + skill * 0.055 + starPower * 0.9)
              : (0.4 + skill * 0.025),
    );
    final fit = <String, double>{};
    for (var i = 0; i < 3; i++) {
      fit[rng.pick(ContentData.genres).id] = SimMath.round2(1.12 + rng.nextDouble() * 0.22);
    }
    final assignedAgency = market.id == 'india'
        ? 'kestrel_mgmt'
        : rng.pick(const ['crest_talent', 'marlowe_agency']);
    return TalentMember(
      id: state.ids.next(),
      name: name,
      role: role,
      age: rng.rangeInt(21, role == TalentRole.director || role == TalentRole.producer ? 64 : 52),
      skill: skill,
      popularity: SimMath.round1((isStar ? 68 : 28) + rng.nextDouble() * 28),
      starPower: starPower,
      reputation: SimMath.round1((isStar ? 65 : 38) + rng.nextDouble() * 28),
      salaryM: salary,
      homeMarketId: market.id,
      language: lang,
      agencyId: assignedAgency,
      genreCompatibility: fit,
    );
  }

  static void refreshScriptMarket(WorldState state, {int targetCount = 10}) {
    final rng = state.rng;
    state.scriptMarket.removeWhere((s) => !s.ownedByPlayer && s.expiresDay < state.calendar.dayIndex);
    while (state.scriptMarket.length < targetCount) {
      final genre = rng.pick(ContentData.genres);
      final scale = rng.pickWeighted(
        MovieScale.values,
        const [0.18, 0.30, 0.32, 0.13, 0.07],
      );
      final src = rng.pick(const [
        OriginSourceType.purchasedScript,
        OriginSourceType.acquiredIp,
        OriginSourceType.bookAdaptation,
        OriginSourceType.comicAdaptation,
        OriginSourceType.remake,
      ]);
      final sDef = ContentData.scaleDef(scale);
      final q = SimMath.round1(SimMath.clamp(46 + rng.nextDouble() * 46, 36, 95));
      final cost = SimMath.round2(sDef.devCost * (0.65 + (q / 100.0) * 0.9) + (src == OriginSourceType.comicAdaptation ? 2.5 : 0.0));
      final customTitles = state.customDatabase['movieTitles'];
      final title = (customTitles != null && customTitles.isNotEmpty && rng.chance(0.4))
          ? rng.pick(customTitles)
          : '${rng.pick(NamePools.rivalMoviePrefixes)} ${rng.pick(NamePools.rivalMovieNouns)}';
      final mDef = MarketsData.byId(state.primaryMarketId);
      final lang = mDef.languages.isNotEmpty && rng.chance(0.65)
          ? rng.pick(mDef.languages)
          : 'English';
      state.scriptMarket.add(ScreenplayOpportunity(
        id: state.ids.next(),
        title: title,
        genreId: genre.id,
        subgenre: rng.pick(genre.subgenres),
        themeId: rng.pick(ContentData.themes).id,
        scale: scale,
        sourceType: src,
        scriptQuality: q,
        rightsCostM: cost,
        language: lang,
        homeMarketId: state.primaryMarketId,
        logline: rng.pick(NamePools.loglines),
        expiresDay: state.calendar.dayIndex + rng.rangeInt(35, 95),
      ));
    }
  }
}
