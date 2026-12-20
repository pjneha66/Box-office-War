/// Unified WorldSimulation orchestrator.
///
/// Advances strictly one day at a time (`advanceDay()`). `advanceWeek()`,
/// `advanceMonth()`, and `advanceDays()` simply iterate `advanceDay()`, so
/// single-day stepping and multi-month fast-forwarding always produce identical
/// deterministic results with zero duplicate payments.
library;

import 'dart:convert';
import '../core/math_utils.dart';
import '../models/enums.dart';
import '../models/world_state.dart';
import 'analytics_news_system.dart';
import 'assistant_system.dart';
import 'audience_cohort_system.dart';
import 'box_office_system.dart';
import 'charts_system.dart';
import 'cinema_ops_system.dart';
import 'content_lifecycle_system.dart';
import 'creative_studio_system.dart';
import 'finance_system.dart';
import 'franchise_system.dart';
import 'game_publishing_system.dart';
import 'game_studio_system.dart';
import 'ip_registry_system.dart';
import 'gameplay_systems.dart';
import 'marketing_campaign_system.dart';
import 'movie_system.dart';
import 'ott_system.dart';
import 'rights_system.dart';
import 'rival_ai_system.dart';
import 'series_system.dart';
import 'shared_audience_system.dart';
import 'social_platform_system.dart';
import 'social_trends_system.dart';
import 'streaming_empire_system.dart';
import 'strategic_rival_system.dart';
import 'talent_events_awards_system.dart';
import 'talent_negotiation_system.dart';
import 'universe_system.dart';
import 'windows_synergy_system.dart';
import 'world_factory.dart';

class AdvanceReport {
  const AdvanceReport({
    required this.daysAdvanced,
    required this.pausedForDecision,
    required this.gameOver,
    required this.newNewsCount,
  });

  final int daysAdvanced;
  final bool pausedForDecision;
  final bool gameOver;
  final int newNewsCount;
}

class WorldSimulation {
  WorldSimulation(this.state);

  final WorldState state;

