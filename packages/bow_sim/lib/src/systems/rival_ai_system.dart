/// Autonomous, rule-based Rival AI operating under the exact same financial,
/// production, OTT, and bankruptcy rules as the player.
/// No LLM APIs, no fake hardcoded charts — every rival makes real business decisions!
library;

import '../core/math_utils.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../data/name_pools.dart';
import '../models/company.dart';
import '../models/enums.dart';
import '../models/world_state.dart';
import 'box_office_system.dart';
import 'finance_system.dart';
import 'ma_system.dart';
import 'marketing_system.dart';
import 'movie_system.dart';
import 'ott_system.dart';
import 'series_system.dart';

class RivalAiSystem {
  RivalAiSystem._();

  static void tickWeekly(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final comp in state.companies) {
      if (comp.isPlayer || !comp.isActive) continue;
      if (comp.kind == CompanyKind.bank ||
          comp.kind == CompanyKind.agency ||
          comp.kind == CompanyKind.adAgency) {
        continue;
      }

      // 1. Movie slate decision
      final activeMovies = state.movies
          .where((m) => m.ownerCompanyId == comp.id &&
              (m.phase == ProductionPhase.preProduction ||
                  m.phase == ProductionPhase.shooting ||
                  m.phase == ProductionPhase.postProduction))
          .length;
      final desiredSlate = comp.strategy == RivalStrategy.blockbuster ||
              comp.strategy == RivalStrategy.family
          ? 2
          : (comp.kind == CompanyKind.streamer ? 1 : 2);
      if (activeMovies < desiredSlate && comp.cashM > 45 && state.rng.chance(0.18 + comp.aggression * 0.14)) {
        _aiGreenlightMovie(state, comp);
      }

      // 2. Date ready movies & run light marketing
      for (final m in state.movies.where((x) => x.ownerCompanyId == comp.id && x.phase == ProductionPhase.ready && x.plannedReleaseDay <= 0)) {
        final targetDay = state.calendar.nextFridayOnOrAfter(today + state.rng.rangeInt(18, 49));
        if (comp.cashM > 14) {
          MarketingSystem.runCampaignAction(state, movieId: m.id, actionId: 'trailer');
          MarketingSystem.runCampaignAction(state, movieId: m.id, actionId: 'social_campaign');
        }
        final isStreamerOnly = comp.kind == CompanyKind.streamer && state.rng.chance(0.45);
        BoxOfficeSystem.scheduleRelease(
          state,
          movieId: m.id,
          releaseDay: targetDay,
          strategy: isStreamerOnly ? ReleaseStrategy.directToOtt : ReleaseStrategy.wide,
          theatricalWindowDays: isStreamerOnly ? 0 : 45,
          targetMarkets: comp.homeMarketId == 'india'
              ? const ['india', 'middle_east', 'uk', 'us_ca']
              : const ['us_ca', 'uk', 'europe', 'latam', 'australia'],
          plfEnabled: m.scale == MovieScale.tentpole || m.scale == MovieScale.event,
        );
      }

      // 3. Streaming platform management (series, pricing, expansion)
      final ownedPlats = state.platformsOwnedBy(comp.id);
      if (ownedPlats.isNotEmpty) {
        final plat = ownedPlats.first;
        final activeShows = state.series
            .where((s) => s.ownerCompanyId == comp.id && s.status == 'active')
            .length;
        if (activeShows < 2 && comp.cashM > 50 && state.rng.chance(0.10)) {
          final genre = state.rng.pick(ContentData.genres).id;
          final title = '${state.rng.pick(NamePools.seriesPrefixes)} ${state.rng.pick(NamePools.seriesNouns)}';
          SeriesSystem.greenlightSeries(
            state,
            companyId: comp.id,
            title: title,
            genreId: genre,
            format: plat.brandIdentity == 'prestige'
                ? SeriesFormat.limited
                : SeriesFormat.multiSeason,
            episodeCount: 8,
            budgetPerEpisodeM: plat.brandIdentity == 'prestige' ? 4.5 : 2.2,
            releaseStrategy: state.rng.chance(0.5)
                ? SeriesReleaseStrategy.weekly
                : SeriesReleaseStrategy.binge,
            showrunnerId: 0,
            targetPlatformId: plat.id,
          );
        }

        // Price adjustment moved to tickQuarterly() so it ALWAYS runs on quarter-end!
      }

      // 4. Autonomous financing when low on cash, or international OTT expansion when flush!
      if (comp.cashM < 25 && comp.totalDebtM < comp.creditLimitM * 0.7) {
        FinanceSystem.takeLoan(state, companyId: comp.id, amountM: 35);
      }
      if (ownedPlats.isNotEmpty && comp.cashM > 140 && state.rng.chance(0.03)) {
        final plat = ownedPlats.first;
        final unlaunched = MarketsData.markets
            .where((m) => !(plat.territories[m.id]?.launched ?? false))
            .toList();
        if (unlaunched.isNotEmpty) {
          final pick = state.rng.pick(unlaunched);
          OttSystem.launchMarket(
            state,
            platformId: plat.id,
            marketId: pick.id,
            priceIndex: pick.affordabilityIndex,
          );
        }
      }

      // 5. Autonomous rival-vs-rival M&A of distressed smaller studios
      if (comp.cashM > 320 && state.rng.chance(0.015)) {
        final targets = state.companies
            .where((x) => !x.isPlayer && x.id != comp.id && x.isActive && x.weeksInDistress >= 4 && x.kind != CompanyKind.bank)
            .toList();
        if (targets.isNotEmpty) {
          MaSystem.acquireCompany(state, buyerCompanyId: comp.id, targetCompanyId: targets.first.id);
        }
      }

      // 6. Pivot strategy & executive leadership when distressed!
      if (comp.weeksInDistress >= 3 && state.rng.chance(0.25)) {
        comp.leadershipName = '${state.rng.pick(NamePools.firstNames)} ${state.rng.pick(NamePools.lastNames)}';
        comp.leadershipTenureYears = 0;
        comp.strategyChangesCount++;
        comp.strategy = RivalStrategy.horrorSpecialist; // Pivot to leaner ROI model!
        state.emitNews(
          category: NewsCategory.financialCrisis,
          headline: '${comp.name} replaces CEO, shifts to lean slate',
          detail: 'New leader ${comp.leadershipName} pivots strategy following debt pressure.',
          sourceEntityType: 'company',
          sourceEntityId: comp.id,
        );
      }
    }
  }

  /// Always executes on exact quarter-end (even when quarter-end is NOT a Sunday!).
  static void tickQuarterly(WorldState state) {
    final playerPlats = state.platformsOwnedBy(state.playerCompanyId);
    final playerActiveSeries = state.series.where((s) => s.ownerCompanyId == state.playerCompanyId && s.status == 'active').length;

    for (final comp in state.companies) {
      if (comp.isPlayer || !comp.isActive) continue;
      final ownedPlats = state.platformsOwnedBy(comp.id);
      if (ownedPlats.isEmpty) continue;
      final plat = ownedPlats.first;
      final std = plat.plans.where((p) => p.type == SubscriptionPlanType.standard).toList();
      if (std.isEmpty) continue;

      // React to churn, dominance, AND player streaming launches (Streaming Wars!)
      final playerAggressive = playerPlats.any((pp) => pp.totalPaidSubscribersM > 8) && playerActiveSeries >= 1;
      if (plat.currentChurnRateMonthly > 0.075 || (playerAggressive && comp.aggression > 0.72 && state.rng.chance(0.45))) {
        final nextPrice = (std.first.monthlyPriceUsd - 1.0).clamp(4.99, 24.99);
        if (nextPrice < std.first.monthlyPriceUsd) {
          OttSystem.configurePlan(
            state,
            platformId: plat.id,
            planType: SubscriptionPlanType.standard,
            active: true,
            monthlyPriceUsd: nextPrice,
          );
          state.emitNews(
            category: NewsCategory.priceChange,
            headline: '${plat.name} cuts Standard plan to \$${nextPrice.toStringAsFixed(2)}',
            detail: playerAggressive
                ? 'Competitive price war move responding to rising streaming rivals.'
                : 'Retention push following elevated quarterly churn.',
            sourceEntityType: 'ott',
            sourceEntityId: '${plat.id}',
          );
        }
      } else if (plat.currentChurnRateMonthly < 0.045 && plat.totalPaidSubscribersM > 12 && state.rng.chance(0.45)) {
        OttSystem.configurePlan(
          state,
          platformId: plat.id,
          planType: SubscriptionPlanType.standard,
          active: true,
          monthlyPriceUsd: (std.first.monthlyPriceUsd + 1.0).clamp(5.99, 24.99),
        );
      }
    }
  }

  static void _aiGreenlightMovie(WorldState state, CompanyEntity comp) {
    // Pick hot trending genres where compatible with studio strategy
    final hot = state.economy.genreTrends.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final hotGenre = hot.isNotEmpty ? hot.first.key : 'action';
    final genre = switch (comp.strategy) {
      RivalStrategy.horrorSpecialist => 'horror',
      RivalStrategy.prestige => state.rng.pick(const ['drama', 'thriller', 'war']),
      RivalStrategy.family => state.rng.pick(const ['animation', 'family', 'comedy']),
      RivalStrategy.regional => state.rng.pick(const ['action', 'drama', 'musical', 'thriller']),
      _ => state.rng.chance(0.45)
          ? hotGenre
          : state.rng.pick(const ['action', 'scifi', 'fantasy', 'comedy', 'thriller']),
    };
    final scale = switch (comp.strategy) {
      RivalStrategy.horrorSpecialist => MovieScale.indie,
      RivalStrategy.prestige => MovieScale.indie,
      RivalStrategy.blockbuster => comp.cashM > 200 ? MovieScale.event : MovieScale.mid,
      _ => MovieScale.mid,
    };
    final sDef = ContentData.scaleDef(scale);
    final budget = SimMath.round2(
      (sDef.defaultBudget * (0.75 + state.rng.nextDouble() * 0.45))
          .clamp(sDef.minBudget, (comp.cashM * 0.42).clamp(sDef.minBudget, sDef.maxBudget)),
    );
    // Attach an available director and lead when affordable
    final dir = state.talent.where((t) => !t.retired && t.role == TalentRole.director && t.isAvailableOn(state.calendar.dayIndex) && t.salaryM < comp.cashM * 0.12).toList();
    final leads = state.talent.where((t) => !t.retired && t.role == TalentRole.leadActor && t.isAvailableOn(state.calendar.dayIndex) && t.salaryM < comp.cashM * 0.12).toList();
    final title = '${state.rng.pick(NamePools.rivalMoviePrefixes)} ${state.rng.pick(NamePools.rivalMovieNouns)}';
    MovieSystem.greenlightMovie(
      state,
      companyId: comp.id,
      spec: MovieCreationSpec(
        title: title,
        genreId: genre,
        scale: scale,
        budgetM: budget,
        scriptQuality: SimMath.round1(52 + state.rng.nextDouble() * 34),
        homeMarketId: comp.homeMarketId,
        language: comp.languages.isEmpty ? 'English' : comp.languages.first,
        locationId: comp.homeMarketId == 'india' ? 'mumbai' : 'atlanta',
        crewIds: dir.isNotEmpty ? {'director': state.rng.pick(dir).id} : const {},
        leadCastIds: leads.isNotEmpty ? [state.rng.pick(leads).id] : const [],
      ),
    );
  }
}
