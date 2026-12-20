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
import 'content_lifecycle_system.dart';
import 'finance_system.dart';
import 'gameplay_systems.dart';
import 'ma_system.dart';
import 'marketing_campaign_system.dart';
import 'movie_system.dart';
import 'ott_system.dart';
import 'rights_system.dart';
import 'series_system.dart';
import 'strategic_rival_system.dart';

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

      // 1. Movie slate decision (follows live RivalStrategyProfile!)
      final prof = StrategicRivalSystem.profileFor(state, comp);
      final activeMovies = state.movies
          .where((m) => m.ownerCompanyId == comp.id &&
              (m.phase == ProductionPhase.preProduction ||
                  m.phase == ProductionPhase.shooting ||
                  m.phase == ProductionPhase.postProduction))
          .length;
      final desiredSlate = prof.archetypeId == 'blockbuster' || prof.archetypeId == 'family' || prof.archetypeId == 'franchise'
          ? 2
          : (comp.kind == CompanyKind.streamer ? 1 : (prof.archetypeId == 'horror' ? 2 : 1));
      if (activeMovies < desiredSlate && comp.cashM > 45 && state.rng.chance(0.16 + prof.riskTolerance * 0.16)) {
        _aiGreenlightMovie(state, comp);
      }

      // 2. Date ready movies & run production-gated marketing (player parity!)
      for (final m in state.movies.where((x) => x.ownerCompanyId == comp.id && x.phase == ProductionPhase.ready && x.plannedReleaseDay <= 0)) {
        final targetDay = state.calendar.nextFridayOnOrAfter(today + state.rng.rangeInt(18, 49));
        if (comp.cashM > 14) {
          MarketingCampaignSystem.runGatedStage(state, movieId: m.id, stageId: 'trailer');
          MarketingCampaignSystem.runGatedStage(state, movieId: m.id, stageId: 'social_campaign');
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

        // v51.1 Lifecycle Parity: rivals genuinely commission, acquire completed titles,
        // bid in rights auctions, renew/cancel series, and schedule legitimate premieres!
        if (comp.cashM > 65 && state.rng.chance(0.06)) {
          final indies = CommissionSystem.eligibleProducers(state, comp.id)
              .where((c) => !c.isPlayer)
              .toList();
          if (indies.isNotEmpty) {
            final prod = state.rng.pick(indies);
            final g = state.rng.pick(ContentData.genres).id;
            final tName = '${state.rng.pick(NamePools.rivalMoviePrefixes)} ${state.rng.pick(NamePools.rivalMovieNouns)}';
            final cmRes = CommissionSystem.commissionMovie(
              state,
              platformId: plat.id,
              producerCompanyId: prod.id,
              title: tName,
              genreId: g,
              scale: MovieScale.indie,
              budgetM: 9.0,
              deliveryDeadlineDay: today + 150,
            );
            if (cmRes.ok && cmRes.value != null) {
              ProgrammingCalendarSystem.scheduleCommissionPremiere(
                state,
                platformId: plat.id,
                commissionId: cmRes.value!.id,
                scheduledDay: today + 160,
              );
            }
          }
        }

        // Rival acquires completed third-party titles within budget (sampled every 4th week for 50yr perf!)
        if (state.calendar.weekIndex % 4 == 0 && comp.cashM > 55 && state.rng.chance(0.24)) {
          final licensable = state.titles
              .where((t) => t.isDelivered && t.ownerCompanyId != comp.id)
              .take(18)
              .where((t) => !state.contracts.any((c) => c.active && c.titleId == t.id && c.licenseePlatformId == plat.id))
              .toList();
          if (licensable.isNotEmpty) {
            final pick = state.rng.pick(licensable);
            final fee = RightsSystem.fairRightsValueM(
              titleValueM: pick.catalogValueM,
              audienceDemand: pick.audienceDemand,
              scope: RightsScope.nonExclusive,
              durationDays: 365,
            );
            if (comp.cashM > fee * 2.2) {
              final lic = RightsSystem.executeLicense(
                state: state,
                titleId: pick.id,
                licenseePlatformId: plat.id,
                scope: RightsScope.nonExclusive,
                territories: const ['ALL'],
                durationDays: 365,
                feeUpfrontM: fee,
              );
              if (lic.ok) {
                ProgrammingCalendarSystem.scheduleLicensedTitlePremiere(
                  state,
                  platformId: plat.id,
                  titleId: pick.id,
                  scheduledDay: today + state.rng.rangeInt(7, 28),
                );
              }
            }
          }
        }

        // Rival bids in open RightsAuctions when strategically aligned
        for (final auc in state.auctions.where((a) => !a.resolved && a.sellerCompanyId != comp.id)) {
          if (state.rng.chance(0.25)) {
            final high = auc.highestBid?.offerM ?? auc.reservePriceM;
            final nextOffer = SimMath.round2(high + 2.0 + state.rng.nextDouble() * 4.0);
            if (comp.cashM > nextOffer * 2.5) {
              RightsSystem.placeBid(state, auctionId: auc.id, platformId: plat.id, offerM: nextOffer);
            }
          }
        }

        // Rival renews or cancels ended series based on real renewalDemand
        for (final sr in state.series.where((s) => s.ownerCompanyId == comp.id && s.status == 'ended')) {
          final sn = sr.currentSeason;
          if (sn != null && sn.allEpisodesAired && sr.seasons.length < 4) {
            if (sn.renewalDemand >= 0.68 && comp.cashM > 35) {
              SeriesSystem.renewSeries(state, sr.id);
            } else if (sn.renewalDemand < 0.45) {
              SeriesSystem.cancelSeries(state, sr.id);
            }
          }
        }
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

      // 6. Pivot strategy & executive leadership when distressed (single source of truth!)
      if (comp.weeksInDistress >= 3 && state.rng.chance(0.25)) {
        comp.leadershipName = '${state.rng.pick(NamePools.firstNames)} ${state.rng.pick(NamePools.lastNames)}';
        comp.leadershipTenureYears = 0;
        comp.strategyChangesCount++;
        comp.strategy = RivalStrategy.horrorSpecialist; // Pivot to leaner ROI model!
        prof.archetypeId = 'horror';
        prof.genreStrengths = const ['horror', 'thriller'];
        prof.riskTolerance = 0.28;
        prof.contentBudgetPct = 0.24;
        prof.lastPivotYear = state.calendar.year;
        prof.nextYearPlan = 'Lean horror/thriller ROI slate under new CEO ${comp.leadershipName}.';
        prof.logDecision('New CEO ${comp.leadershipName} pivoted to lean horror/thriller slate.');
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
    final prof = StrategicRivalSystem.profileFor(state, comp);
    // Deterministic rule-based pick favoring archetype strengths + trending genre
    final hot = state.economy.genreTrends.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final hotGenre = hot.isNotEmpty ? hot.first.key : prof.genreStrengths.first;
    final genre = prof.genreStrengths.contains(hotGenre)
        ? hotGenre
        : prof.genreStrengths[state.calendar.weekIndex % prof.genreStrengths.length];
    final scale = switch (prof.archetypeId) {
      'horror' => MovieScale.indie,
      'prestige' => MovieScale.indie,
      'blockbuster' => comp.cashM > 220 ? MovieScale.event : MovieScale.mid,
      'franchise' => comp.cashM > 200 ? MovieScale.event : MovieScale.mid,
      _ => comp.cashM > 140 ? MovieScale.mid : MovieScale.indie,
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