  /// Advances the entire world by exactly one simulated day.
  bool advanceDay() {
    if (state.gameOver) return false;
    final date = state.calendar.advanceOneDay();

    // ── Daily layer ────────────────────────────────────────────────────────
    BoxOfficeSystem.launchScheduledReleases(state);
    BoxOfficeSystem.tickDaily(state);
    SeriesSystem.tickDaily(state);
    CommissionSystem.tickDaily(state);
    RightsSystem.tickDaily(state);
    RightsNegotiationSystem.tickDaily(state);
    TalentNegotiationSystem.tickDaily(state);
    MarketingCampaignSystem.tickDaily(state);
    ProgrammingCalendarSystem.tickDaily(state);
    WindowsSynergySystem.tickDaily(state);
    OttSystem.tickDaily(state);
    GameStudioSystem.tickDaily(state);
    SocialPlatformSystem.tickDaily(state);
    CreativeStudioSystem.tickDaily(state);
    SharedAudienceSystem.tickDaily(state);
    TalentAwardsEventsSystem.tickFestivalsDaily(state);
    AssistantSystem.tickDaily(state);
    _expireDecisions(state);

    // ── Weekly layer (every Sunday close) ──────────────────────────────────
    if (date.isEndOfWeek) {
      MovieSystemWeekly.tick(state);
      RivalAiSystem.tickWeekly(state);
      TalentAwardsEventsSystem.tickWeeklyTalentRecovery(state);
      TalentAwardsEventsSystem.tickExpansionsWeekly(state);
      GameStudioSystem.tickWeekly(state);
      CinemaOpsSystem.tickWeekly(state);
      FinanceSystem.tickWeekly(state);
      AssistantSystem.tickWeekly(state);
      WorldFactory.refreshScriptMarket(state, targetCount: 10);

      // Update market share rankings for Box Office
      _refreshMarketShares();
      _closeWeeklyLedgers();
      ChartsSystem.resetPeriod(state, weekly: true);
    }

    // ── Monthly layer ──────────────────────────────────────────────────────
    if (date.isEndOfMonth) {
      AudienceCohortSystem.tickMonthly(state);
      OttSystem.tickMonthly(state);
      StreamingEmpireSystem.refreshLeaderboard(state);
      GameStudioSystem.tickMonthly(state);
      GameStudioSystem.tickMonthlyMarketing(state);
      GamePublishingSystem.tickMonthly(state);
      SocialPlatformSystem.tickMonthly(state);
      SocialTrendsSystem.tickMonthly(state);
      IpRegistrySystem.tickMonthly(state);
      FinanceSystem.tickMonthly(state);
      TalentAwardsEventsSystem.tickEconomyMonthly(state);
      TalentNegotiationSystem.tickCareerEventsMonthly(state);
      TalentAwardsEventsSystem.tickAwardsForMonth(state, date.month);
      AnalyticsNewsSystem.tickMonthlyRivalMoves(state);
      AssistantSystem.tickMonthly(state);
      AnalyticsNewsSystem.recordMonthlySnapshot(state);
      _closeMonthlyLedgers();
      _checkObjectives();
      ChartsSystem.resetPeriod(state, monthly: true);
    }

    // ── Quarterly layer (ALWAYS executes on quarter-end, even non-Sunday!) ─
    if (date.isEndOfQuarter) {
      FinanceSystem.tickQuarterly(state);
      RivalAiSystem.tickQuarterly(state);
      StrategicRivalSystem.evaluateCompetitiveResponses(state);
      _closeQuarterlyLedgers();
      _checkObjectives();
    }

    // ── Yearly layer (runs EXACTLY ONCE on Dec 31 close!) ──────────────────
    if (date.isEndOfYear) {
      _refreshMarketShares(); // Capture final partial-week box office before reset!
      TalentAwardsEventsSystem.tickYearlyTalentAging(state);
      FranchiseSystem.tickYearly(state);
      UniverseSystem.tickYearly(state);
      _closeYearlyLedgers();
      for (final c in state.companies) {
        c.ytdBoxOfficeM = 0.0;
        c.leadershipTenureYears++;
      }
      ChartsSystem.resetPeriod(state, yearly: true);
    }

    // Determinism: do NOT write wall-clock DateTime.now() during simulation ticks!
    return true;
  }

  AdvanceReport advanceDays(int days, {bool respectAutoPause = true}) {
    final startDecisions = state.openDecisions.length;
    final startNews = state.news.isEmpty ? 0 : state.news.first.id;
    var advanced = 0;
    var paused = false;

    for (var i = 0; i < days; i++) {
      if (!advanceDay()) break;
      advanced++;
      if (respectAutoPause &&
          state.autoPauseOnDecisions &&
          state.openDecisions.length > startDecisions) {
        paused = true;
        break;
      }
    }

    final newNews = state.news.where((n) => n.id > startNews).length;
    return AdvanceReport(
      daysAdvanced: advanced,
      pausedForDecision: paused,
      gameOver: state.gameOver,
      newNewsCount: newNews,
    );
  }

  AdvanceReport advanceWeek({bool respectAutoPause = true}) =>
      advanceDays(7, respectAutoPause: respectAutoPause);

  AdvanceReport advanceMonth({bool respectAutoPause = true}) {
    final cur = state.calendar.current;
    final days = cur.daysRemainingInMonth > 0 ? cur.daysRemainingInMonth : 30;
    return advanceDays(days, respectAutoPause: respectAutoPause);
  }

  void _expireDecisions(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final d in state.pendingDecisions) {
      if (!d.resolved && d.expiresDay > 0 && today > d.expiresDay) {
        final fallback = d.options.isNotEmpty ? d.options.last.id : '';
        if (fallback.isNotEmpty) {
          TalentAwardsEventsSystem.resolveDecision(state, d.id, fallback);
        } else {
          d.resolved = true;
        }
      }
    }
  }

  void _refreshMarketShares() {
    final totalYtd = state.companies.fold(0.0, (s, c) => s + c.ytdBoxOfficeM);
    if (totalYtd > 0.1) {
      for (final c in state.companies) {
        c.marketShareBo = SimMath.round4(c.ytdBoxOfficeM / totalYtd);
      }
    }
  }

  void _closeWeeklyLedgers() {
    final lbl = 'Y${state.calendar.year} W${state.calendar.current.weekOfYear}';
    final d = state.calendar.dayIndex;
    for (final c in state.companies) {
      if (!c.isActive) continue;
      c.ledger.closeWeek(lbl, d);
    }
  }

  void _closeMonthlyLedgers() {
    final lbl = '${state.calendar.current.monthName} ${state.calendar.year}';
    final d = state.calendar.dayIndex;
    for (final c in state.companies) {
      if (!c.isActive) continue;
      c.ledger.closeMonth(lbl, d);
    }
  }

  void _closeQuarterlyLedgers() {
    final lbl = 'Q${state.calendar.current.quarter} ${state.calendar.year}';
    final d = state.calendar.dayIndex;
    for (final c in state.companies) {
      if (!c.isActive) continue;
      c.ledger.closeQuarter(lbl, d);
    }
  }

  void _closeYearlyLedgers() {
    final lbl = '${state.calendar.year}';
    final d = state.calendar.dayIndex;
    for (final c in state.companies) {
      if (!c.isActive) continue;
      c.ledger.closeYear(lbl, d);
    }
  }

  void _checkObjectives() {
    if (state.sandboxMode || state.objectiveComplete) return;
    final p = state.playerCompany;
    final plat = state.playerPrimaryPlatform;
    final done = switch (state.origin) {
      CareerOrigin.indieProducer => p.reputation >= 55 || state.movies.where((m) => m.ownerCompanyId == p.id && m.netProfitM > 0).length >= 3,
      CareerOrigin.establishedStudio => p.marketShareBo >= 0.25 && p.reputation >= 60,
      CareerOrigin.indieOttStartup => plat != null && plat.totalPaidSubscribersM >= 10.0 && plat.currentOperatingProfitMonthlyM > 0,
      CareerOrigin.establishedStreamer => plat != null && plat.territories.values.where((t) => t.marketShare >= 0.25).length >= 4 && plat.currentChurnRateMonthly < 0.045,
      CareerOrigin.cinemaDistributor => p.ownedCinemaScreens >= 3500,
      CareerOrigin.conglomerate => plat != null && p.equity.marketCapM >= 4000,
      CareerOrigin.sandbox => false,
    };
    if (done) {
      state.objectiveComplete = true;
      state.emitNews(
        category: NewsCategory.awards,
        headline: 'Career Objective Achieved!',
        detail: '${p.name} fulfilled the ${state.origin.label} milestone.',
        sourceEntityType: 'company',
        sourceEntityId: p.id,
        priority: 'important',
      );
    }
  }
}

/// Thin helper shim so `world_simulation.dart` delegates cleanly to `MovieSystem`.
class MovieSystemWeekly {
  MovieSystemWeekly._();
  static void tick(WorldState state) {
    MovieSystem.tickWeekly(state);
  }
}

/// Top-level Isolate-safe entry point for fast-forwarding large day counts off
/// the Flutter UI thread (`Isolate.run(() => simulateDaysFromJson(...))`).
({String json, int daysAdvanced, bool pausedForDecision, bool gameOver, int newNewsCount})
    simulateDaysFromJson(String stateJson, int days, {bool respectAutoPause = true}) {
  final raw = jsonDecode(stateJson) as Map<String, dynamic>;
  final state = WorldState.fromJson(raw);
  final sim = WorldSimulation(state);
  final rep = sim.advanceDays(days, respectAutoPause: respectAutoPause);
  return (
    json: jsonEncode(state.toJson()),
    daysAdvanced: rep.daysAdvanced,
    pausedForDecision: rep.pausedForDecision,
    gameOver: rep.gameOver,
    newNewsCount: rep.newNewsCount,
  );
}
