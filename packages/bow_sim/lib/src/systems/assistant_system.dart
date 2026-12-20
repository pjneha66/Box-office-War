/// v60 Autonomous Executive Assistant System.
///
/// Deterministic, fully offline management layer for every business division.
/// No network, no paid APIs, no random button presses: each assistant evaluates
/// the real simulation state, enumerates legitimate candidate actions, scores
/// them against its assigned objective and risk tolerance, enforces spending /
/// reserve / commitment limits, then executes the winner through the exact
/// same validated systems used by manual player actions.
///
/// The player remains CEO: every assistant has an independent ON/OFF toggle,
/// Manual / Advisory / Autonomous mode, explicit approval gates, and a global
/// emergency stop that halts all autonomous action while ongoing contractual
/// obligations continue to settle normally.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../core/rng.dart';
import '../data/content_data.dart';
import '../data/markets_data.dart';
import '../data/name_pools.dart';
import '../models/company.dart';
import '../models/content_lifecycle_models.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/ott.dart';
import '../models/v61_models.dart';
import '../models/v62_models.dart';
import '../models/world_state.dart';
import 'assistant_budget_engine.dart';
import 'assistant_intelligence.dart';
import 'cinema_ops_system.dart';
import 'content_lifecycle_system.dart';
import 'corporate_system.dart';
import 'era_system.dart';
import 'finance_system.dart';
import 'game_publishing_system.dart';
import 'game_studio_system.dart';
import 'gameplay_systems.dart';
import 'ma_system.dart';
import 'marketing_system.dart';
import 'movie_system.dart';
import 'ott_system.dart';
import 'rights_system.dart';
import 'rules_finance.dart';
import 'series_system.dart';
import 'social_platform_system.dart';
import 'streaming_empire_system.dart';

class ObjectiveProgress {
  const ObjectiveProgress({
    required this.label,
    required this.metricId,
    required this.currentValue,
    required this.targetValue,
    required this.unit,
    required this.progress,
    required this.deadlineDay,
    required this.onTrack,
  });

  final String label;
  final String metricId;
  final double currentValue;
  final double targetValue;
  final String unit;
  final double progress; // 0..1
  final int deadlineDay;
  final bool onTrack;
}

class _Candidate {
  _Candidate({
    required this.actionId,
    required this.category,
    required this.summary,
    required this.rationale,
    required this.payerCompanyId,
    this.costM = 0.0,
    this.commitmentM = 0.0,
    this.recurringMonthlyM = 0.0,
    this.expectedBenefitM = 0.0,
    this.risk = 0.3,
    this.targetId = '',
    this.entityKey = '',
    this.permissionKey = '',
    this.baselineMetricValue = 0.0,
    this.metricLabel = '',
    this.args = const {},
    this.reviewDays = 90,
  });

  final String actionId;
  final String category;
  final String summary;
  final String rationale;
  final String payerCompanyId;
  final double costM;
  final double commitmentM;
  final double recurringMonthlyM;
  final double expectedBenefitM;
  final double risk; // 0..1
  final String targetId;
  final String entityKey;
  final String permissionKey;
  final double baselineMetricValue;
  final String metricLabel;
  final Map<String, dynamic> args;
  final int reviewDays;
  double score = 0.0;
}

class AssistantSystem {
  AssistantSystem._();

  /// Bounded planning cadence per role (in simulated days).
  static const Map<AssistantRole, int> planCadenceDays = {
    AssistantRole.movieStudio: 7,
    AssistantRole.ott: 4,
    AssistantRole.gameStudio: 7,
    AssistantRole.social: 7,
    AssistantRole.cinema: 7,
    AssistantRole.marketing: 5,
    AssistantRole.finance: 14,
    AssistantRole.strategy: 30,
  };

  static const int maxDecisionsPerRole = 60;
  static const int maxApprovals = 14;
  static const int maxReports = 48;

  /// Restriction ids exposed to UI.
  static const List<String> restrictionIds = [
    'no_new_debt',
    'no_equity',
    'no_acquisitions',
    'protect_franchises',
    'no_sell_ip',
    'no_layoffs',
    'no_price_above_market',
    'no_gambles',
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // Public configuration API (used by UI)
  // ─────────────────────────────────────────────────────────────────────────

  static SimResult<AssistantProfile> configure(
    WorldState state,
    AssistantRole role, {
    bool? enabled,
    AssistantMode? mode,
    AssistantObjective? primaryObjective,
    AssistantObjective? secondaryObjective,
    String? targetMarketId,
    String? targetAudience,
    List<String>? preferredGenres,
    String? strategy,
    int? reviewFrequencyDays,
    double? approvalThresholdM,
    String? customTask,
    Set<String>? restrictions,
  }) {
    final p = state.empire.assistant(role);
    if (enabled != null) {
      p.enabled = enabled;
      if (enabled && p.mode == AssistantMode.manual) {
        // Turning an assistant ON never silently starts autonomous spending:
        // the player must explicitly choose Advisory or Autonomous.
        p.mode = AssistantMode.advisory;
      }
      if (enabled) state.empire.assistantEnabledOnce = true;
    }
    if (mode != null) {
      p.mode = mode;
      if (mode != AssistantMode.manual && !p.enabled) {
        p.enabled = true;
        state.empire.assistantEnabledOnce = true;
      }
    }
    if (primaryObjective != null) p.primaryObjective = primaryObjective;
    if (secondaryObjective != null) p.secondaryObjective = secondaryObjective;
    if (targetMarketId != null) p.targetMarketId = targetMarketId;
    if (targetAudience != null) p.targetAudience = targetAudience;
    if (preferredGenres != null) {
      p.preferredGenres = List.of(preferredGenres);
    }
    if (strategy != null) p.strategy = strategy;
    if (reviewFrequencyDays != null) {
      p.reviewFrequencyDays = SimMath.clampInt(reviewFrequencyDays, 1, 90);
    }
    if (approvalThresholdM != null) {
      p.approvalThresholdM = SimMath.round2(SimMath.clamp(approvalThresholdM, 0, 5000));
    }
    if (customTask != null) {
      p.customTask = customTask.trim();
    }
    if (restrictions != null) {
      p.restrictions = Set.of(restrictions);
    }
    if (p.visualSeed == 0) p.visualSeed = (role.index + 1) * 7919;
    return SimResult.success(p, 'Updated ${role.label}.');
  }

  /// Explicit OFF switch: stops new automatic decisions immediately. Existing
  /// contracts and scheduled obligations continue to settle normally.
  static void setEnabled(WorldState state, AssistantRole role, bool on) {
    configure(state, role, enabled: on);
  }

  static SimResult<AssistantProfile> updateLimits(
    WorldState state,
    AssistantRole role,
    AssistantLimits limits,
  ) {
    final p = state.empire.assistant(role);
    p.limits = AssistantLimits(
      dailyLimitM: SimMath.round2(SimMath.clamp(limits.dailyLimitM, 0, 100000)),
      weeklyLimitM: SimMath.round2(SimMath.clamp(limits.weeklyLimitM, 0, 100000)),
      monthlyLimitM: SimMath.round2(SimMath.clamp(limits.monthlyLimitM, 0, 100000)),
      annualLimitM: SimMath.round2(SimMath.clamp(limits.annualLimitM, 0, 1000000)),
      maxTransactionM: SimMath.round2(SimMath.clamp(limits.maxTransactionM, 0, 100000)),
      minCashReserveM: SimMath.round2(SimMath.clamp(limits.minCashReserveM, 0, 100000)),
      maxProjectBudgetM: SimMath.round2(SimMath.clamp(limits.maxProjectBudgetM, 0, 100000)),
      maxAuthorizedDebtM: SimMath.round2(SimMath.clamp(limits.maxAuthorizedDebtM, 0, 100000)),
      maxActiveProjects: SimMath.clampInt(limits.maxActiveProjects, 0, 20),
      riskTolerance: SimMath.clamp(limits.riskTolerance, 0, 1),
    );
    return SimResult.success(p, 'Updated ${role.label} limits.');
  }

  static SimResult<AssistantProfile> updatePolicy(
    WorldState state,
    AssistantRole role,
    AssistantApprovalPolicy policy,
  ) {
    final p = state.empire.assistant(role);
    p.policy = policy;
    return SimResult.success(p, 'Updated ${role.label} approval policy.');
  }

  /// Global emergency stop. Blocks every autonomous action immediately.
  static void setEmergencyStop(WorldState state, bool engaged) {
    state.empire.emergencyStop = engaged;
    state.emitNews(
      category: NewsCategory.financialCrisis,
      headline: engaged ? 'CEO engages assistant emergency stop' : 'CEO releases assistant emergency stop',
      detail: engaged
          ? 'All autonomous assistant decisions are halted. Existing contracts and scheduled obligations continue.'
          : 'Assistants may resume acting within their configured limits.',
      sourceEntityType: 'company',
      sourceEntityId: state.playerCompanyId,
      priority: 'important',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Custom task translation → explicit measurable goals
  // ─────────────────────────────────────────────────────────────────────────

  /// Translates a player-authored task into explicit, measurable goals.
  /// Returns the goals, or a failure when no measurable goal could be parsed.
  static SimResult<List<AssistantGoal>> setCustomTask(
    WorldState state,
    AssistantRole role,
    String text,
  ) {
    final p = state.empire.assistant(role);
    final res = translateTask(state, role, text);
    if (!res.ok) return res;
    p.customTask = text.trim();
    p.goals = List.of(res.value ?? const []);
    return SimResult.success(p.goals, 'Task translated into ${p.goals.length} measurable goal(s).');
  }

  static SimResult<List<AssistantGoal>> setPresetTask(
    WorldState state,
    AssistantRole role,
    String presetId,
  ) {
    final presets = presetsFor(role);
    Map<String, String>? found;
    for (final m in presets) {
      if (m['id'] == presetId) found = m;
    }
    if (found == null) return const SimResult.failure('Unknown preset task for this assistant.');
    return setCustomTask(state, role, found['task']!);
  }

  static List<Map<String, String>> presetsFor(AssistantRole role) => switch (role) {
        AssistantRole.gameStudio => const [
            {'id': 'profitable_mobile', 'label': 'Develop profitable mobile games', 'task': 'Grow annual game revenue by 20% and keep development spending under \$60M per year.'},
            {'id': 'premium_biennial', 'label': 'One premium game every two years', 'task': 'Develop 1 premium game every 2 years.'},
            {'id': 'movie_franchise_games', 'label': 'Adapt movie franchises into games', 'task': 'Adapt my franchises into games and build franchise value.'},
            {'id': 'multiplayer_franchise', 'label': 'Build a multiplayer franchise', 'task': 'Grow monthly active users to 5 million and build franchise value.'},
          ],
        AssistantRole.ott => const [
            {'id': 'subscribers', 'label': 'Maximize subscribers', 'task': 'Reach 50 million subscribers.'},
            {'id': 'profitable_ott', 'label': 'Build a profitable streamer', 'task': 'Maximize profit and keep annual spending under \$250M.'},
            {'id': 'global_expansion', 'label': 'Expand into 6+ markets', 'task': 'Expand into 6 markets and grow subscribers.'},
          ],
        AssistantRole.movieStudio => const [
            {'id': 'slate', 'label': 'Build a profitable annual slate', 'task': 'Maximize profit and keep development spending under \$200M per year.'},
            {'id': 'franchise', 'label': 'Build franchise value', 'task': 'Build franchise value and produce sequels.'},
          ],
        AssistantRole.social => const [
            {'id': 'ten_million', 'label': 'Reach 10 million MAU', 'task': 'Reach 10 million monthly active users.'},
            {'id': 'profitable_social', 'label': 'Become profitable in 3 years', 'task': 'Maximize profit within 3 years.'},
            {'id': 'india_first', 'label': 'Launch in India first', 'task': 'Expand into India and grow monthly active users.'},
          ],
        AssistantRole.cinema => const [
            {'id': 'screens', 'label': 'Grow the cinema circuit', 'task': 'Operate 3000 screens and maximize profit.'},
            {'id': 'efficiency', 'label': 'Improve exhibition margins', 'task': 'Reduce operating costs and maximize profit.'},
          ],
        AssistantRole.finance => const [
            {'id': 'delever', 'label': 'Pay down debt', 'task': 'Reduce debt to \$0 and maintain stable cash flow.'},
            {'id': 'reserve', 'label': 'Build a cash fortress', 'task': 'Grow cash to \$500M.'},
          ],
        AssistantRole.marketing => const [
            {'id': 'awareness', 'label': 'Maximize campaign efficiency', 'task': 'Improve brand reputation and maximize profit.'},
          ],
        AssistantRole.strategy => const [
            {'id': 'empire', 'label': 'Grow the entertainment empire', 'task': 'Increase market share and maximize profit.'},
          ],
      };

  /// Deterministic parser for supported task language. Every recognised
  /// phrasing becomes a typed metric goal; unrecognised text returns a clear
  /// failure instead of pretending to understand.
  static SimResult<List<AssistantGoal>> translateTask(
    WorldState state,
    AssistantRole role,
    String text,
  ) {
    final raw = text.trim();
    if (raw.isEmpty) return const SimResult.failure('Describe a task first.');
    final lower = raw.toLowerCase();
    final today = state.calendar.dayIndex;
    final goals = <AssistantGoal>[];
    final yearsMatch = RegExp(r'within\s+(\d+)\s+years?').firstMatch(lower);
    final years = yearsMatch != null ? int.parse(yearsMatch.group(1)!) : 3;
    final horizon = today + years * 365;
    final everyMatch = RegExp(r'(\d+)\s+premium\s+games?\s+every\s+(\d+)\s+years?').firstMatch(lower);
    if (everyMatch != null) {
      final count = int.parse(everyMatch.group(1)!);
      final period = int.parse(everyMatch.group(2)!);
      goals.add(AssistantGoal(
        metricId: 'game_shipped_period',
        targetValue: count.toDouble(),
        startValue: 0,
        deadlineDay: today + period * 365,
        label: 'Ship $count premium game(s) every $period year(s)',
      ));
    }
    final spendMatch = RegExp(r'(?:spending|spend|budget)\s+under\s+\$?([\d.]+)\s*(m|million|b|billion)?(?:\s+(?:per|a|each)\s+year)?')
        .firstMatch(lower);
    if (spendMatch != null) {
      var v = double.tryParse(spendMatch.group(1)!) ?? 0;
      final unit = spendMatch.group(2) ?? 'm';
      if (unit == 'b' || unit == 'billion') v *= 1000;
      if (v > 0) {
        final metric = role == AssistantRole.gameStudio &&
                (lower.contains('development') || lower.contains('game'))
            ? 'game_dev_spend_annual_m'
            : (role == AssistantRole.ott ? 'ott_spend_annual_m' : 'group_spend_annual_m');
        goals.add(AssistantGoal(
          metricId: metric,
          targetValue: v,
          startValue: metricValue(state, role, metric),
          deadlineDay: today + 365,
          label: 'Keep ${metric.replaceAll('_', ' ')} under \$${v.toStringAsFixed(0)}M',
        ));
      }
    }
    final pctMatch = RegExp(r'(?:grow|increase|raise|boost)[^.]*?by\s+(\d+(?:\.\d+)?)\s*%').firstMatch(lower);
    if (pctMatch != null) {
      final pct = double.tryParse(pctMatch.group(1)!) ?? 0;
      if (pct > 0) {
        final isGameRevenue = role == AssistantRole.gameStudio && lower.contains('game revenue');
        final isRevenue = lower.contains('revenue');
        final base = isGameRevenue
            ? metricValue(state, role, 'game_revenue_annual_m')
            : (isRevenue
                ? metricValue(state, role, 'group_revenue_annual_m')
                : metricValue(state, role, 'group_profit_annual_m'));
        final metric = isGameRevenue
            ? 'game_revenue_annual_m'
            : (isRevenue ? 'group_revenue_annual_m' : 'group_profit_annual_m');
        goals.add(AssistantGoal(
          metricId: metric,
          targetValue: SimMath.round2(base * (1 + pct / 100.0) + (base <= 0 ? 5 : 0)),
          startValue: base,
          deadlineDay: horizon,
          label: 'Grow ${isGameRevenue ? 'game revenue' : (isRevenue ? 'revenue' : 'profit')} by ${pct.toStringAsFixed(0)}%',
        ));
      }
    }
    final mauMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(m|million|k|thousand)?\s*(?:monthly active users|mau|active users)').firstMatch(lower);
    if (mauMatch != null) {
      var v = double.tryParse(mauMatch.group(1)!) ?? 0;
      final unit = mauMatch.group(2) ?? 'm';
      if (unit == 'k' || unit == 'thousand') v /= 1000;
      if (v > 0) {
        goals.add(AssistantGoal(
          metricId: role == AssistantRole.social ? 'social_mau_m' : 'game_mau_m',
          targetValue: v,
          startValue: metricValue(state, role, role == AssistantRole.social ? 'social_mau_m' : 'game_mau_m'),
          deadlineDay: horizon,
          label: 'Reach ${v.toStringAsFixed(1)} million active users',
        ));
      }
    }
    final subMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(m|million)?\s*subscribers?').firstMatch(lower);
    if (subMatch != null) {
      var v = double.tryParse(subMatch.group(1)!) ?? 0;
      final unit = subMatch.group(2);
      if (unit == null && v < 1000) v *= 1; // treat bare small numbers as millions
      if (v > 0) {
        goals.add(AssistantGoal(
          metricId: 'subscribers_m',
          targetValue: v,
          startValue: metricValue(state, role, 'subscribers_m'),
          deadlineDay: horizon,
          label: 'Reach ${v.toStringAsFixed(1)} million subscribers',
        ));
      }
    }
    final marketMatch = RegExp(r'(\d+)\s+markets?').firstMatch(lower);
    if (marketMatch != null) {
      final n = int.parse(marketMatch.group(1)!);
      goals.add(AssistantGoal(
        metricId: 'market_count',
        targetValue: n.toDouble(),
        startValue: metricValue(state, role, 'market_count'),
        deadlineDay: horizon,
        label: 'Operate in $n markets',
      ));
    }
    final cashMatch = RegExp(r'cash\s+to\s+\$?([\d.]+)\s*(m|million|b|billion)?').firstMatch(lower);
    if (cashMatch != null) {
      var v = double.tryParse(cashMatch.group(1)!) ?? 0;
      final unit = cashMatch.group(2) ?? 'm';
      if (unit == 'b' || unit == 'billion') v *= 1000;
      if (v > 0) {
        goals.add(AssistantGoal(
          metricId: 'group_cash_m',
          targetValue: v,
          startValue: metricValue(state, role, 'group_cash_m'),
          deadlineDay: horizon,
          label: 'Grow cash to \$${v.toStringAsFixed(0)}M',
        ));
      }
    }
    final screensMatch = RegExp(r'(\d+)\s+screens?').firstMatch(lower);
    if (screensMatch != null) {
      final n = int.parse(screensMatch.group(1)!).toDouble();
      goals.add(AssistantGoal(
        metricId: 'cinema_screens',
        targetValue: n,
        startValue: metricValue(state, role, 'cinema_screens'),
        deadlineDay: horizon,
        label: 'Operate ${n.toStringAsFixed(0)} cinema screens',
      ));
    }
    if (lower.contains('debt to \$0') || lower.contains('reduce debt')) {
      goals.add(AssistantGoal(
        metricId: 'group_debt_m',
        targetValue: 0,
        startValue: metricValue(state, role, 'group_debt_m'),
        deadlineDay: horizon,
        label: 'Reduce debt to \$0',
      ));
    }
    if (lower.contains('franchise value') || lower.contains('adapt my franchise')) {
      final base = metricValue(state, role, 'franchise_value_m');
      goals.add(AssistantGoal(
        metricId: 'franchise_value_m',
        targetValue: SimMath.round2(base > 0 ? base * 1.5 : 100),
        startValue: base,
        deadlineDay: horizon,
        label: 'Grow franchise value by 50%',
      ));
    }
    if (lower.contains('expand into india') || lower.contains('india')) {
      goals.add(AssistantGoal(
        metricId: 'india_presence',
        targetValue: 1,
        startValue: metricValue(state, role, 'india_presence'),
        deadlineDay: horizon,
        label: 'Establish an active presence in India',
      ));
    }
    if (lower.contains('maximize profit') || lower.contains('profitable')) {
      final cur = metricValue(state, role, 'group_profit_annual_m');
      goals.add(AssistantGoal(
        metricId: 'group_profit_annual_m',
        targetValue: SimMath.round2(cur > 0 ? cur * 1.25 : 10.0),
        startValue: cur,
        deadlineDay: horizon,
        label: 'Reach sustainable profitability within $years year(s)',
      ));
    }
    if (lower.contains('reduce operating costs') || lower.contains('cut costs')) {
      final cur = metricValue(state, role, 'group_opex_annual_m');
      goals.add(AssistantGoal(
        metricId: 'group_opex_annual_m',
        targetValue: SimMath.round2(cur * 0.9),
        startValue: cur,
        deadlineDay: today + 365,
        label: 'Reduce annual operating costs by 10%',
      ));
    }
    if (lower.contains('brand reputation')) {
      goals.add(AssistantGoal(
        metricId: 'reputation',
        targetValue: SimMath.round2(SimMath.min(100, metricValue(state, role, 'reputation') + 12)),
        startValue: metricValue(state, role, 'reputation'),
        deadlineDay: horizon,
        label: 'Improve brand reputation',
      ));
    }
    if (lower.contains('stable cash flow')) {
      goals.add(AssistantGoal(
        metricId: 'group_cash_m',
        targetValue: SimMath.round2(metricValue(state, role, 'group_cash_m') * 1.15 + 5),
        startValue: metricValue(state, role, 'group_cash_m'),
        deadlineDay: horizon,
        label: 'Maintain stable cash flow (+15% cash buffer)',
      ));
    }
    if (goals.isEmpty) {
      return const SimResult.failure(
          'No measurable goal recognised. Try phrasing like "grow revenue by 20%", '
          '"reach 10 million monthly active users", "keep development spending under \$40M per year", '
          '"expand into India" or use a preset task.');
    }
    // De-duplicate by metric + target.
    final seen = <String>{};
    goals.removeWhere((g) => !seen.add('${g.metricId}:${g.targetValue}'));
    return SimResult.success(goals, 'Translated into ${goals.length} measurable goal(s).');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Progress & reporting API
  // ─────────────────────────────────────────────────────────────────────────

  static List<CompanyEntity> _group(WorldState state) {
    final out = <CompanyEntity>[state.playerCompany];
    for (final c in CorporateSystem.subsidiariesOf(state, state.playerCompanyId)) {
      if (c.isActive) out.add(c);
    }
    return out;
  }

  static bool _inGroup(WorldState state, String companyId) {
    if (companyId == state.playerCompanyId) return true;
    final c = state.companyById(companyId);
    return c != null && c.parentCompanyId == state.playerCompanyId;
  }

  static double _ytdDivisionRevenue(WorldState state, BusinessDivision div) {
    var total = 0.0;
    for (final c in _group(state)) {
      c.ledger.currentYearTx.forEach((id, amt) {
        final cat = TxCategory.fromId(id);
        if (!cat.isBalanceSheet && cat.division == div && amt > 0) total += amt;
      });
    }
    return SimMath.round2(total);
  }

  static double _ytdDivisionExpense(WorldState state, BusinessDivision div) {
    var total = 0.0;
    for (final c in _group(state)) {
      c.ledger.currentYearTx.forEach((id, amt) {
        final cat = TxCategory.fromId(id);
        if (!cat.isBalanceSheet && cat.division == div && amt < 0) total -= -amt;
      });
    }
    return SimMath.round2(total);
  }

  static double _groupCash(WorldState state) =>
      SimMath.round2(_group(state).fold(0.0, (s, c) => s + c.cashM));

  static double _groupDebt(WorldState state) =>
      SimMath.round2(_group(state).fold(0.0, (s, c) => s + c.totalDebtM));

  /// Current value of a tracked metric (also used by progress reports).
  static double metricValue(WorldState state, AssistantRole role, String metricId) {
    final month = state.calendar.current.month;
    final monthsElapsed = ((month - 1).clamp(1, 12)).toDouble();
    final annualize = 12.0 / monthsElapsed;
    final group = _group(state);
    switch (metricId) {
      case 'group_cash_m':
        return _groupCash(state);
      case 'group_debt_m':
        return _groupDebt(state);
      case 'subscribers_m':
        return SimMath.round2(state.platforms
            .where((p) => _inGroup(state, p.ownerCompanyId) && p.active)
            .fold(0.0, (s, p) => s + p.totalPaidSubscribersM));
      case 'social_mau_m':
        return SimMath.round2(state.empire.socialPlatforms
            .where((p) => _inGroup(state, p.ownerCompanyId) && p.isLive)
            .fold(0.0, (s, p) => s + p.mauM));
      case 'game_mau_m':
        return SimMath.round2(state.empire.gameProjects
            .where((p) => _inGroup(state, p.ownerCompanyId) && p.stage.isLive)
            .fold(0.0, (s, p) => s + p.mauM));
      case 'social_ad_revenue_annual_m':
        return SimMath.round2(_ytdDivisionRevenue(state, BusinessDivision.social) * annualize);
      case 'game_revenue_annual_m':
        return SimMath.round2(_ytdDivisionRevenue(state, BusinessDivision.games) * annualize);
      case 'game_dev_spend_annual_m':
        var spend = 0.0;
        for (final c in group) {
          c.ledger.currentYearTx.forEach((id, amt) {
            final cat = TxCategory.fromId(id);
            if (cat.division == BusinessDivision.games && !cat.isBalanceSheet && amt < 0) spend += -amt;
          });
        }
        return SimMath.round2(spend * annualize);
      case 'group_spend_annual_m':
        return SimMath.round2(_groupSpendYtd(state) * annualize);
      case 'ott_spend_annual_m':
        var spend = 0.0;
        for (final c in group) {
          c.ledger.currentYearTx.forEach((id, amt) {
            final cat = TxCategory.fromId(id);
            if (cat.division == BusinessDivision.ott && !cat.isBalanceSheet && amt < 0) spend += -amt;
          });
        }
        return SimMath.round2(spend * annualize);
      case 'group_opex_annual_m':
        return SimMath.round2((_groupSpendYtd(state) - _ytdDivisionExpense(state, BusinessDivision.games)) * annualize);
      case 'group_revenue_annual_m':
        return SimMath.round2(group
                .fold<double>(0.0, (s, c) => s + _ledgerYearRevenue(c.ledger)) *
            annualize);
      case 'group_profit_annual_m':
        return SimMath.round2(group
                .fold<double>(0.0, (s, c) => s + _ledgerYearNet(c.ledger)) *
            annualize);
      case 'franchise_value_m':
        return SimMath.round2(state.franchises
            .where((f) => f.ownerCompanyId == state.playerCompanyId)
            .fold(0.0, (s, f) => s + f.commercialValueM));
      case 'reputation':
        return state.playerCompany.reputation;
      case 'market_count':
        var count = 0;
        for (final p in state.platforms.where((p) => _inGroup(state, p.ownerCompanyId))) {
          count += p.territories.values.where((t) => t.launched).length;
        }
        for (final s in state.empire.socialPlatforms.where((p) => _inGroup(state, p.ownerCompanyId))) {
          count += s.markets.length;
        }
        return count.toDouble();
      case 'cinema_screens':
        return state.cinemaChains
            .where((c) => _inGroup(state, c.ownerCompanyId))
            .fold<double>(0.0, (s, c) => s + c.screens);
      case 'india_presence':
        final ott = state.platforms.any((p) =>
            _inGroup(state, p.ownerCompanyId) &&
            p.territories['india']?.launched == true);
        final social = state.empire.socialPlatforms.any((s) =>
            _inGroup(state, s.ownerCompanyId) && s.markets.contains('india'));
        return (ott || social) ? 1.0 : 0.0;
      default:
        return 0.0;
    }
  }

  static double _groupSpendYtd(WorldState state) {
    var spend = 0.0;
    for (final c in _group(state)) {
      c.ledger.currentYearTx.forEach((id, amt) {
        final cat = TxCategory.fromId(id);
        if (!cat.isBalanceSheet && amt < 0) spend += -amt;
      });
    }
    return SimMath.round2(spend);
  }

  static double _ledgerYearRevenue(CompanyLedger l) {
    var total = 0.0;
    l.currentYearTx.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet && amt > 0) total += amt;
    });
    return total;
  }

  static double _ledgerYearNet(CompanyLedger l) {
    var total = 0.0;
    l.currentYearTx.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet) total += amt;
    });
    return total;
  }

  /// Games shipped since a goal's start day (for "1 premium game every 2 years").
  static int _gamesShippedSince(WorldState state, int sinceDay) => state.empire.gameProjects
      .where((p) => _inGroup(state, p.ownerCompanyId) && p.launchDay > 0 && p.launchDay >= sinceDay)
      .length;

  static List<ObjectiveProgress> objectiveProgress(WorldState state, AssistantProfile profile) {
    final out = <ObjectiveProgress>[];
    for (final g in profile.goals) {
      double current;
      if (g.metricId == 'game_shipped_period') {
        current = _gamesShippedSince(state, g.deadlineDay - 730).toDouble();
      } else if (g.metricId == 'game_shipped_total') {
        current = _gamesShippedSince(state, 0).toDouble();
      } else {
        current = metricValue(state, profile.role, g.metricId);
      }
      final isCeiling = g.metricId.endsWith('_spend_annual_m') || g.metricId == 'group_debt_m' || g.metricId == 'group_opex_annual_m';
      final start = g.startValue;
      double progress;
      if (isCeiling) {
        if (current <= g.targetValue) {
          progress = 1.0;
        } else if (start > g.targetValue) {
          progress = SimMath.clamp((start - current) / (start - g.targetValue), 0.0, 1.0);
        } else {
          progress = 0.0;
        }
      } else if (g.targetValue <= start) {
        progress = current >= g.targetValue ? 1.0 : 0.0;
      } else {
        progress = SimMath.clamp((current - start) / (g.targetValue - start), 0.0, 1.0);
      }
      final deadline = g.deadlineDay > 0 ? g.deadlineDay : state.calendar.dayIndex + 365;
      final remainingFraction = (deadline - state.calendar.dayIndex) / 365.0;
      final onTrack = progress >= 1.0 || (progress >= 0.35 && remainingFraction > 0) || remainingFraction > 1.2;
      out.add(ObjectiveProgress(
        label: g.label,
        metricId: g.metricId,
        currentValue: current,
        targetValue: g.targetValue,
        unit: _unitFor(g.metricId),
        progress: SimMath.round2(progress),
        deadlineDay: deadline,
        onTrack: onTrack,
      ));
    }
    return out;
  }

  static String _unitFor(String metricId) {
    if (metricId.endsWith('_m')) return '\$M';
    if (metricId == 'reputation') return '/100';
    if (metricId == 'market_count' || metricId == 'cinema_screens' || metricId.startsWith('game_shipped')) {
      return '';
    }
    return '';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tick entry points
  // ─────────────────────────────────────────────────────────────────────────

  static void tickDaily(WorldState state) {
    final empire = state.empire;
    final cal = state.calendar;
    final today = cal.dayIndex;
    AssistantBudgetEngine.pruneExpired(state);
    // Expire stale approvals and release their cash reservations.
    for (final a in empire.approvals) {
      if (a.isPending && a.expiresDay > 0 && today > a.expiresDay) {
        a.status = 'expired';
        AssistantBudgetEngine.releaseByKey(state, 'appr_${a.id}');
      }
    }

    for (final role in AssistantRole.values) {
      final profile = empire.assistant(role);
      profile.rollBudgetCounters(
        dayIndex: today,
        weekIndex: cal.year * 53 + cal.current.weekOfYear,
        year: cal.year,
        month: cal.current.month,
      );
      if (!profile.enabled || profile.mode == AssistantMode.manual || profile.mode == AssistantMode.off) {
        state.v62.inactivityReasonByRole[role.id] = profile.mode == AssistantMode.off
            ? 'Switched OFF'
            : 'Manual player control';
        continue;
      }
      // Emergency stop halts all new planning immediately — including advisory
      // recommendations — while contractual obligations keep settling elsewhere.
      if (empire.emergencyStop) {
        state.v62.inactivityReasonByRole[role.id] = 'Global Emergency Stop is engaged';
        break;
      }
      final cadence = planCadenceDays[role] ?? 7;
      if (today - profile.lastPlanDay < cadence) continue;
      profile.lastPlanDay = today;
      updateTasks(state, role);
      refreshStrategicPlan(state, role);
      _plan(state, profile);
    }
  }

  static void tickWeekly(WorldState state) {
    final cal = state.calendar;
    final today = cal.dayIndex;
    for (final role in AssistantRole.values) {
      final profile = state.empire.assistant(role);
      if (!profile.enabled) continue;
      updateTasks(state, role);
      _reviewOutcomes(state, profile, today);
      if (today - profile.lastReportDay >= 7 && today >= 7) {
        profile.lastReportDay = today;
        final report = _buildReport(
          state,
          profile,
          kind: 'weekly',
          periodLabel: 'Y${cal.year} W${cal.current.weekOfYear}',
        );
        if (report != null) _pushReport(state, report);
      }
    }
  }

  static void tickMonthly(WorldState state) {
    final cal = state.calendar;
    /* Monthly performance review on month end, for enabled assistants. */
    for (final role in AssistantRole.values) {
      final profile = state.empire.assistant(role);
      if (!profile.enabled) continue;
      evaluateAssistant(
        state,
        role,
        kind: cal.current.month == 12 ? 'annual' : 'monthly',
        periodLabel: '${cal.current.monthName} ${cal.year}',
      );
      final report = _buildReport(
        state,
        profile,
        kind: 'monthly',
        periodLabel: '${cal.current.monthName} ${cal.year}',
      );
      if (report != null) _pushReport(state, report);
      if (cal.current.month % 3 == 0) {
        final qNum = cal.current.month ~/ 3;
        final qRep = _buildReport(
          state,
          profile,
          kind: 'quarterly',
          periodLabel: 'Q$qNum ${cal.year}',
        );
        if (qRep != null) _pushReport(state, qRep);
      }
      if (cal.current.month == 12) {
        final aRep = _buildReport(
          state,
          profile,
          kind: 'annual',
          periodLabel: 'FY ${cal.year}',
        );
        if (aRep != null) _pushReport(state, aRep);
      }
      // Goal deadlines: re-baseline expired unfinished goals as failed renewals.
      for (final g in profile.goals) {
        if (g.deadlineDay > 0 && today_after(cal.dayIndex, g.deadlineDay)) {
          final prog = objectiveProgress(state, profile)
              .where((p) => p.label == g.label)
              .toList();
          if (prog.isNotEmpty && prog.first.progress < 1.0) {
            if (!g.label.endsWith('(retargeted)')) {
              g.label = '${g.label} (retargeted)';
            }
            g.deadlineDay = cal.dayIndex + 365;
            g.startValue = prog.first.currentValue;
          }
        }
      }
    }
    // Reset per-entity annual budgets at year boundary.
    if (cal.current.month == 12) {
      for (final ep in state.v61.entityProfiles.values) {
        if (ep.lastYear != cal.year + 1) {
          ep.spentYearM = 0.0;
          ep.lastYear = cal.year + 1;
        }
      }
    }
  }

  static bool today_after(int today, int deadline) => today > deadline;

  static void _pushReport(WorldState state, ExecutiveReport report) {
    state.empire.reports.insert(0, report);
    if (state.empire.reports.length > maxReports) {
      state.empire.reports.removeRange(maxReports, state.empire.reports.length);
    }
  }

  static ExecutiveReport? _buildReport(
    WorldState state,
    AssistantProfile profile, {
    required String kind,
    required String periodLabel,
  }) {
    final lines = <String>[];
    final lookback = switch (kind) {
      'weekly' => 7,
      'quarterly' => 92,
      'annual' => 365,
      _ => 31,
    };
    final since = state.calendar.dayIndex - lookback;
    final recent = profile.decisions.where((d) => d.day >= since).toList();
    final executed = recent.where((d) => d.status == AssistantActionStatus.executed).length;
    final recommended = recent.where((d) => d.status == AssistantActionStatus.recommended).length;
    final blocked = recent.where((d) => d.status == AssistantActionStatus.blocked).length;
    final pending = state.empire.approvals
        .where((a) => a.role == profile.role && a.isPending)
        .length;
    final spentPeriod = recent
        .where((d) => d.status == AssistantActionStatus.executed)
        .fold<double>(0.0, (s, d) => s + d.actualCostM);
    lines.add('Decisions: $executed executed · $recommended advisory · $blocked blocked · $pending awaiting approval.');
    lines.add('Authorised spending this period: ${SimMath.formatMoney(spentPeriod)}.');
    final progress = objectiveProgress(state, profile);
    for (final p in progress) {
      lines.add('Goal — ${p.label}: ${_formatMetric(p.currentValue)} / ${_formatMetric(p.targetValue)} (${(p.progress * 100).round()}%).');
    }
    if (profile.goals.isEmpty) {
      lines.add('Primary objective: ${profile.primaryObjective.label} · secondary: ${profile.secondaryObjective.label}.');
    }
    if (recent.isEmpty && profile.goals.isEmpty && kind == 'weekly') return null;
    return ExecutiveReport(
      id: state.empire.nextReportId(),
      periodLabel: periodLabel,
      day: state.calendar.dayIndex,
      kind: kind,
      lines: lines,
    );
  }

  static String _formatMetric(double v) {
    if (v.abs() >= 1000) return '\$${v.toStringAsFixed(0)}M';
    return v.toStringAsFixed(2);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Assistant 2.0 — Task manager, per-business profiles & evaluations
  // ─────────────────────────────────────────────────────────────────────────

  static SimResult<AssistantTask> addTask(
    WorldState state,
    AssistantRole role, {
    required String name,
    required String metricId,
    required double targetValue,
    required int deadlineDays,
    String targetEntityKey = '',
    int priority = 2,
    double maxBudgetM = 100.0,
    List<int> dependencyTaskIds = const [],
    bool recurring = false,
    int recurringPeriodDays = 365,
  }) {
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a task name.');
    final start = metricValue(state, role, metricId);
    final task = AssistantTask(
      id: state.ids.next(),
      roleId: role.id,
      name: clean,
      targetEntityKey: targetEntityKey,
      metricId: metricId,
      startValue: start,
      targetValue: targetValue,
      deadlineDay: state.calendar.dayIndex + deadlineDays.clamp(7, 3650),
      priority: priority.clamp(1, 4),
      maxBudgetM: SimMath.round2(SimMath.clamp(maxBudgetM, 0.0, 50000.0)),
      dependencyTaskIds: dependencyTaskIds,
      status: AssistantTaskStatus.inProgress,
      recurring: recurring,
      recurringPeriodDays: recurringPeriodDays.clamp(30, 1825),
      createdDay: state.calendar.dayIndex,
    );
    state.v61.tasks.insert(0, task);
    if (state.v61.tasks.length > 120) {
      state.v61.tasks.removeRange(120, state.v61.tasks.length);
    }
    return SimResult.success(task, 'Assigned task "${task.name}" to ${role.label}.');
  }

  static SimResult<AssistantTask> cancelTask(WorldState state, int taskId) {
    final idx = state.v61.tasks.indexWhere((t) => t.id == taskId);
    if (idx < 0) return const SimResult.failure('Task not found.');
    state.v61.tasks[idx].status = AssistantTaskStatus.cancelled;
    return SimResult.success(state.v61.tasks[idx], 'Cancelled task.');
  }

  static SimResult<List<AssistantTask>> parseStructuredTasks(
    WorldState state,
    AssistantRole role,
    String text, {
    String targetEntityKey = '',
  }) {
    final parsed = translateTask(state, role, text);
    if (!parsed.ok) return SimResult.failure(parsed.message);
    final created = <AssistantTask>[];
    for (final g in parsed.value ?? const <AssistantGoal>[]) {
      final res = addTask(
        state,
        role,
        name: g.label,
        metricId: g.metricId,
        targetValue: g.targetValue,
        deadlineDays: (g.deadlineDay - state.calendar.dayIndex).clamp(30, 1825),
        targetEntityKey: targetEntityKey,
      );
      if (res.ok && res.value != null) created.add(res.value!);
    }
    return SimResult.success(created, 'Created ${created.length} structured task(s).');
  }

  static void updateTasks(WorldState state, AssistantRole role) {
    final today = state.calendar.dayIndex;
    for (final t in state.v61.tasks) {
      if (t.roleId != role.id || t.status.isTerminal) continue;
      // Dependency gate
      final blockedByDep = t.dependencyTaskIds.any((depId) {
        final dep = state.v61.tasks.where((x) => x.id == depId).firstOrNull;
        return dep != null && dep.status != AssistantTaskStatus.completed;
      });
      if (blockedByDep) {
        t.status = AssistantTaskStatus.blocked;
        t.failureReason = 'Waiting on dependency task(s).';
        continue;
      }
      final cur = metricValue(state, role, t.metricId);
      final isCapMetric = t.metricId.toLowerCase().contains('spend') ||
          t.metricId == 'debtM' ||
          t.metricId == 'churn';
      if (isCapMetric) {
        t.progress = cur <= t.targetValue ? 1.0 : SimMath.clamp(t.targetValue / (cur + 0.001), 0.0, 0.99);
      } else {
        final span = t.targetValue - t.startValue;
        t.progress = span.abs() < 0.001
            ? (cur >= t.targetValue ? 1.0 : 0.0)
            : SimMath.clamp((cur - t.startValue) / span, 0.0, 1.0);
      }
      if (!isCapMetric && t.progress >= 1.0) {
        t.status = AssistantTaskStatus.completed;
        t.failureReason = '';
      } else if (today > t.deadlineDay) {
        if (isCapMetric && cur <= t.targetValue) {
          t.status = AssistantTaskStatus.completed;
        } else {
          t.status = AssistantTaskStatus.failed;
          t.failureReason = 'Deadline missed (${cur.toStringAsFixed(1)} vs target ${t.targetValue.toStringAsFixed(1)}).';
        }
        if (t.recurring) {
          addTask(
            state,
            role,
            name: t.name,
            metricId: t.metricId,
            targetValue: t.targetValue,
            deadlineDays: t.recurringPeriodDays,
            targetEntityKey: t.targetEntityKey,
            priority: t.priority,
            maxBudgetM: t.maxBudgetM,
            recurring: true,
            recurringPeriodDays: t.recurringPeriodDays,
          );
        }
      } else {
        t.status = AssistantTaskStatus.inProgress;
        t.failureReason = '';
      }
    }
  }

  static EntityManagementProfile entityProfileFor(
    WorldState state,
    String entityKey, {
    String fallbackLabel = '',
  }) =>
      state.v61.entityProfiles.putIfAbsent(
        entityKey,
        () => EntityManagementProfile(
          entityKey: entityKey,
          label: fallbackLabel.isEmpty ? entityKey : fallbackLabel,
          lastYear: state.calendar.year,
        ),
      );

  static SimResult<EntityManagementProfile> configureEntityProfile(
    WorldState state, {
    required String entityKey,
    required String label,
    bool? enabled,
    String? mode,
    String? strategy,
    double? annualBudgetM,
    List<String>? targetMarkets,
    Set<String>? policies,
  }) {
    final ep = entityProfileFor(state, entityKey, fallbackLabel: label);
    ep.label = label;
    if (enabled != null) ep.enabled = enabled;
    if (mode != null) ep.mode = mode;
    if (strategy != null) ep.strategy = strategy;
    if (annualBudgetM != null) {
      ep.annualBudgetM = SimMath.round2(SimMath.clamp(annualBudgetM, 0.0, 50000.0));
    }
    if (targetMarkets != null) ep.targetMarkets = List.of(targetMarkets);
    if (policies != null) ep.policies = Set.of(policies);
    ep.lastYear = state.calendar.year;
    return SimResult.success(ep, 'Updated management profile for $label.');
  }

  static void refreshStrategicPlan(WorldState state, AssistantRole role) {
    final profile = state.empire.assistant(role);
    final plan = state.v61.planFor(role.id);
    final activeTasks = state.v61.tasks.where((t) => t.roleId == role.id && !t.status.isTerminal).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    plan.annualObjective = activeTasks.isNotEmpty
        ? '${activeTasks.first.name} (${activeTasks.first.completionPct}%)'
        : 'Deliver ${profile.primaryObjective.label.toLowerCase()} inside ${SimMath.formatMoney(profile.limits.annualLimitM)}/yr.';
    plan.quarterlyMilestone = 'Maintain reserve >= ${SimMath.formatMoney(profile.limits.minCashReserveM)} while executing high-ROI actions.';
    plan.monthlyPlan = 'Spent ${SimMath.formatMoney(profile.spentMonthM)} / ${SimMath.formatMoney(profile.limits.monthlyLimitM)} this month.';
    plan.weeklyPriorities = activeTasks.take(3).map((t) => '${t.name} [${t.completionPct}%]').toList();
    plan.risks = [
      if (state.empire.emergencyStop) 'Global Emergency Stop is active.',
      if (profile.consecutiveFailures > 0) '${profile.consecutiveFailures} recent failed action(s).',
      if (profile.spentMonthM > profile.limits.monthlyLimitM * 0.85) 'Monthly budget >85% utilized.',
    ];
    plan.lastUpdatedDay = state.calendar.dayIndex;
  }

  static AssistantEvaluation evaluateAssistant(
    WorldState state,
    AssistantRole role, {
    required String kind,
    required String periodLabel,
  }) {
    final profile = state.empire.assistant(role);
    final plan = state.v61.planFor(role.id);
    final reviewed = profile.decisions.where((d) => d.reviewed && d.status == AssistantActionStatus.executed).toList();
    final exp = reviewed.fold(0.0, (s, d) => s + d.expectedBenefitM);
    final act = reviewed.fold(0.0, (s, d) => s + d.actualBenefitM);
    final doneTasks = state.v61.tasks.where((t) => t.roleId == role.id && t.status == AssistantTaskStatus.completed).length;
    final failTasks = state.v61.tasks.where((t) => t.roleId == role.id && t.status == AssistantTaskStatus.failed).length;
    final succProj = reviewed.where((d) => d.actualBenefitM >= d.actualCostM).length;
    final failProj = reviewed.where((d) => d.actualBenefitM < d.actualCostM).length;
    final roi = profile.spentMonthM > 0.1 ? (act - exp * 0.1) / (profile.lifetimeSpentM + 1.0) : 0.0;
    final score = SimMath.round1(SimMath.clamp(
      52.0 + doneTasks * 6.0 - failTasks * 8.0 + succProj * 4.0 - failProj * 5.0 - profile.failedCount * 2.0,
      5.0,
      98.0,
    ));
    // Deterministic lightweight adaptation (no LLM): tighten risk tolerance
    // when outcomes underperform expectations, loosen slightly on solid hits.
    if (reviewed.length >= 2) {
      if (act < exp * 0.75) {
        plan.adaptiveRiskDelta = SimMath.round2(SimMath.clamp(plan.adaptiveRiskDelta - 0.04, -0.22, 0.20));
      } else if (act > exp * 1.05) {
        plan.adaptiveRiskDelta = SimMath.round2(SimMath.clamp(plan.adaptiveRiskDelta + 0.03, -0.22, 0.20));
      }
    }
    final ev = AssistantEvaluation(
      id: state.ids.next(),
      roleId: role.id,
      periodLabel: periodLabel,
      day: state.calendar.dayIndex,
      kind: kind,
      expectedBenefitM: SimMath.round2(exp),
      actualBenefitM: SimMath.round2(act),
      budgetSpentM: profile.spentMonthM,
      budgetCapM: profile.limits.monthlyLimitM,
      tasksCompleted: doneTasks,
      tasksFailed: failTasks,
      projectsSucceeded: succProj,
      projectsFailed: failProj,
      riskExposure: SimMath.round2(SimMath.clamp(profile.limits.riskTolerance + plan.adaptiveRiskDelta, 0.05, 0.98)),
      avoidedWasteM: SimMath.round2(profile.blockedCount * 1.2),
      score: score,
      summary: 'Score ${score.round()}/100 · Tasks $doneTasks✓/$failTasks✗ · ROI ${(roi * 100).round()}% · Adaptive risk ${plan.adaptiveRiskDelta >= 0 ? '+' : ''}${(plan.adaptiveRiskDelta * 100).round()}%.',
    );
    state.v61.evaluations.insert(0, ev);
    if (state.v61.evaluations.length > 60) {
      state.v61.evaluations.removeRange(60, state.v61.evaluations.length);
    }
    return ev;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Planning & authorization (Assistant 2.0: fallback + affordable bundle)
  // ─────────────────────────────────────────────────────────────────────────

  static void _plan(WorldState state, AssistantProfile profile) {
    final today = state.calendar.dayIndex;
    if (profile.cooldownUntilDay > today) return;
    final candidates = _gather(state, profile);
    if (candidates.isEmpty) {
      state.v62.inactivityReasonByRole[profile.role.id] =
          'No justified opportunities right now (existing supply sufficient or prerequisites unmet).';
      return;
    }
    final plan = state.v61.planFor(profile.role.id);
    // Clean expired per-action blocked cooldowns.
    plan.blockedUntilDayByKey.removeWhere((_, until) => until <= today);

    final effRiskTol = SimMath.clamp(profile.limits.riskTolerance + plan.adaptiveRiskDelta, 0.05, 0.98);
    final objectiveWeight = _objectiveWeight(profile);
    for (final c in candidates) {
      final net = c.expectedBenefitM - c.costM * 0.5;
      final riskPenalty = c.risk * (1.15 - effRiskTol) * (c.costM + 3.0) * 0.5;
      final objMult = objectiveWeight(c);
      c.score = net * objMult - riskPenalty;
    }
    candidates.sort((a, b) => b.score.compareTo(a.score));

    final eligible = candidates.where((c) {
      if (c.score <= 0.05) return false;
      final blockKey = '${c.actionId}:${c.targetId}';
      return (plan.blockedUntilDayByKey[blockKey] ?? 0) <= today;
    }).toList();
    if (eligible.isEmpty) {
      state.v62.inactivityReasonByRole[profile.role.id] =
          'All candidate actions had negative risk-adjusted return or are on cooldown.';
      return;
    }

    if (profile.mode == AssistantMode.advisory) {
      var recs = 0;
      for (final c in eligible) {
        if (recs >= 2) break;
        _record(
          state,
          profile,
          actionId: c.actionId,
          summary: c.summary,
          rationale: c.rationale,
          expectedBenefitM: c.expectedBenefitM,
          expectedCostM: c.costM,
          status: AssistantActionStatus.recommended,
          targetId: c.targetId,
          reviewDay: today + c.reviewDays,
        );
        recs++;
      }
      return;
    }

    // Autonomous mode: iterate down the FULL ranked list! If #1 is blocked or
    // awaiting approval, NEVER stall — reserve/skip and execute up to 2
    // affordable non-conflicting actions in the same cycle.
    var executed = 0;
    final usedTargets = <String>{};
    for (final cand in eligible) {
      if (executed >= 2) break;
      final tgtKey = '${cand.actionId}:${cand.targetId}';
      if (cand.targetId.isNotEmpty && usedTargets.contains(tgtKey)) continue;

      final auth = _authorize(state, profile, cand);
      if (!auth.allowed) {
        profile.blockedCount++;
        plan.blockedUntilDayByKey[tgtKey] = today + 14;
        if (auth.record) {
          _record(
            state,
            profile,
            actionId: cand.actionId,
            summary: cand.summary,
            rationale: '${cand.rationale} — blocked: ${auth.reason}',
            expectedBenefitM: cand.expectedBenefitM,
            expectedCostM: cand.costM,
            status: AssistantActionStatus.blocked,
            targetId: cand.targetId,
            entityKey: cand.entityKey,
            reviewDay: 0,
          );
        }
        // Fallback: keep evaluating lower-ranked eligible actions!
        continue;
      }

      if (auth.needsApproval) {
        _requestApproval(state, profile, cand, auth.reason);
        // Reserve funds while awaiting approval so another assistant cannot spend them.
        plan.blockedUntilDayByKey[tgtKey] = today + 7;
        continue;
      }

      final resKey = 'exec_${profile.role.id}_${cand.actionId}_$today';
      AssistantBudgetEngine.reserve(
        state,
        payerCompanyId: cand.payerCompanyId,
        ownerRoleId: profile.role.id,
        actionKey: resKey,
        immediateM: cand.costM,
        futureCommitmentM: cand.commitmentM,
        recurringMonthlyM: cand.recurringMonthlyM,
        ttlDays: 2,
      );
      final execRes = _executeAndRecord(state, profile, cand);
      if (execRes.ok) {
        AssistantBudgetEngine.consumeByKey(state, resKey);
        if (cand.targetId.isNotEmpty) usedTargets.add(tgtKey);
        // Track per-entity annual spend when linked to a specific entity profile.
        final entKey = cand.entityKey.isNotEmpty
            ? cand.entityKey
            : (cand.args['entityKey'] is String ? cand.args['entityKey'] as String : '');
        if (entKey.isNotEmpty) {
          // Only update an existing explicit profile — never auto-create a disabled
          // EntityManagementProfile here (that would silently turn the business OFF!).
          final ep = state.v61.entityProfiles[entKey];
          if (ep != null) {
            ep.spentYearM = SimMath.round2(ep.spentYearM + cand.costM + cand.commitmentM);
          }
        }
        state.v62.inactivityReasonByRole[profile.role.id] = 'Active: executed ${cand.actionId}';
        executed++;
      } else {
        AssistantBudgetEngine.releaseByKey(state, resKey);
        plan.blockedUntilDayByKey[tgtKey] = today + 21;
      }
    }
    if (executed == 0) {
      state.v62.inactivityReasonByRole[profile.role.id] =
          'Blocked by permissions, budget reserves, or awaiting CEO approval.';
    }
  }

  static double Function(_Candidate) _objectiveWeight(AssistantProfile profile) {
    return (c) {
      final primary = profile.primaryObjective;
      final secondary = profile.secondaryObjective;
      double weightFor(AssistantObjective o) {
        return switch (o) {
          AssistantObjective.maximizeProfit => c.actionId.contains('marketing') ? 0.9 : 1.15,
          AssistantObjective.maximizeSubscribers =>
            c.actionId.startsWith('ott_') || c.actionId.startsWith('social_') ? 1.35 : 0.85,
          AssistantObjective.growUsers =>
            c.actionId.startsWith('social_') || c.actionId.startsWith('game_') ? 1.35 : 0.85,
          AssistantObjective.improveRetention =>
            c.actionId.contains('upgrade') || c.actionId.contains('moderation') ? 1.3 : 0.9,
          AssistantObjective.marketShare =>
            c.actionId.contains('market') || c.actionId.contains('acquire') ? 1.35 : 0.95,
          AssistantObjective.expandInternational =>
            c.actionId.contains('market') || c.actionId.contains('expand') ? 1.45 : 0.85,
          AssistantObjective.premiumContent =>
            c.actionId.contains('greenlight') || c.actionId.contains('license') ? 1.35 : 0.9,
          AssistantObjective.cutCosts =>
            c.actionId.contains('cancel') || c.actionId.contains('retire') ? 1.5 : 0.75,
          AssistantObjective.reduceDebt => c.actionId.contains('repay') ? 1.8 : 0.7,
          AssistantObjective.buildFranchise =>
            c.actionId.contains('franchise') || c.actionId.contains('sequel') ? 1.5 : 0.9,
          AssistantObjective.stableCash =>
            c.costM > 10 ? 0.7 : 1.05,
          AssistantObjective.brandReputation => c.actionId.contains('marketing') ? 1.25 : 0.95,
          AssistantObjective.distressRecovery =>
            c.actionId.contains('repay') || c.actionId.contains('cancel') ? 1.5 : (c.costM > 8 ? 0.6 : 1.0),
        };
      }

      return 0.68 * weightFor(primary) + 0.32 * weightFor(secondary);
    };
  }

  static ({bool allowed, bool needsApproval, bool record, String reason}) _authorize(
    WorldState state,
    AssistantProfile profile,
    _Candidate c, {
    String excludeReservationKey = '',
  }) {
    final today = state.calendar.dayIndex;
    if (state.empire.emergencyStop) {
      return (allowed: false, needsApproval: false, record: false, reason: 'emergency stop is engaged');
    }
    if (profile.cooldownUntilDay > today) {
      return (allowed: false, needsApproval: false, record: false, reason: 'assistant is in cooldown');
    }
    // v62 Centralized individual business & granular permission gate!
    final entKey = c.entityKey.isNotEmpty
        ? c.entityKey
        : (c.args['entityKey'] is String ? c.args['entityKey'] as String : '');
    final entGate = AssistantGovernance.checkEntityAndPermission(
      state,
      entityKey: entKey,
      permissionKey: c.permissionKey,
      requireAutonomous: true,
    );
    if (!entGate.allowed) {
      return (allowed: false, needsApproval: false, record: true, reason: entGate.reason);
    }
    final lim = profile.limits;
    if (c.costM > lim.maxTransactionM + 0.001) {
      return (allowed: false, needsApproval: false, record: true, reason: 'cost exceeds maximum per-transaction limit');
    }
    if (c.commitmentM > lim.maxProjectBudgetM + 0.001) {
      return (allowed: false, needsApproval: false, record: true, reason: 'commitment exceeds max project budget');
    }
    if (c.costM > 0 && profile.spentTodayM + c.costM > lim.dailyLimitM + 0.001) {
      return (allowed: false, needsApproval: false, record: false, reason: 'daily spending limit reached');
    }
    if (c.costM > 0 && profile.spentWeekM + c.costM > lim.weeklyLimitM + 0.001) {
      return (allowed: false, needsApproval: false, record: false, reason: 'weekly spending limit reached');
    }
    if (c.costM > 0 && profile.spentMonthM + c.costM > lim.monthlyLimitM + 0.001) {
      return (allowed: false, needsApproval: false, record: false, reason: 'monthly spending limit reached');
    }
    final committedNow = existingCommitmentsM(state, profile);
    if (c.costM > 0 || c.commitmentM > 0) {
      final projected = profile.spentYearM + c.costM + committedNow + c.commitmentM;
      if (projected > lim.annualLimitM + 0.001) {
        return (allowed: false, needsApproval: false, record: true, reason: 'annual budget including future commitments would be exceeded');
      }
    }
    // Entity-level annual budget cap check (e.g., OTT Platform A vs B).
    if (entKey.isNotEmpty && state.v61.entityProfiles.containsKey(entKey)) {
      final ep = state.v61.entityProfiles[entKey]!;
      if (ep.spentYearM + c.costM + c.commitmentM > ep.annualBudgetM + 0.001) {
        return (allowed: false, needsApproval: false, record: true, reason: '${ep.label} annual budget cap reached');
      }
    }
    // ACTUAL paying company ledger & liquidity + shared reservation pool!
    if (c.costM > 0 || c.commitmentM > 0 || c.recurringMonthlyM > 0) {
      final check = AssistantBudgetEngine.checkAffordability(
        state,
        payerCompanyId: c.payerCompanyId,
        profile: profile,
        immediateM: c.costM,
        futureCommitmentM: c.commitmentM,
        recurringMonthlyM: c.recurringMonthlyM,
        excludeActionKey: excludeReservationKey,
        isDebtAction: c.category == 'loan',
      );
      if (!check.ok) {
        return (allowed: false, needsApproval: false, record: false, reason: check.reason);
      }
    }
    // Explicit strategic restrictions.
    if (profile.hasRestriction('no_new_debt') && c.category == 'loan') {
      return (allowed: false, needsApproval: false, record: false, reason: 'new debt is prohibited by policy');
    }
    if (profile.hasRestriction('no_equity') && c.category == 'equity') {
      return (allowed: false, needsApproval: false, record: false, reason: 'equity issuance is prohibited by policy');
    }
    if (profile.hasRestriction('no_acquisitions') && c.category == 'acquisition') {
      return (allowed: false, needsApproval: false, record: false, reason: 'acquisitions are prohibited by policy');
    }
    if (profile.hasRestriction('protect_franchises') && c.category == 'sell_franchise') {
      return (allowed: false, needsApproval: false, record: false, reason: 'protected franchises cannot be sold');
    }
    if (profile.hasRestriction('no_sell_ip') && c.category == 'sell_ip') {
      return (allowed: false, needsApproval: false, record: false, reason: 'IP sales are prohibited by policy');
    }
    if (profile.hasRestriction('no_gambles') && c.risk > 0.62) {
      return (allowed: false, needsApproval: false, record: false, reason: 'high-risk action rejected by policy');
    }
    // Approval gates: explicit threshold-based CEO gate so smaller routine
    // game/series projects execute autonomously while large bets ask CEO.
    final aboveThreshold = profile.approvalThresholdM > 0 &&
        (c.costM >= profile.approvalThresholdM || c.commitmentM >= profile.approvalThresholdM);
    final policyGate = profile.isApprovalGated(c.category) &&
        (c.category != 'production' || profile.approvalThresholdM <= 0 || aboveThreshold);
    if (policyGate || aboveThreshold) {
      final why = policyGate
          ? '${c.category.replaceAll('_', ' ')} decisions require CEO approval'
          : 'amount exceeds the approval threshold of ${SimMath.formatMoney(profile.approvalThresholdM)}';
      return (allowed: true, needsApproval: true, record: true, reason: why);
    }
    return (allowed: true, needsApproval: false, record: false, reason: 'within policy');
  }

  /// Future contractual commitments already authorised (project budgets still
  /// to be spent, plus 12 months of recurring operating commitments).
  static double existingCommitmentsM(WorldState state, AssistantProfile profile) {
    var total = 0.0;
    for (final p in state.empire.gameProjects) {
      if (p.cancelled || !p.stage.isPreLaunch) continue;
      if (!_inGroup(state, p.ownerCompanyId)) continue;
      total += p.remainingBudgetM;
    }
    for (final s in state.empire.socialPlatforms) {
      if (!_inGroup(state, s.ownerCompanyId)) continue;
      total += 12.0 * (s.marketingMonthlyM + s.creatorFundMonthlyM + s.moderationBudgetMonthlyM);
      if (s.stage.isPreLaunch) total += _socialRemainingBuildCost(s);
    }
    for (final st in state.empire.gameStudios) {
      if (!_inGroup(state, st.ownerCompanyId)) continue;
      total += 12.0 * (st.monthlyPayrollM + st.marketingBudgetMonthlyM);
    }
    for (final p in state.platforms) {
      if (!_inGroup(state, p.ownerCompanyId) || !p.active) continue;
      total += 12.0 * (p.monthlyMarketingBudgetM + p.monthlyTechInvestmentM);
    }
    for (final m in state.movies) {
      if (!_inGroup(state, m.ownerCompanyId)) continue;
      if (m.phase == ProductionPhase.released ||
          m.phase == ProductionPhase.cancelled) {
        continue;
      }
      // v62 fix: use m.spentM (production spend), NOT m.totalCostM (which mixes marketing!)
      final remaining = m.budgetM - m.spentM;
      if (remaining > 0) total += remaining;
    }
    for (final s in state.series) {
      if (!_inGroup(state, s.ownerCompanyId) || s.status == 'cancelled') continue;
      final sn = s.currentSeason;
      if (sn == null || sn.phase == ProductionPhase.released || sn.phase == ProductionPhase.cancelled) continue;
      final remaining = sn.totalBudgetM - sn.spentM;
      if (remaining > 0) total += remaining;
    }
    return SimMath.round2(total);
  }

  static double _socialRemainingBuildCost(SocialPlatform s) {
    final order = SocialPlatformSystem.stageOrder;
    final idx = order.indexOf(s.stage);
    if (idx < 0) return 0;
    var total = 0.0;
    for (var i = idx; i < order.length; i++) {
      total += SocialPlatformSystem.stageCostM[order[i]] ?? 1.0;
    }
    return SimMath.round2(total);
  }

  /// One month of unavoidable operating obligations across the group.
  static double monthlyMandatoryObligationsM(WorldState state) {
    var total = 0.0;
    for (final c in _group(state)) {
      total += c.weeklyOverheadM * 4.33;
      for (final l in c.loans.where((l) => !l.isRepaid)) {
        total += l.balanceM * l.annualRate / 12.0;
      }
      for (final b in c.bonds.where((b) => !b.redeemed)) {
        total += b.faceValueM * b.couponRateAnnual / 12.0;
      }
    }
    for (final st in state.empire.gameStudios) {
      if (_inGroup(state, st.ownerCompanyId)) total += st.monthlyPayrollM + st.marketingBudgetMonthlyM;
    }
    for (final s in state.empire.socialPlatforms) {
      if (_inGroup(state, s.ownerCompanyId)) {
        total += s.marketingMonthlyM + s.creatorFundMonthlyM + s.moderationBudgetMonthlyM;
      }
    }
    for (final p in state.platforms) {
      if (_inGroup(state, p.ownerCompanyId) && p.active) {
        total += p.monthlyMarketingBudgetM + p.monthlyTechInvestmentM;
      }
    }
    for (final ch in state.cinemaChains) {
      if (_inGroup(state, ch.ownerCompanyId)) total += ch.screens * 0.0022 * 4.33;
    }
    return SimMath.round2(total);
  }

  static double _budgetRemaining(WorldState state, AssistantProfile p, String period) {
    final lim = p.limits;
    return switch (period) {
      'daily' => (lim.dailyLimitM - p.spentTodayM).clamp(0.0, lim.dailyLimitM),
      'weekly' => (lim.weeklyLimitM - p.spentWeekM).clamp(0.0, lim.weeklyLimitM),
      'monthly' => (lim.monthlyLimitM - p.spentMonthM).clamp(0.0, lim.monthlyLimitM),
      _ => (lim.annualLimitM - p.spentYearM - existingCommitmentsM(state, p))
          .clamp(0.0, lim.annualLimitM),
    };
  }

  static void _requestApproval(WorldState state, AssistantProfile profile, _Candidate c, String why) {
    final pending = state.empire.approvals.where((a) => a.isPending).length;
    if (pending >= maxApprovals) return;
    // Avoid duplicate requests for the same action+target.
    final dup = state.empire.approvals.any((a) =>
        a.isPending && a.role == profile.role && a.actionId == c.actionId && a.targetId == c.targetId);
    if (dup) return;
    final entKey = c.entityKey.isNotEmpty
        ? c.entityKey
        : (c.args['entityKey'] is String ? c.args['entityKey'] as String : '');
    final approval = AssistantApproval(
      id: state.empire.nextAssistantId(),
      role: profile.role,
      actionId: c.actionId,
      summary: c.summary,
      rationale: '${c.rationale} — $why',
      requestedDay: state.calendar.dayIndex,
      expiresDay: state.calendar.dayIndex + 21,
      costM: c.costM,
      commitmentM: c.commitmentM,
      recurringMonthlyM: c.recurringMonthlyM,
      requiredReserveM: profile.limits.minCashReserveM,
      maxAuthorizedCostM: SimMath.round2(c.costM > 0 ? c.costM * 1.1 : c.commitmentM),
      payerCompanyId: c.payerCompanyId,
      entityKey: entKey,
      permissionKey: c.permissionKey,
      expectedBenefitM: c.expectedBenefitM,
      targetId: c.targetId,
      args: c.args,
      status: 'pending',
    );
    state.empire.approvals.insert(0, approval);
    if (c.costM > 0 || c.commitmentM > 0 || c.recurringMonthlyM > 0) {
      AssistantBudgetEngine.reserve(
        state,
        payerCompanyId: c.payerCompanyId,
        ownerRoleId: profile.role.id,
        actionKey: 'appr_${approval.id}',
        immediateM: c.costM,
        futureCommitmentM: c.commitmentM,
        recurringMonthlyM: c.recurringMonthlyM,
        ttlDays: 21,
      );
    }
    if (state.empire.approvals.length > 60) {
      state.empire.approvals.removeRange(60, state.empire.approvals.length);
    }
  }

  static SimResult<AssistantApproval> approve(WorldState state, int approvalId) {
    final idx = state.empire.approvals.indexWhere((a) => a.id == approvalId);
    if (idx < 0) return const SimResult.failure('Approval request not found.');
    final a = state.empire.approvals[idx];
    if (!a.isPending) return const SimResult.failure('This request is no longer pending.');
    if (state.empire.emergencyStop) {
      return const SimResult.failure('Emergency stop is engaged. Release it before approving actions.');
    }
    final profile = state.empire.assistant(a.role);
    if (!profile.enabled || profile.mode == AssistantMode.off) {
      return SimResult.failure('${a.role.label} is switched off.');
    }
    final payerId = a.payerCompanyId.isNotEmpty
        ? a.payerCompanyId
        : (a.args['payer'] is String ? a.args['payer'] as String : state.playerCompanyId);
    // v62 fix: preserve FULL commitment, recurring, payer, entity & permission info!
    final c = _Candidate(
      actionId: a.actionId,
      category: _categoryForAction(a.actionId),
      summary: a.summary,
      rationale: a.rationale,
      payerCompanyId: payerId,
      costM: a.costM,
      commitmentM: a.commitmentM,
      recurringMonthlyM: a.recurringMonthlyM,
      expectedBenefitM: a.expectedBenefitM,
      targetId: a.targetId,
      entityKey: a.entityKey,
      permissionKey: a.permissionKey,
      args: a.args,
      reviewDays: 90,
    );
    // Explicit entity & permission revalidation before execution!
    final entGate = AssistantGovernance.checkEntityAndPermission(
      state,
      entityKey: c.entityKey,
      permissionKey: c.permissionKey,
      requireAutonomous: false,
    );
    if (!entGate.allowed) {
      AssistantBudgetEngine.releaseByKey(state, 'appr_${a.id}');
      a.status = 'rejected';
      return SimResult.failure('Cannot approve: ${entGate.reason}.');
    }
    final auth = _authorize(state, profile, c, excludeReservationKey: 'appr_${a.id}');
    if (!auth.allowed) {
      AssistantBudgetEngine.releaseByKey(state, 'appr_${a.id}');
      a.status = 'rejected';
      return SimResult.failure('Cannot approve: ${auth.reason}.');
    }
    final res = _executeAndRecord(state, profile, c);
    if (!res.ok) {
      AssistantBudgetEngine.releaseByKey(state, 'appr_${a.id}');
      a.status = 'expired';
      return SimResult.failure(res.error.isNotEmpty ? res.error : res.message);
    }
    AssistantBudgetEngine.consumeByKey(state, 'appr_${a.id}');
    a.status = 'approved';
    return SimResult.success(a, 'Approved: ${a.summary}');
  }

  static SimResult<AssistantApproval> reject(WorldState state, int approvalId) {
    final a = state.empire.approvals.where((a) => a.id == approvalId).firstOrNull;
    if (a == null) return const SimResult.failure('Approval request not found.');
    if (!a.isPending) return const SimResult.failure('This request is no longer pending.');
    a.status = 'rejected';
    AssistantBudgetEngine.releaseByKey(state, 'appr_${a.id}');
    final profile = state.empire.assistant(a.role);
    _record(
      state,
      profile,
      actionId: a.actionId,
      summary: a.summary,
      rationale: 'CEO rejected the recommendation.',
      expectedBenefitM: a.expectedBenefitM,
      expectedCostM: a.costM,
      status: AssistantActionStatus.rejected,
      targetId: a.targetId,
      reviewDay: 0,
    );
    return SimResult.success(a, 'Rejected: ${a.summary}');
  }

  static String _categoryForAction(String actionId) {
    if (actionId.contains('greenlight') || actionId.contains('found')) return 'production';
    if (actionId.contains('acquire') || actionId.contains('buy_chain')) return 'acquisition';
    if (actionId.contains('loan')) return 'loan';
    if (actionId.contains('market') || actionId.contains('expand')) return 'market_expansion';
    if (actionId.contains('price')) return 'price_change';
    return 'operating';
  }

  static void _record(
    WorldState state,
    AssistantProfile profile, {
    required String actionId,
    required String summary,
    required String rationale,
    required double expectedBenefitM,
    required double expectedCostM,
    required AssistantActionStatus status,
    required String targetId,
    required int reviewDay,
    double actualBenefitM = 0.0,
    double actualCostM = 0.0,
    String entityKey = '',
    String outcomeStatus = AssistantOutcomeStatus.pendingEvaluation,
    double baselineMetricValue = 0.0,
    String metricLabel = '',
  }) {
    profile.decisions.insert(
      0,
      AssistantDecision(
        id: state.empire.nextAssistantId(),
        role: profile.role,
        day: state.calendar.dayIndex,
        actionId: actionId,
        summary: summary,
        rationale: rationale,
        expectedBenefitM: expectedBenefitM,
        expectedCostM: expectedCostM,
        actualBenefitM: actualBenefitM,
        actualCostM: actualCostM,
        status: status,
        targetId: targetId,
        entityKey: entityKey,
        outcomeStatus: outcomeStatus,
        baselineMetricValue: baselineMetricValue,
        metricLabel: metricLabel,
        reviewDay: reviewDay,
      ),
    );
    if (profile.decisions.length > maxDecisionsPerRole) {
      profile.decisions.removeRange(maxDecisionsPerRole, profile.decisions.length);
    }
  }

  static SimResult<dynamic> _executeAndRecord(WorldState state, AssistantProfile profile, _Candidate c) {
    final payer = state.companyById(c.payerCompanyId) ?? state.playerCompany;
    final before = payer.cashM;
    final res = _execute(state, profile, c);
    final after = payer.cashM;
    final actualSpend = SimMath.round2(before - after > 0 ? before - after : 0.0);
    if (res.ok) {
      profile.spentTodayM = SimMath.round2(profile.spentTodayM + actualSpend);
      profile.spentWeekM = SimMath.round2(profile.spentWeekM + actualSpend);
      profile.spentMonthM = SimMath.round2(profile.spentMonthM + actualSpend);
      profile.spentYearM = SimMath.round2(profile.spentYearM + actualSpend);
      profile.lifetimeSpentM = SimMath.round2(profile.lifetimeSpentM + actualSpend);
      profile.lifetimeExpectedBenefitM = SimMath.round2(profile.lifetimeExpectedBenefitM + c.expectedBenefitM);
      profile.executedCount++;
      profile.consecutiveFailures = 0;
      if (c.actionId == 'movie_marketing' || c.actionId == 'game_marketing') {
        AssistantGovernance.recordMarketingRun(
          state,
          targetKey: '${c.actionId.startsWith('movie') ? 'movie' : 'game'}:${c.targetId}',
          roleId: profile.role.id,
          spendM: actualSpend,
          cooldownDays: 30,
        );
      }
      final valTarget = _targetIdOf(res.value);
      final targetId = res.value is int
          ? '${res.value}'
          : (valTarget.isNotEmpty ? valTarget : c.targetId);
      _record(
        state,
        profile,
        actionId: c.actionId,
        summary: c.summary,
        rationale: c.rationale,
        expectedBenefitM: c.expectedBenefitM,
        expectedCostM: c.costM,
        actualCostM: actualSpend,
        status: AssistantActionStatus.executed,
        targetId: targetId,
        entityKey: c.entityKey,
        outcomeStatus: AssistantOutcomeStatus.pendingEvaluation,
        baselineMetricValue: c.baselineMetricValue,
        metricLabel: c.metricLabel,
        reviewDay: state.calendar.dayIndex + c.reviewDays,
      );
    } else {
      profile.failedCount++;
      profile.consecutiveFailures++;
      if (profile.consecutiveFailures >= 3) {
        profile.cooldownUntilDay = state.calendar.dayIndex + 14;
      }
      _record(
        state,
        profile,
        actionId: c.actionId,
        summary: c.summary,
        rationale: '${c.rationale} — failed: ${res.error.isNotEmpty ? res.error : res.message}',
        expectedBenefitM: c.expectedBenefitM,
        expectedCostM: c.costM,
        status: AssistantActionStatus.failed,
        targetId: c.targetId,
        reviewDay: 0,
      );
    }
    return res;
  }

  static String _targetIdOf(dynamic value) {
    if (value is CompanyEntity) return value.id;
    if (value is MovieEntity) return '${value.id}';
    if (value is GameProject) return '${value.id}';
    if (value is GameStudio) return '${value.id}';
    if (value is SocialPlatform) return '${value.id}';
    if (value is List && value.isNotEmpty) return _targetIdOf(value.first);
    return '';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Candidate generation per role
  // ─────────────────────────────────────────────────────────────────────────

  static List<_Candidate> _gather(WorldState state, AssistantProfile profile) {
    switch (profile.role) {
      case AssistantRole.movieStudio:
        return _gatherMovie(state, profile);
      case AssistantRole.ott:
        return _gatherOtt(state, profile);
      case AssistantRole.gameStudio:
        return _gatherGame(state, profile);
      case AssistantRole.social:
        return _gatherSocial(state, profile);
      case AssistantRole.cinema:
        return _gatherCinema(state, profile);
      case AssistantRole.marketing:
        return _gatherMarketing(state, profile);
      case AssistantRole.finance:
        return _gatherFinance(state, profile);
      case AssistantRole.strategy:
        return _gatherStrategy(state, profile);
    }
  }

  static double _genreTrend(WorldState state, String genreId) =>
      state.economy.genreTrends[genreId] ?? 1.0;

  static String _pickMovieGenre(WorldState state, AssistantProfile profile) {
    final preferred = profile.preferredGenres
        .where((g) => ContentData.genres.any((d) => d.id == g))
        .toList();
    if (preferred.isNotEmpty) {
      preferred.sort((a, b) => _genreTrend(state, b).compareTo(_genreTrend(state, a)));
      return preferred.first;
    }
    final genres = ContentData.genres.map((g) => g.id).toList();
    genres.sort((a, b) => _genreTrend(state, b).compareTo(_genreTrend(state, a)));
    return genres.first;
  }

  static List<_Candidate> _gatherMovie(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    final movieEntKey = 'movie:${state.playerCompanyId}';
    if (!AssistantGovernance.checkEntityAndPermission(state, entityKey: movieEntKey, permissionKey: '', requireAutonomous: false).allowed &&
        AssistantGovernance.effectiveEntityMode(state, movieEntKey) == 'off') {
      return out;
    }
    final activeMovies = state.movies
        .where((m) => m.ownerCompanyId == state.playerCompanyId)
        .where((m) => m.phase != ProductionPhase.released && m.phase != ProductionPhase.cancelled)
        .length;
    final maxProjects = profile.limits.maxActiveProjects;
    final budgetRoom = _remainingProjectBudget(state, profile);
    if (activeMovies < maxProjects && budgetRoom > 4.0) {
      final genreId = _pickMovieGenre(state, profile);
      final marketId = profile.targetMarketId.isEmpty ? state.primaryMarketId : profile.targetMarketId;
      // Evaluate multiple production scales instead of always picking the largest!
      final candidateScales = [
        MovieScale.indie,
        MovieScale.mid,
        if (profile.strategy == 'blockbuster' || profile.limits.maxProjectBudgetM >= 95) MovieScale.event,
      ];
      ContentProposal? bestProp;
      double bestScore = -999999.0;
      for (final scale in candidateScales) {
        final def = ContentData.scaleDef(scale);
        final cap = SimMath.min(def.maxBudget, profile.limits.maxProjectBudgetM);
        final budget = SimMath.round2(SimMath.clamp(SimMath.min(budgetRoom, def.defaultBudget), def.minBudget, cap));
        if (budgetRoom < def.minBudget || cap < def.minBudget) continue;
        final prop = AssistantGovernance.buildResearchedMovieProposal(
          state,
          companyId: state.playerCompanyId,
          role: AssistantRole.movieStudio,
          entityKey: movieEntKey,
          kind: 'movie',
          genreId: genreId,
          marketId: marketId,
          scale: scale,
          budgetM: budget,
          targetAudience: profile.targetAudience,
        );
        if (prop == null || !prop.isCompleteForMovie) continue;
        final adj = (prop.expectedBaseM - prop.budgetM * 1.45) - prop.riskScore * prop.budgetM * 0.4;
        if (adj > bestScore) {
          bestScore = adj;
          bestProp = prop;
        }
      }
      if (bestProp != null && bestScore > -bestProp.budgetM * 0.15) {
        final netExp = SimMath.round2(bestProp.expectedBaseM - bestProp.budgetM * 1.35);
        out.add(_Candidate(
          actionId: 'movie_greenlight',
          category: 'production',
          summary: 'Greenlight "${bestProp.title}" (${bestProp.genreId}, ${bestProp.scaleId}, ${SimMath.formatMoney(bestProp.budgetM)})',
          rationale: bestProp.rationale,
          payerCompanyId: state.playerCompanyId,
          costM: SimMath.round2(bestProp.budgetM * 0.2),
          commitmentM: SimMath.round2(bestProp.budgetM * 0.8),
          expectedBenefitM: netExp > 1.0 ? netExp : SimMath.round2(bestProp.budgetM * 0.2),
          risk: bestProp.riskScore,
          targetId: '${bestProp.id}',
          entityKey: movieEntKey,
          permissionKey: AssistantPermission.createOriginalMovies,
          metricLabel: 'movie_profit_M',
          args: {
            'payer': state.playerCompanyId,
            'entityKey': movieEntKey,
            'proposalId': bestProp.id,
            'title': bestProp.title,
            'genreId': bestProp.genreId,
            'scale': bestProp.scaleId,
            'budget': bestProp.budgetM,
          },
          reviewDays: 400,
        ));
      }
    }
    // Marketing for unprotected films needing awareness (coordinated!)
    for (final m in state.movies) {
      if (m.ownerCompanyId != state.playerCompanyId) continue;
      if (AssistantGovernance.isMovieProtected(state, m)) continue;
      if (m.phase != ProductionPhase.ready && m.phase != ProductionPhase.postProduction) continue;
      if (m.marketing.awareness >= 0.72 || m.marketing.spendM >= m.budgetM * 0.65) continue;
      if (!AssistantGovernance.canRunMarketing(state, targetKey: 'movie:${m.id}', roleId: profile.role.id)) continue;
      final gap = (0.72 - m.marketing.awareness).clamp(0.05, 0.72);
      final desired = SimMath.round2(SimMath.clamp(m.budgetM * 0.12 + gap * 10.0, 0.5, profile.limits.maxTransactionM));
      out.add(_Candidate(
        actionId: 'movie_marketing',
        category: 'operating',
        summary: 'Fund ${SimMath.formatMoney(desired)} marketing for "${m.title}" (awareness ${(m.marketing.awareness * 100).round()}%)',
        rationale: 'Current awareness ${(m.marketing.awareness * 100).round()}% leaves opening-weekend upside; coordinated with Marketing.',
        payerCompanyId: state.playerCompanyId,
        costM: desired,
        expectedBenefitM: SimMath.round2(desired * (0.9 + gap * 1.4)),
        risk: 0.35,
        targetId: '${m.id}',
        entityKey: movieEntKey,
        permissionKey: AssistantPermission.manageMarketing,
        baselineMetricValue: m.marketing.awareness,
        metricLabel: 'awareness',
        args: {'payer': state.playerCompanyId, 'movieId': m.id, 'amount': desired},
        reviewDays: 120,
      ));
    }
    // Script marketplace acquisitions (matched to strategy genres).
    if (activeMovies < maxProjects) {
      final options = state.scriptMarket.where((s) => !s.ownedByPlayer).toList()
        ..sort((a, b) => (b.scriptQuality / (b.rightsCostM + 1)).compareTo(a.scriptQuality / (a.rightsCostM + 1)));
      if (options.isNotEmpty) {
        final s = options.first;
        if (s.rightsCostM <= profile.limits.maxTransactionM) {
          out.add(_Candidate(
            actionId: 'movie_option_script',
            category: 'licensing',
            summary: 'Option screenplay "${s.title}" for ${SimMath.formatMoney(s.rightsCostM)}',
            rationale: 'Script quality ${s.scriptQuality.round()}/100 at ${SimMath.formatMoney(s.rightsCostM)} fits upcoming slate needs.',
            payerCompanyId: state.playerCompanyId,
            costM: s.rightsCostM,
            expectedBenefitM: SimMath.round2(s.scriptQuality * 0.05 + s.rightsCostM * 0.3),
            risk: 0.25,
            targetId: '${s.id}',
            entityKey: movieEntKey,
            permissionKey: AssistantPermission.licenseMovies,
            args: {'payer': state.playerCompanyId, 'opportunityId': s.id},
            reviewDays: 60,
          ));
        }
      }
    }
    return out;
  }

  static double _remainingProjectBudget(WorldState state, AssistantProfile p) {
    const scope = 4; // project slots considered by the current slate
    return SimMath.round2(SimMath.clamp(
      SimMath.min(p.limits.maxProjectBudgetM * scope - existingCommitmentsM(state, p) * 0.5,
          _budgetRemaining(state, p, 'annual') * 0.5),
      0.0,
      p.limits.maxProjectBudgetM * 2,
    ));
  }

  static List<_Candidate> _gatherOtt(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    final platforms = state.platforms
        .where((p) => _inGroup(state, p.ownerCompanyId) && p.active)
        .toList();
    if (platforms.isEmpty) return out;
    platforms.sort((a, b) => b.totalPaidSubscribersM.compareTo(a.totalPaidSubscribersM));
    for (final plat in platforms) {
      final entKey = 'ott:${plat.id}';
      final entProf = state.v61.entityProfiles[entKey];
      final effMode = AssistantGovernance.effectiveEntityMode(state, entKey);
      if (effMode == 'off' || effMode == 'manual') continue;
      // v69: Record transparent 3-alternative comparison against Do Nothing!
      StreamingEmpireSystem.compareOttAlternatives(state, plat.id);
      final owner = state.companyById(plat.ownerCompanyId) ?? state.playerCompany;
      final originalsOnly = entProf?.hasPolicy('originals_only') ?? false;
      final preferLicensing = entProf?.hasPolicy('prefer_licensing') ?? false;
      final weeklyRetention = entProf?.hasPolicy('weekly_retention') ?? true;
      final autoRenewHits = entProf?.hasPolicy('auto_renew_hits') ?? true;
      final lowBudgetMode = entProf?.hasPolicy('low_budget_profitable') ?? false;
      final today = state.calendar.dayIndex;

      // 0a. Content drought scan (next 180 days): commission real original
      // movies & series early enough to fill slate gaps!
      final upcomingSlots = state.programmingSlots
          .where((sl) => sl.isActiveSchedule && sl.platformId == plat.id && sl.scheduledDay >= today && sl.scheduledDay <= today + 180)
          .length;
      final inProdMovies = state.movies
          .where((m) => m.ownerCompanyId == owner.id && m.releaseStrategy == ReleaseStrategy.directToOtt && m.phase != ProductionPhase.released && m.phase != ProductionPhase.cancelled)
          .length;
      final inProdSeries = state.series
          .where((s) => s.targetPlatformId == plat.id && s.status == 'active' && s.currentSeason != null && s.currentSeason!.phase == ProductionPhase.shooting)
          .length;
      final drought = upcomingSlots + inProdMovies + inProdSeries < 2;

      if (drought && !preferLicensing) {
        // v62: Researched Original OTT movie proposal (real director, cast, script!)
        if (AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.createOriginalMovies)) {
          final movScale = lowBudgetMode ? MovieScale.indie : MovieScale.mid;
          final movBudget = lowBudgetMode ? 8.0 : 24.0;
          final movGenre = _pickMovieGenre(state, profile);
          final marketId = _platformPrimaryMarket(state, plat);
          final prop = AssistantGovernance.buildResearchedMovieProposal(
            state,
            companyId: owner.id,
            role: AssistantRole.ott,
            entityKey: entKey,
            kind: 'ott_movie',
            genreId: movGenre,
            marketId: marketId,
            scale: movScale,
            budgetM: movBudget,
            platformId: plat.id,
            releaseOffsetDays: 145,
          );
          if (prop != null && prop.isCompleteForMovie) {
            out.add(_Candidate(
              actionId: 'ott_original_movie',
              category: 'production',
              summary: 'Commission original ${movGenre.toUpperCase()} movie "${prop.title}" for ${plat.name} (${SimMath.formatMoney(movBudget)})',
              rationale: '${prop.rationale} Fills 180d slate gap ($upcomingSlots scheduled).',
              payerCompanyId: owner.id,
              costM: SimMath.round2(movBudget * 0.25),
              commitmentM: movBudget,
              expectedBenefitM: SimMath.round2(movBudget * 1.45 + prop.expectedSubsImpactM * 8.0),
              risk: prop.riskScore,
              targetId: '${plat.id}',
              entityKey: entKey,
              permissionKey: AssistantPermission.createOriginalMovies,
              baselineMetricValue: plat.totalPaidSubscribersM,
              metricLabel: 'ott_subs_M',
              args: {
                'payer': owner.id,
                'platformId': plat.id,
                'entityKey': entKey,
                'proposalId': prop.id,
                'title': prop.title,
                'genreId': movGenre,
                'scale': movScale.id,
                'budget': movBudget,
              },
              reviewDays: 240,
            ));
          }
        }
        // Original OTT series (respects createSeries permission!)
        if (AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.createSeries)) {
          final epCount = lowBudgetMode ? 6 : 8;
          final epBudget = lowBudgetMode ? 1.2 : 2.2;
          final serTotal = SimMath.round2(epCount * epBudget);
          final serGenre = _pickMovieGenre(state, profile);
          out.add(_Candidate(
            actionId: 'ott_original_series',
            category: 'production',
            summary: 'Commission $epCount-ep original series for ${plat.name} (${SimMath.formatMoney(serTotal)})',
            rationale: 'Multi-episode series drive weekly retention (churn ${(plat.currentChurnRateMonthly * 100).toStringAsFixed(1)}%) and fill 180d slate gap.',
            payerCompanyId: owner.id,
            costM: SimMath.round2(serTotal * 0.25),
            commitmentM: serTotal,
            expectedBenefitM: SimMath.round2(serTotal * 1.65 + plat.totalPaidSubscribersM * 0.4),
            risk: 0.32,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.createSeries,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {
              'payer': owner.id,
              'platformId': plat.id,
              'entityKey': entKey,
              'title': '${_movieTitle(state, serGenre)} Series',
              'genreId': serGenre,
              'episodes': epCount,
              'budgetPerEp': epBudget,
              'weekly': weeklyRetention,
            },
            reviewDays: 270,
          ));
        }
      }

      // 0b. v65: Auto-renew ONLY when profitability, retention, talent & value justify it!
      if (autoRenewHits && AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.renewSeries)) {
        final renewable = state.series.where((s) {
          if (s.targetPlatformId != plat.id || s.status == 'cancelled') return false;
          final sn = s.currentSeason;
          if (sn == null || sn.phase != ProductionPhase.released || !sn.allEpisodesAired) return false;
          return StreamingEmpireSystem.evaluateSeriesRenewal(state, s.id).shouldRenew;
        }).toList();
        if (renewable.isNotEmpty) {
          final s = renewable.first;
          final prev = s.currentSeason!;
          final eval = StreamingEmpireSystem.evaluateSeriesRenewal(state, s.id);
          final estUpfront = SimMath.round2(eval.expectedSeasonCostM * 0.25);
          out.add(_Candidate(
            actionId: 'ott_renew_series',
            category: 'renewal',
            summary: 'Renew "${s.title}" Season ${prev.seasonNumber + 1} for ${plat.name}',
            rationale: eval.reason,
            payerCompanyId: owner.id,
            costM: estUpfront,
            commitmentM: eval.expectedSeasonCostM,
            expectedBenefitM: eval.expectedSubValueM,
            risk: 0.22,
            targetId: '${s.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.renewSeries,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {'payer': owner.id, 'seriesId': s.id, 'entityKey': entKey},
            reviewDays: 180,
          ));
        }
      }

      // 0c. v62 fix: Schedule DELIVERED ready originals strictly onto their OWN target platform!
      final readyDirectMovies = state.movies.where((m) =>
          m.ownerCompanyId == owner.id &&
          m.phase == ProductionPhase.ready &&
          m.releaseStrategy == ReleaseStrategy.directToOtt &&
          (m.directOttPlatformId == plat.id || m.directOttPlatformId == 0) &&
          !AssistantGovernance.isMovieProtected(state, m) &&
          !state.programmingSlots.any((sl) => sl.isActiveSchedule && sl.sourceType == ProgrammingSourceType.movie && sl.productionId == m.id)).toList();
      if (readyDirectMovies.isNotEmpty) {
        final rm = readyDirectMovies.first;
        out.add(_Candidate(
          actionId: 'ott_schedule_premiere',
          category: 'operating',
          summary: 'Schedule premiere of delivered original "${rm.title}" on ${plat.name}',
          rationale: 'Movie is completed and targeted for ${plat.name}; zero free-content bypass.',
          payerCompanyId: owner.id,
          costM: 0.0,
          expectedBenefitM: SimMath.round2(4.0 + rm.qualityOverall * 0.08),
          risk: 0.08,
          targetId: '${rm.id}',
          entityKey: entKey,
          permissionKey: AssistantPermission.changeReleaseDates,
          baselineMetricValue: plat.totalPaidSubscribersM,
          metricLabel: 'ott_subs_M',
          args: {'payer': owner.id, 'platformId': plat.id, 'movieId': rm.id, 'day': today + 14},
          reviewDays: 60,
        ));
      }

      // 1. Expand into the most attractive unlaunched market.
      final candidates = plat.territories.values.where((t) => !t.launched).toList();
      if (candidates.isNotEmpty && EraSystem.isAvailable(state, BusinessLine.ottPlatform)) {
        candidates.sort((a, b) {
          final ma = MarketsData.byId(a.marketId);
          final mb = MarketsData.byId(b.marketId);
          return (mb.addressableOttHouseholdsM * mb.affordabilityIndex)
              .compareTo(ma.addressableOttHouseholdsM * ma.affordabilityIndex);
        });
        final t = candidates.first;
        final m = MarketsData.byId(t.marketId);
        if (m.id == t.marketId) {
          final estCost = 6.0;
          final reachable = m.addressableOttHouseholdsM * 0.045;
          final benefit = SimMath.round2(reachable * 9.5 * 12 * 0.55);
          out.add(_Candidate(
            actionId: 'ott_launch_market',
            category: 'market_expansion',
            summary: 'Launch ${plat.name} in ${m.name}',
            rationale: '${m.shortName} has ${m.addressableOttHouseholdsM.toStringAsFixed(1)}M addressable streaming households '
                'and affordability index ${m.affordabilityIndex.toStringAsFixed(2)}.',
            payerCompanyId: owner.id,
            costM: estCost,
            expectedBenefitM: benefit,
            risk: 0.4,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.expandMarkets,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {'payer': owner.id, 'entityKey': entKey, 'platformId': plat.id, 'marketId': m.id, 'localization': 2.5},
            reviewDays: 180,
          ));
        }
      }
      // 2. Upgrade technology.
      if (plat.techLevel < 10) {
        final cost = SimMath.round2(8.0 + plat.techLevel * 6.5);
        out.add(_Candidate(
          actionId: 'ott_tech_upgrade',
          category: 'operating',
          summary: 'Upgrade ${plat.name} streaming technology to level ${plat.techLevel + 1}',
          rationale: 'Recommendations and delivery reliability improve retention across ${plat.totalPaidSubscribersM.toStringAsFixed(1)}M subscribers.',
          payerCompanyId: owner.id,
          costM: cost,
          expectedBenefitM: SimMath.round2(2.2 + plat.totalPaidSubscribersM * 0.22),
          risk: 0.25,
          targetId: '${plat.id}',
          entityKey: entKey,
          permissionKey: AssistantPermission.upgradeTech,
          baselineMetricValue: plat.currentChurnRateMonthly,
          metricLabel: 'churn_rate',
          args: {'payer': owner.id, 'entityKey': entKey, 'platformId': plat.id},
          reviewDays: 180,
        ));
      }
      // 3. Acquire a catalog movie/series with a legitimate NON-EXCLUSIVE regional license (unless originals_only).
      if (originalsOnly) continue;
      final expiring = state.contracts
          .where((c) =>
              c.active &&
              c.licenseePlatformId == plat.id &&
              c.expiryDay > today &&
              c.expiryDay <= today + 60)
          .toList();
      if (expiring.isNotEmpty && AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.renewRights)) {
        final ctr = expiring.first;
        final titleObj = state.titleById(ctr.titleId);
        if (titleObj != null && titleObj.quality >= 58) {
          final estFee = SimMath.round2(1.0 + titleObj.quality * 0.045);
          if (estFee <= profile.limits.maxTransactionM) {
            out.add(_Candidate(
              actionId: 'ott_renew_rights',
              category: 'licensing',
              summary: 'Renew catalog rights for "${titleObj.title}" on ${plat.name}',
              rationale: 'License expires in ${ctr.expiryDay - today}d; title quality ${titleObj.quality.round()}/100 supports retention.',
              payerCompanyId: owner.id,
              costM: estFee,
              expectedBenefitM: SimMath.round2(estFee * 1.25),
              risk: 0.18,
              targetId: '${ctr.id}',
              entityKey: entKey,
              permissionKey: AssistantPermission.renewRights,
              baselineMetricValue: plat.totalPaidSubscribersM,
              metricLabel: 'ott_subs_M',
              args: {'payer': owner.id, 'entityKey': entKey, 'contractId': ctr.id, 'platformId': plat.id},
              reviewDays: 120,
            ));
          }
        }
      }
      if (drought && AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.commissionContent)) {
        final indies = CommissionSystem.eligibleProducers(state, owner.id)
            .where((c) => !c.isPlayer && c.id != owner.id)
            .toList();
        if (indies.isNotEmpty) {
          final prod = indies.first;
          final commGenre = _pickMovieGenre(state, profile);
          final commBudget = lowBudgetMode ? 7.0 : 12.0;
          out.add(_Candidate(
            actionId: 'ott_commission_movie',
            category: 'production',
            summary: 'Commission independent ${commGenre.toUpperCase()} movie from ${prod.name} for ${plat.name}',
            rationale: 'Independent commission fills upcoming slate gap via ${prod.name} without pulling internal studio crews.',
            payerCompanyId: owner.id,
            costM: SimMath.round2(commBudget * 0.25),
            commitmentM: commBudget,
            expectedBenefitM: SimMath.round2(commBudget * 1.25),
            risk: 0.34,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.commissionContent,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {
              'payer': owner.id,
              'entityKey': entKey,
              'platformId': plat.id,
              'producerId': prod.id,
              'title': _movieTitle(state, commGenre),
              'genreId': commGenre,
              'scale': lowBudgetMode ? MovieScale.micro.id : MovieScale.indie.id,
              'budget': commBudget,
              'deadline': today + 150,
            },
            reviewDays: 210,
          ));
        }
      }
      final licensedIds = state.contracts
          .where((c) => c.licenseePlatformId == plat.id && (c.expiryDay == 0 || c.expiryDay > state.calendar.dayIndex))
          .map((c) => c.titleId)
          .toSet();
      final availableSeries = state.titles
          .where((t) =>
              StreamingEmpireSystem.isSeriesTitle(t) &&
              !licensedIds.contains(t.id) &&
              !_inGroup(state, t.ownerCompanyId) &&
              t.isDelivered &&
              t.quality >= 55)
          .toList()
        ..sort((a, b) => b.audienceDemand.compareTo(a.audienceDemand));
      if (availableSeries.isNotEmpty && AssistantGovernance.isPermissionAllowed(state, entKey, AssistantPermission.licenseSeries)) {
        final ts = availableSeries.first;
        final fee = SimMath.round2(1.5 + ts.quality * 0.06 + ts.audienceDemand * 0.025);
        if (fee <= profile.limits.maxTransactionM) {
          out.add(_Candidate(
            actionId: 'ott_license_series',
            category: 'licensing',
            summary: 'License series "${ts.title}" (non-exclusive) for ${plat.name} (${SimMath.formatMoney(fee)})',
            rationale: 'Multi-episode catalog demand ${ts.audienceDemand.round()}/100 boosts ongoing viewing hours.',
            payerCompanyId: owner.id,
            costM: fee,
            expectedBenefitM: SimMath.round2(fee * 1.4),
            risk: 0.28,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.licenseSeries,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {'payer': owner.id, 'entityKey': entKey, 'platformId': plat.id, 'titleId': ts.id, 'fee': fee},
            reviewDays: 120,
          ));
        }
      }
      final available = state.titles
          .where((t) =>
              !StreamingEmpireSystem.isSeriesTitle(t) &&
              !licensedIds.contains(t.id) &&
              !_inGroup(state, t.ownerCompanyId) &&
              t.isDelivered &&
              t.quality >= 55)
          .toList()
        ..sort((a, b) => b.audienceDemand.compareTo(a.audienceDemand));
      if (available.isNotEmpty) {
        final t = available.first;
        final fee = SimMath.round2(1.2 + t.quality * 0.055 + t.audienceDemand * 0.02);
        if (fee <= profile.limits.maxTransactionM) {
          out.add(_Candidate(
            actionId: 'ott_license_title',
            category: 'licensing',
            summary: 'License "${t.title}" (non-exclusive) for ${plat.name} (${SimMath.formatMoney(fee)})',
            rationale: 'Catalog title demand ${t.audienceDemand.round()}/100 and quality ${t.quality.round()}/100 '
                'supports subscriber retention in ${MarketsData.byId(_platformPrimaryMarket(state, plat)).shortName}.',
            payerCompanyId: owner.id,
            costM: fee,
            expectedBenefitM: SimMath.round2(fee * 1.45 + t.quality * 0.03),
            risk: 0.3,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.licenseMovies,
            baselineMetricValue: plat.totalPaidSubscribersM,
            metricLabel: 'ott_subs_M',
            args: {'payer': owner.id, 'entityKey': entKey, 'platformId': plat.id, 'titleId': t.id, 'fee': fee},
            reviewDays: 120,
          ));
        }
      }
      // 4. Subscription price optimisation (no direct cost).
      final stdPlan = plat.plans.where((p) => p.type == SubscriptionPlanType.standard).firstOrNull;
      if (stdPlan != null && plat.currentChurnRateMonthly > 0.001) {
        final churn = plat.currentChurnRateMonthly;
        final newPrice = churn > 0.06
            ? SimMath.round2(SimMath.clamp(stdPlan.monthlyPriceUsd * 0.92, 6.99, 24.99))
            : (churn < 0.035
                ? SimMath.round2(SimMath.clamp(stdPlan.monthlyPriceUsd * 1.05, 6.99, 24.99))
                : stdPlan.monthlyPriceUsd);
        if ((newPrice - stdPlan.monthlyPriceUsd).abs() >= 0.5) {
          final raising = newPrice > stdPlan.monthlyPriceUsd;
          out.add(_Candidate(
            actionId: 'ott_price_adjust',
            category: 'price_change',
            summary: '${raising ? 'Raise' : 'Lower'} ${plat.name} Standard plan to \$${newPrice.toStringAsFixed(2)}',
            rationale: 'Monthly churn is ${(churn * 100).toStringAsFixed(1)}%; '
                '${raising ? 'pricing power is strong' : 'a lower price protects the subscriber base'}.',
            payerCompanyId: owner.id,
            expectedBenefitM: SimMath.round2(plat.totalPaidSubscribersM * (raising ? 0.55 : 0.3)),
            risk: raising ? 0.45 : 0.2,
            targetId: '${plat.id}',
            entityKey: entKey,
            permissionKey: AssistantPermission.managePrices,
            baselineMetricValue: plat.currentSubRevenueMonthlyM,
            metricLabel: 'ott_monthly_rev_M',
            args: {
              'payer': owner.id,
              'entityKey': entKey,
              'platformId': plat.id,
              'planType': stdPlan.type.id,
              'price': newPrice,
              'active': true,
            },
            reviewDays: 90,
          ));
        }
      }
    }
    return out;
  }

  static List<_Candidate> _gatherGame(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    if (!EraSystem.isAvailable(state, BusinessLine.gameStudio)) return out;
    final studios = state.empire.gameStudios
        .where((s) => _inGroup(state, s.ownerCompanyId))
        .toList();
    if (studios.isEmpty) return out;

    for (final studio in studios) {
      final owner = state.companyById(studio.ownerCompanyId);
      if (owner == null) continue;
      final gEntKey = 'game_studio:${studio.id}';
      if (AssistantGovernance.effectiveEntityMode(state, gEntKey) == 'off') continue;
      final active = state.empire.gameProjects
          .where((p) => p.studioId == studio.id && p.stage.isPreLaunch && !p.cancelled)
          .length;
      final maxConcurrent = studio.tier == GameStudioTier.indie ? 1 : (studio.tier == GameStudioTier.mobile ? 2 : 3);
      final slotCap = SimMath.min(maxConcurrent, profile.limits.maxActiveProjects).toInt();
      if (active < slotCap && profile.limits.maxActiveProjects > 0) {
        final topGenre = _pickGameGenre(state, profile);
        final scope = switch (studio.tier) {
          GameStudioTier.indie => 'small',
          GameStudioTier.mobile => 'small',
          GameStudioTier.midSize => 'medium',
          GameStudioTier.aaa => 'large',
        };
        final ceiling = SimMath.min(profile.limits.maxProjectBudgetM, profile.limits.maxTransactionM);
        final available = _remainingProjectBudget(state, profile);
        final cap = SimMath.min(ceiling, available);
        // v62: Evaluate MULTIPLE distinct genres & budget tiers (not just 1 genre!)
        final genreOptions = <GameGenre>{
          topGenre,
          GameGenre.action,
          GameGenre.puzzle,
          GameGenre.rpg,
        }.toList();
        GameProjectSpec? bestSpec;
        GameForecast? bestFc;
        double bestAdj = -999999.0;
        for (final g in genreOptions) {
          final platforms = _pickPlatforms(studio.tier, g);
          final minBudget = GameStudioSystem.minBudgetM(studio.tier, g, platforms.length);
          if (cap < minBudget) continue;
          final candidateBudgets = <double>{
            SimMath.round2(minBudget * 1.15),
            SimMath.round2(SimMath.clamp(minBudget * 1.85, minBudget, cap)),
            SimMath.round2(SimMath.clamp(cap * 0.68, minBudget, cap)),
          }.where((b) => b >= minBudget && b <= cap && b <= profile.limits.maxProjectBudgetM).toList();
          final team = SimMath.min(studio.staff, GameStudioSystem.recommendedTeamSize(studio.tier, scope)).toInt();
          final mon = _pickMonetization(studio.tier, g);
          final franId = _matchingFranchiseId(state, g.id);
          for (final b in candidateBudgets) {
            final spec = GameProjectSpec(
              title: _gameTitle(state, g.label),
              genreId: g.id,
              platforms: platforms,
              monetization: mon,
              budgetM: b,
              teamSize: SimMath.max(1, team).toInt(),
              engineId: b >= 25 ? 'unreal_like' : studio.engineId,
              scope: b >= minBudget * 2.5 && studio.tier != GameStudioTier.indie ? 'medium' : scope,
              storyFocus: g == GameGenre.rpg || g == GameGenre.adventure ? 70 : 52,
              playabilityFocus: 64,
              techFocus: g == GameGenre.openWorld || g == GameGenre.multiplayer ? 66 : 56,
              marketingBudgetM: 0,
              isLiveService: mon != GameMonetization.premium,
              franchiseId: franId,
            );
            final fc = GameStudioSystem.forecast(state, studio, spec);
            final adj = (fc.expectedLifetimeRevenueM - fc.productionCostM) - fc.riskScore * b * 0.45;
            if (adj > bestAdj) {
              bestAdj = adj;
              bestSpec = spec;
              bestFc = fc;
            }
          }
        }
        if (bestSpec != null && bestFc != null) {
          final benefit = SimMath.round2(
              SimMath.clamp(bestFc.expectedLifetimeRevenueM - bestFc.productionCostM, -bestSpec.budgetM, bestSpec.budgetM * 2.4));
          out.add(_Candidate(
            actionId: 'game_greenlight',
            category: 'production',
            summary: 'Greenlight "${bestSpec.title}" (${bestSpec.genreId}, ${bestSpec.monetization.label}, ${SimMath.formatMoney(bestSpec.budgetM)}) at ${studio.name}',
            rationale: 'Best risk-adjusted concept across ${genreOptions.length} genres: quality ${bestFc.expectedQuality.round()}/100, expected rev ${SimMath.formatMoney(bestFc.expectedLifetimeRevenueM)} (risk ${(bestFc.riskScore * 100).round()}%).',
            payerCompanyId: owner.id,
            costM: 0.0,
            commitmentM: bestSpec.budgetM,
            expectedBenefitM: benefit,
            risk: bestFc.riskScore,
            targetId: '${studio.id}',
            entityKey: gEntKey,
            permissionKey: AssistantPermission.developGames,
            metricLabel: 'game_net_M',
            args: {
              'payer': owner.id,
              'entityKey': gEntKey,
              'studioId': studio.id,
              'title': bestSpec.title,
              'genreId': bestSpec.genreId,
              'platforms': bestSpec.platforms,
              'monetization': bestSpec.monetization.id,
              'budget': bestSpec.budgetM,
              'teamSize': bestSpec.teamSize,
              'engineId': bestSpec.engineId,
              'scope': bestSpec.scope,
              'storyFocus': bestSpec.storyFocus,
              'playabilityFocus': bestSpec.playabilityFocus,
              'techFocus': bestSpec.techFocus,
              'liveService': bestSpec.isLiveService,
              'franchiseId': bestSpec.franchiseId,
            },
            reviewDays: 540,
          ));
        }
      }

      // Studio upgrades: tech (only when studio has >=1 shipped game or low tech).
      if (studio.techLevel < 10 && (studio.techLevel < 3 || studio.gamesShipped > 0)) {
        final cost = SimMath.round2(4.0 + studio.techLevel * 3.5);
        out.add(_Candidate(
          actionId: 'game_tech_upgrade',
          category: 'operating',
          summary: 'Upgrade ${studio.name} technology to level ${studio.techLevel + 1}',
          rationale: 'Better engine tooling raises expected game quality by ~1.4 points per level.',
          payerCompanyId: owner.id,
          costM: cost,
          expectedBenefitM: SimMath.round2(cost * 1.25),
          risk: 0.2,
          targetId: '${studio.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.upgradeTech,
          args: {'payer': owner.id, 'entityKey': gEntKey, 'studioId': studio.id},
          reviewDays: 180,
        ));
      }
    }

    for (final p in state.empire.gameProjects) {
      if (!_inGroup(state, p.ownerCompanyId)) continue;
      if (p.cancelled) continue;
      final owner = state.companyById(p.ownerCompanyId);
      if (owner == null) continue;
      final gEntKey = 'game_studio:${p.studioId}';
      if (AssistantGovernance.effectiveEntityMode(state, gEntKey) == 'off') continue;
      // QA passes near launch.
      if (p.stage.isPreLaunch && p.stage.index >= GameProjectStage.beta.index && p.bugLevel > 12) {
        final cost = SimMath.round2(0.8 + p.budgetM * 0.035 + p.teamSize * 0.01);
        out.add(_Candidate(
          actionId: 'game_qa',
          category: 'operating',
          summary: 'Order a QA pass on "${p.title}" (bugs ${p.bugLevel.round()}%)',
          rationale: 'Shipping with unresolved defects lowers review scores and increases refunds.',
          payerCompanyId: owner.id,
          costM: cost,
          expectedBenefitM: SimMath.round2(cost * 1.35 + p.bugLevel * 0.03),
          risk: 0.15,
          targetId: '${p.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.developGames,
          args: {'payer': owner.id, 'entityKey': gEntKey, 'projectId': p.id},
          reviewDays: 60,
        ));
      }
      // Marketing push (coordinated to prevent duplicate campaigns!).
      if ((p.stage.isLive || p.stage == GameProjectStage.releasePrep) &&
          p.hype < 55 &&
          AssistantGovernance.canRunMarketing(state, targetKey: 'game:${p.id}', roleId: profile.role.id)) {
        final gap = (60.0 - p.hype).clamp(5.0, 60.0);
        final target = SimMath.round2(SimMath.clamp(gap * 0.08 + p.budgetM * 0.06, 0.5, profile.limits.maxTransactionM));
        if (target > 0.3 && p.marketingSpendM < p.budgetM * 0.4) {
          out.add(_Candidate(
            actionId: 'game_marketing',
            category: 'operating',
            summary: 'Spend ${SimMath.formatMoney(target)} marketing on "${p.title}"',
            rationale: 'Hype is ${p.hype.round()}/100; coordinated pre-launch/live-ops acquisition.',
            payerCompanyId: owner.id,
            costM: target,
            expectedBenefitM: SimMath.round2(target * 1.35),
            risk: 0.35,
            targetId: '${p.id}',
            entityKey: gEntKey,
            permissionKey: AssistantPermission.manageMarketing,
            baselineMetricValue: p.lifetimeRevenueM,
            metricLabel: 'game_rev_M',
            args: {'payer': owner.id, 'entityKey': gEntKey, 'projectId': p.id, 'amount': target},
            reviewDays: 90,
          ));
        }
      }
      // Cancel doomed projects bleeding beyond budget.
      if (p.stage.isPreLaunch && p.spentM >= p.budgetM * 1.05 && p.qualityOverall < 46) {
        out.add(_Candidate(
          actionId: 'game_cancel',
          category: 'operating',
          summary: 'Cancel "${p.title}" (over budget, quality ${p.qualityOverall.round()}/100)',
          rationale: 'Sunk cost is already ${SimMath.formatMoney(p.spentM)}; further spending shows poor expected return.',
          payerCompanyId: owner.id,
          expectedBenefitM: SimMath.round2(p.budgetM * 0.25),
          risk: 0.1,
          targetId: '${p.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.cancelProjects,
          args: {'payer': owner.id, 'entityKey': gEntKey, 'projectId': p.id},
          reviewDays: 30,
        ));
      }
      // v62.1: Negotiate publishing agreement or ship DLC on hit live games.
      if (p.stage.isPreLaunch &&
          p.budgetM >= 12.0 &&
          GamePublishingSystem.dealForProject(state, p.id) == null &&
          AssistantGovernance.isPermissionAllowed(state, gEntKey, AssistantPermission.publishGames)) {
        out.add(_Candidate(
          actionId: 'game_publish_deal',
          category: 'licensing',
          summary: 'Sign internal publishing agreement for "${p.title}"',
          rationale: 'Structured storefront distribution terms for ${p.platforms.join("/")} release.',
          payerCompanyId: owner.id,
          expectedBenefitM: SimMath.round2(p.budgetM * 0.25),
          risk: 0.12,
          targetId: '${p.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.publishGames,
          args: {
            'payer': owner.id,
            'entityKey': gEntKey,
            'projectId': p.id,
            'advance': SimMath.round2(p.budgetM * 0.2),
            'revSharePct': 18.0,
          },
          reviewDays: 180,
        ));
      }
      final existingDeal = GamePublishingSystem.dealForProject(state, p.id);
      if (p.stage.isLive &&
          p.unitsSoldM >= 0.3 &&
          p.userScore >= 60 &&
          (existingDeal?.dlcCount ?? 0) < 3 &&
          p.revenueThisMonthM >= p.serverCostM * 0.25) {
        final dlcCost = SimMath.round2(SimMath.clamp(p.budgetM * 0.15, 1.0, 12.0));
        out.add(_Candidate(
          actionId: 'game_dlc',
          category: 'production',
          summary: 'Release expansion DLC for "${p.title}" (${SimMath.formatMoney(dlcCost)})',
          rationale: '${p.unitsSoldM.toStringAsFixed(2)}M copies sold with ${p.userScore.round()}/100 player score supports paid expansion.',
          payerCompanyId: owner.id,
          costM: dlcCost,
          expectedBenefitM: SimMath.round2(dlcCost * 1.45),
          risk: 0.25,
          targetId: '${p.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.developGames,
          baselineMetricValue: p.lifetimeRevenueM,
          metricLabel: 'game_rev_M',
          args: {
            'payer': owner.id,
            'entityKey': gEntKey,
            'projectId': p.id,
            'dlcTitle': '${p.title}: Expansion ${(existingDeal?.dlcCount ?? 0) + 1}',
            'cost': dlcCost,
          },
          reviewDays: 90,
        ));
      }
      // v62 fix: NEVER retire a profitable live-service game merely because of age!
      final monthlyProfit = p.revenueThisMonthM - p.serverCostM * 0.25;
      if (p.stage == GameProjectStage.liveOps && p.liveServiceMonths >= 6 && p.mauM < 0.08 && monthlyProfit < 0.0) {
        out.add(_Candidate(
          actionId: 'game_retire',
          category: 'operating',
          summary: 'Retire unprofitable live-service game "${p.title}" (${p.mauM.toStringAsFixed(2)}M MAU)',
          rationale: 'Operating below break-even (${SimMath.formatMoney(monthlyProfit)}/mo) with declining retention.',
          payerCompanyId: owner.id,
          expectedBenefitM: SimMath.round2(0.5),
          risk: 0.05,
          targetId: '${p.id}',
          entityKey: gEntKey,
          permissionKey: AssistantPermission.retireGames,
          args: {'payer': owner.id, 'entityKey': gEntKey, 'projectId': p.id},
          reviewDays: 30,
        ));
      }
    }
    return out;
  }

  static GameGenre _pickGameGenre(WorldState state, AssistantProfile profile) {
    final prefs = profile.preferredGenres
        .map((id) => GameGenre.values.where((g) => g.id == id))
        .expand((e) => e)
        .toList();
    final pool = prefs.isNotEmpty ? prefs : GameGenre.values;
    final scored = pool.toList()
      ..sort((a, b) {
        final sa = a.demandMult + _genreTrend(state, _movieGenreForGame(a)) * 0.3;
        final sb = b.demandMult + _genreTrend(state, _movieGenreForGame(b)) * 0.3;
        return sb.compareTo(sa);
      });
    return scored.first;
  }

  static String _movieGenreForGame(GameGenre g) => switch (g) {
        GameGenre.action || GameGenre.openWorld || GameGenre.fighting => 'action',
        GameGenre.adventure || GameGenre.platformer => 'fantasy',
        GameGenre.horror => 'horror',
        GameGenre.rpg || GameGenre.strategy || GameGenre.simulation => 'scifi',
        GameGenre.sports || GameGenre.racing => 'action',
        GameGenre.multiplayer || GameGenre.puzzle || GameGenre.casual => 'comedy',
      };

  static List<String> _pickPlatforms(GameStudioTier tier, GameGenre genre) {
    switch (tier) {
      case GameStudioTier.indie:
        return genre == GameGenre.puzzle || genre == GameGenre.casual
            ? const ['android', 'ios']
            : const ['pc'];
      case GameStudioTier.mobile:
        return const ['android', 'ios'];
      case GameStudioTier.midSize:
        return const ['android', 'ios', 'pc'];
      case GameStudioTier.aaa:
        return genre == GameGenre.openWorld || genre == GameGenre.action
            ? const ['pc', 'console', 'cloud']
            : const ['pc', 'console'];
    }
  }

  static GameMonetization _pickMonetization(GameStudioTier tier, GameGenre genre) {
    if (tier == GameStudioTier.mobile) {
      return genre == GameGenre.casual || genre == GameGenre.puzzle
          ? GameMonetization.adSupported
          : GameMonetization.freeToPlay;
    }
    if (tier == GameStudioTier.indie && (genre == GameGenre.casual || genre == GameGenre.puzzle)) {
      return GameMonetization.freeToPlay;
    }
    return GameMonetization.premium;
  }

  static int _matchingFranchiseId(WorldState state, String gameGenreId) {
    final mappedMovieGenre = _movieGenreForGame(GameGenre.fromId(gameGenreId));
    for (final f in state.franchises) {
      if (f.ownerCompanyId != state.playerCompanyId) continue;
      if (state.v62.protections.protectedFranchiseIds.contains(f.id)) continue;
      // v62 fix: require genuine genre alignment AND strong fanbase, never blindly pick action!
      if (f.primaryGenreId == mappedMovieGenre && f.commercialValueM > 40 && f.fanbaseScore >= 52) {
        return f.id;
      }
    }
    return 0;
  }

  static String _movieTitle(WorldState state, String genreId) {
    final rng = SeededRng(state: state.rng.state ^ genreId.hashCode);
    final prefix = rng.pick(NamePools.rivalMoviePrefixes);
    final noun = rng.pick(NamePools.rivalMovieNouns);
    return '$prefix $noun';
  }

  static String _gameTitle(WorldState state, String genreLabel) {
    // Preview RNG: candidate enumeration must not mutate the simulation RNG.
    final rng = SeededRng(state: state.rng.state);
    final prefix = rng.pick(NamePools.rivalMoviePrefixes);
    final noun = rng.pick(NamePools.rivalMovieNouns);
    return '$prefix $noun: ${genreLabel.split(' ').first} Saga';
  }

  static List<_Candidate> _gatherSocial(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    if (!EraSystem.isAvailable(state, BusinessLine.socialPlatform)) return out;
    final playerPlatforms = state.empire.socialPlatforms
        .where((p) => _inGroup(state, p.ownerCompanyId))
        .toList();
    if (playerPlatforms.isEmpty && profile.limits.maxActiveProjects > 0) {
      final category = _pickSocialCategory(profile);
      final market = _pickSocialMarket(state, profile);
      out.add(_Candidate(
        actionId: 'social_found',
        category: 'production',
        summary: 'Build a new ${category.label} platform in ${MarketsData.byId(market).name}',
        rationale: 'No owned social platform exists yet; ${MarketsData.byId(market).shortName} offers '
            '${MarketsData.byId(market).populationMillions.toStringAsFixed(0)}M people with '
            '${(MarketsData.byId(market).streamingAdoption * 100).round()}% streaming adoption.',
        payerCompanyId: state.playerCompanyId,
        costM: 1.5,
        commitmentM: 25.0,
        expectedBenefitM: 45.0,
        risk: 0.45,
        args: {
          'payer': state.playerCompanyId,
          'category': category.id,
          'marketId': market,
          'name': _socialName(state, category),
        },
        reviewDays: 365,
      ));
    }
    for (final p in playerPlatforms) {
      final owner = state.companyById(p.ownerCompanyId);
      if (owner == null) continue;
      final sEntKey = 'social:${p.id}';
      if (AssistantGovernance.effectiveEntityMode(state, sEntKey) == 'off') continue;
      // Capability upgrades — prioritize REAL bottlenecks (capacity overrun,
      // low satisfaction/moderation, churn), NOT simply lowest level number!
      final capacityLimited = p.mauM > SocialPlatformSystem.capacityMauM(p) * 0.85;
      final safetyBottleneck = p.moderationLevel < 5 && p.satisfaction < 60;
      final recsysBottleneck = p.recsysLevel < 8 && p.retention30 < 0.36;
      final adBottleneck = p.adTechLevel < 8 && p.isLive && p.mauM >= 1.5;
      final upgradeCandidates = <({String track, String label, int lvl, String why, double priority})>[
        if (capacityLimited && p.infraLevel < 10)
          (track: 'infra', label: 'infrastructure capacity', lvl: p.infraLevel, why: 'MAU ${p.mauM.toStringAsFixed(1)}M is nearing capacity.', priority: 1.8),
        if (safetyBottleneck)
          (track: 'moderation', label: 'trust & safety', lvl: p.moderationLevel, why: 'Satisfaction ${p.satisfaction.round()}/100 needs moderation.', priority: 1.6),
        if (recsysBottleneck)
          (track: 'recsys', label: 'recommendation systems', lvl: p.recsysLevel, why: 'Retention ${(p.retention30 * 100).round()}% lags benchmark.', priority: 1.4),
        if (adBottleneck)
          (track: 'adtech', label: 'advertising technology', lvl: p.adTechLevel, why: 'Active audience ${p.mauM.toStringAsFixed(1)}M justifies ad monetization.', priority: 1.2),
      ]..sort((a, b) => b.priority.compareTo(a.priority));

      for (final up in upgradeCandidates.take(2)) {
        final cost = SocialPlatformSystem.upgradeBaseCostM[up.lvl + 1] ?? 66.0;
        final costAdj = up.track == 'infra'
            ? SimMath.round2(cost * 1.15)
            : (up.track == 'moderation' ? SimMath.round2(cost * 0.6) : cost);
        out.add(_Candidate(
          actionId: 'social_upgrade',
          category: 'operating',
          summary: 'Upgrade ${p.name} ${up.label} to level ${up.lvl + 1}',
          rationale: up.why,
          payerCompanyId: owner.id,
          costM: costAdj,
          expectedBenefitM: SimMath.round2(costAdj * up.priority * 0.85),
          risk: 0.25,
          targetId: '${p.id}',
          entityKey: sEntKey,
          permissionKey: AssistantPermission.upgradeTech,
          baselineMetricValue: up.track == 'moderation' ? p.satisfaction : p.retention30,
          metricLabel: up.track == 'moderation' ? 'satisfaction' : 'retention30',
          args: {'payer': owner.id, 'entityKey': sEntKey, 'platformId': p.id, 'track': up.track},
          reviewDays: 180,
        ));
      }
      if (!p.isLive) continue;
      // Growth budgets (coordinated with Marketing!).
      if (p.marketingMonthlyM < 2.5 && p.retention30 >= 0.22 &&
          AssistantGovernance.canRunMarketing(state, targetKey: 'social:${p.id}', roleId: profile.role.id)) {
        out.add(_Candidate(
          actionId: 'social_budget',
          category: 'operating',
          summary: 'Raise ${p.name} monthly user acquisition budget to ${SimMath.formatMoney(4.0)}',
          rationale: 'Retention ${(p.retention30 * 100).round()}% supports paid acquisition without excessive churn waste.',
          payerCompanyId: owner.id,
          costM: 4.0,
          commitmentM: 48.0,
          recurringMonthlyM: 4.0,
          expectedBenefitM: SimMath.round2(5.5 + p.mauM * 0.2),
          risk: 0.4,
          targetId: '${p.id}',
          entityKey: sEntKey,
          permissionKey: AssistantPermission.manageMarketing,
          baselineMetricValue: p.mauM,
          metricLabel: 'social_mau_M',
          args: {'payer': owner.id, 'entityKey': sEntKey, 'platformId': p.id, 'marketing': 4.0},
          reviewDays: 90,
        ));
      }
      if (p.creatorToolsLevel >= 4 && p.creatorsK < p.mauM * 8 && p.creatorFundMonthlyM < 1.5) {
        out.add(_Candidate(
          actionId: 'social_budget',
          category: 'operating',
          summary: 'Launch a ${SimMath.formatMoney(1.5)}/mo creator incentive fund on ${p.name}',
          rationale: 'Creator supply is ${p.creatorsK.toStringAsFixed(1)}K for ${p.mauM.toStringAsFixed(1)}M MAU; incentives deepen the content library.',
          payerCompanyId: owner.id,
          costM: 1.5,
          commitmentM: 18.0,
          recurringMonthlyM: 1.5,
          expectedBenefitM: SimMath.round2(4.0 + p.mauM * 0.16),
          risk: 0.35,
          targetId: '${p.id}',
          entityKey: sEntKey,
          permissionKey: AssistantPermission.operateSocial,
          baselineMetricValue: p.creatorsK,
          metricLabel: 'creators_K',
          args: {'payer': owner.id, 'entityKey': sEntKey, 'platformId': p.id, 'creatorFund': 1.5},
          reviewDays: 120,
        ));
      }
      // Regional expansion ONLY after baseline retention is healthy!
      if (p.markets.length < 6 && p.retention30 >= 0.25 && p.satisfaction >= 52) {
        final options = MarketsData.markets
            .where((m) => !p.markets.contains(m.id))
            .toList()
          ..sort((a, b) => (b.populationMillions * b.streamingAdoption)
              .compareTo(a.populationMillions * a.streamingAdoption));
        if (options.isNotEmpty) {
          final m = options.first;
          final cost = SimMath.round2(2.5 + m.populationMillions * 0.035 + m.affordabilityIndex * 1.2);
          out.add(_Candidate(
            actionId: 'social_expand',
            category: 'market_expansion',
            summary: 'Expand ${p.name} into ${m.name}',
            rationale: 'Healthy retention (${(p.retention30 * 100).round()}%) justifies expanding to ${m.name} (${m.populationMillions.toStringAsFixed(0)}M pop).',
            payerCompanyId: owner.id,
            costM: cost,
            expectedBenefitM: SimMath.round2(m.populationMillions * m.streamingAdoption * 0.65 + p.mauM * 0.18),
            risk: 0.45,
            targetId: '${p.id}',
            entityKey: sEntKey,
            permissionKey: AssistantPermission.expandMarkets,
            baselineMetricValue: p.mauM,
            metricLabel: 'social_mau_M',
            args: {'payer': owner.id, 'entityKey': sEntKey, 'platformId': p.id, 'marketId': m.id},
            reviewDays: 180,
          ));
        }
      }
    }
    return out;
  }

  static SocialCategory _pickSocialCategory(AssistantProfile profile) {
    for (final s in profile.preferredGenres) {
      final match = SocialCategory.values.where((c) => c.id == s);
      if (match.isNotEmpty) return match.first;
    }
    if (profile.primaryObjective == AssistantObjective.maximizeProfit) {
      return SocialCategory.longVideo;
    }
    if (profile.primaryObjective == AssistantObjective.brandReputation ||
        profile.primaryObjective == AssistantObjective.buildFranchise) {
      return SocialCategory.fanCommunity;
    }
    return SocialCategory.shortVideo;
  }

  static String _pickSocialMarket(WorldState state, AssistantProfile profile) {
    if (profile.targetMarketId.isNotEmpty &&
        MarketsData.markets.any((m) => m.id == profile.targetMarketId)) {
      return profile.targetMarketId;
    }
    final list = MarketsData.markets.toList()
      ..sort((a, b) => (b.populationMillions * b.streamingAdoption * b.affordabilityIndex)
          .compareTo(a.populationMillions * a.streamingAdoption * a.affordabilityIndex));
    return list.first.id;
  }

  static String _socialName(WorldState state, SocialCategory category) {
    const names = ['Kaleido', 'PulseWave', 'Orbitly', 'Vantablue', 'Lumen', 'Nova', 'Echo', 'Fable'];
    final previewRng = SeededRng(state: state.rng.state);
    final base = names[previewRng.nextInt(names.length)];
    return '$base ${category.label.split(' ').first}';
  }

  static List<_Candidate> _gatherCinema(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    // Acquire an independent chain if affordable.
    final available = state.cinemaChains
        .where((c) => c.ownerCompanyId.isEmpty && c.valuationM > 1)
        .toList()
      ..sort((a, b) => a.valuationM.compareTo(b.valuationM));
    for (final chain in available.take(2)) {
      if (chain.valuationM > profile.limits.maxTransactionM) continue;
      final market = MarketsData.byId(chain.marketId);
      final theoretical = chain.screens * market.avgSeatsPerScreen * market.showsPerDay * 7 / 1e6;
      // v62 fix: use realistic $0.0022M/screen/wk booked opex (was stale $0.011M!)
      final estWeekly = SimMath.round2(theoretical * 0.16 * market.avgTicketUsd * (1 - market.studioRentalShare) +
          theoretical * 0.16 * 2.8 - chain.screens * 0.0022);
      if (estWeekly <= 0) continue;
      out.add(_Candidate(
        actionId: 'cinema_buy_chain',
        category: 'acquisition',
        summary: 'Acquire ${chain.name} (${chain.screens} screens) for ${SimMath.formatMoney(chain.valuationM)}',
        rationale: '${chain.name} controls ${chain.screens} screens in ${market.shortName}; '
            'estimated weekly profit ~${SimMath.formatMoney(estWeekly)}.',
        payerCompanyId: state.playerCompanyId,
        costM: chain.valuationM,
        expectedBenefitM: SimMath.round2(estWeekly * 52 * 1.1),
        risk: 0.4,
        targetId: chain.id,
        entityKey: 'cinema:${chain.id}',
        permissionKey: AssistantPermission.operateCinema,
        args: {'payer': state.playerCompanyId, 'chainId': chain.id},
        reviewDays: 240,
      ));
    }
    final owned = state.cinemaChains.where((c) => _inGroup(state, c.ownerCompanyId)).toList();
    for (final chain in owned) {
      final owner = state.companyById(chain.ownerCompanyId);
      if (owner == null) continue;
      final cEntKey = 'cinema:${chain.id}';
      if (AssistantGovernance.effectiveEntityMode(state, cEntKey) == 'off') continue;
      final ops = CinemaOpsSystem.ensureOps(state, chain);
      final market = MarketsData.byId(chain.marketId);
      // v62 fix: count rival-owned screens so competitor capacity is NOT treated as free buildable headroom!
      final totalOwnedInMarket = state.cinemaChains
          .where((x) => x.marketId == chain.marketId)
          .fold(0, (s, x) => s + x.screens);
      final genuineHeadroom = (market.totalScreens - totalOwnedInMarket).clamp(0, market.totalScreens);
      if (ops.maintenanceBacklog > 18) {
        final amt = SimMath.round2(SimMath.clamp(ops.maintenanceBacklog / 9.0, 0.5, 8.0));
        out.add(_Candidate(
          actionId: 'cinema_maintenance',
          category: 'operating',
          summary: 'Maintenance program for ${chain.name} (${SimMath.formatMoney(amt)})',
          rationale: 'Maintenance backlog is ${ops.maintenanceBacklog.round()}%, reducing occupancy and concession sales.',
          payerCompanyId: owner.id,
          costM: amt,
          expectedBenefitM: SimMath.round2(amt * 1.35),
          risk: 0.15,
          targetId: chain.id,
          entityKey: cEntKey,
          permissionKey: AssistantPermission.operateCinema,
          baselineMetricValue: ops.maintenanceBacklog,
          metricLabel: 'maintenance_backlog',
          args: {'payer': owner.id, 'entityKey': cEntKey, 'chainId': chain.id, 'amount': amt},
          reviewDays: 90,
        ));
      }
      if (chain.plfScreens < chain.screens * 0.25 && chain.screens >= 40 && ops.lastWeekendRevenueM > 0) {
        final count = SimMath.min(20, chain.screens - chain.plfScreens).toInt();
        final cost = SimMath.round2(count * 0.16);
        out.add(_Candidate(
          actionId: 'cinema_plf',
          category: 'operating',
          summary: 'Convert $count screens at ${chain.name} to premium large format',
          rationale: 'Active booking demand justifies PLF premium ticket yield.',
          payerCompanyId: owner.id,
          costM: cost,
          expectedBenefitM: SimMath.round2(cost * 1.25),
          risk: 0.25,
          targetId: chain.id,
          entityKey: cEntKey,
          permissionKey: AssistantPermission.operateCinema,
          baselineMetricValue: ops.cumulativeProfitM,
          metricLabel: 'cinema_profit_M',
          args: {'payer': owner.id, 'entityKey': cEntKey, 'chainId': chain.id, 'screens': count},
          reviewDays: 180,
        ));
      }
      if (genuineHeadroom >= 20 && ops.lastWeekendAttendanceM > 0.05) {
        final count = SimMath.max(5, SimMath.min(genuineHeadroom, SimMath.min(30, (chain.screens * 0.05).round()))).toInt();
        final cost = SimMath.round2(count * CinemaOpsSystem.screenBuildCostM * (1 + market.affordabilityIndex * 0.35));
        out.add(_Candidate(
          actionId: 'cinema_build',
          category: 'operating',
          summary: 'Build $count new screens for ${chain.name}',
          rationale: '${market.shortName} has $genuineHeadroom unbuilt screens after competitor capacity.',
          payerCompanyId: owner.id,
          costM: cost,
          expectedBenefitM: SimMath.round2(cost * 1.15),
          risk: 0.35,
          targetId: chain.id,
          entityKey: cEntKey,
          permissionKey: AssistantPermission.operateCinema,
          baselineMetricValue: ops.cumulativeProfitM,
          metricLabel: 'cinema_profit_M',
          args: {'payer': owner.id, 'entityKey': cEntKey, 'chainId': chain.id, 'count': count},
          reviewDays: 240,
        ));
      }
      // v62.1: Active title-level booking optimization (shift screens off weak performers).
      final activeBookings = state.v61.cinemaBookings
          .where((b) => b.chainId == chain.id && b.active)
          .toList();
      if (activeBookings.length >= 2) {
        activeBookings.sort((a, b) => (b.grossM / SimMath.max(1, b.screens)).compareTo(a.grossM / SimMath.max(1, a.screens)));
        final topB = activeBookings.first;
        final lowB = activeBookings.last;
        final topYield = topB.grossM / SimMath.max(1, topB.screens);
        final lowYield = lowB.grossM / SimMath.max(1, lowB.screens);
        if (lowB.screens > 8 && topYield > lowYield * 1.65 && topYield > 0.01) {
          out.add(_Candidate(
            actionId: 'cinema_optimize_bookings',
            category: 'operating',
            summary: 'Shift 6 screens at ${chain.name} from weak booking #${lowB.id} to top performer #${topB.id}',
            rationale: 'Top booking per-screen yield is ${(topYield / SimMath.max(0.0001, lowYield)).toStringAsFixed(1)}x higher than lowest active run.',
            payerCompanyId: owner.id,
            expectedBenefitM: SimMath.round2((topYield - lowYield) * 6.0 * 4.0),
            risk: 0.1,
            targetId: chain.id,
            entityKey: cEntKey,
            permissionKey: AssistantPermission.operateCinema,
            baselineMetricValue: ops.cumulativeProfitM,
            metricLabel: 'cinema_profit_M',
            args: {'payer': owner.id, 'entityKey': cEntKey, 'chainId': chain.id, 'fromId': lowB.id, 'toId': topB.id, 'screens': 6},
            reviewDays: 30,
          ));
        }
      }
      // Dynamic pricing: respond to attendance vs. target.
      final admissions = ops.lastWeekendAttendanceM;
      final cap = CinemaOpsSystem.weeklyAdmissionsM(state, chain, ops);
      if (cap > 0.0001 && admissions > 0.0001) {
        final ratio = admissions / SimMath.max(0.0001, cap);
        final target = ratio < 0.75
            ? SimMath.round2(SimMath.clamp(ops.ticketPriceIndex * 0.94, 0.7, 1.6))
            : (ratio > 1.08
                ? SimMath.round2(SimMath.clamp(ops.ticketPriceIndex * 1.04, 0.7, 1.6))
                : ops.ticketPriceIndex);
        if ((target - ops.ticketPriceIndex).abs() >= 0.03 &&
            !(profile.hasRestriction('no_price_above_market') && target > 1.0)) {
          out.add(_Candidate(
            actionId: 'cinema_price',
            category: 'price_change',
            summary: '${target > ops.ticketPriceIndex ? 'Raise' : 'Lower'} ${chain.name} ticket prices to ${(target * 100).round()}% of baseline',
            rationale: 'Demand is tracking at ${(ratio * 100).round()}% of the modelled capacity for the current price.',
            payerCompanyId: owner.id,
            expectedBenefitM: SimMath.round2(chain.screens * 0.004),
            risk: 0.2,
            targetId: chain.id,
            entityKey: cEntKey,
            permissionKey: AssistantPermission.managePrices,
            baselineMetricValue: ops.cumulativeProfitM,
            metricLabel: 'cinema_profit_M',
            args: {'payer': owner.id, 'entityKey': cEntKey, 'chainId': chain.id, 'priceIndex': target},
            reviewDays: 90,
          ));
        }
      }
    }
    return out;
  }

  static List<_Candidate> _gatherMarketing(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    // Finished unprotected movies needing awareness (coordinated & saturation-checked!).
    for (final m in state.movies) {
      if (!_inGroup(state, m.ownerCompanyId)) continue;
      if (AssistantGovernance.isMovieProtected(state, m)) continue;
      if (m.phase != ProductionPhase.ready && m.phase != ProductionPhase.postProduction) continue;
      if (m.marketing.awareness >= 0.72 || m.marketing.spendM >= m.budgetM * 0.55) continue;
      if (!AssistantGovernance.canRunMarketing(state, targetKey: 'movie:${m.id}', roleId: profile.role.id)) continue;
      final gap = (0.72 - m.marketing.awareness).clamp(0.05, 0.72);
      final amount = SimMath.round2(SimMath.clamp(gap * 12.0 + m.budgetM * 0.06, 0.5, profile.limits.maxTransactionM));
      out.add(_Candidate(
        actionId: 'movie_marketing',
        category: 'marketing',
        summary: 'Coordinated ${SimMath.formatMoney(amount)} awareness push for "${m.title}"',
        rationale: 'Awareness ${(m.marketing.awareness * 100).round()}% < 72% target; no active overlapping campaign.',
        payerCompanyId: m.ownerCompanyId,
        costM: amount,
        expectedBenefitM: SimMath.round2(amount * (0.85 + gap * 1.3)),
        risk: 0.35,
        targetId: '${m.id}',
        permissionKey: AssistantPermission.manageMarketing,
        baselineMetricValue: m.marketing.awareness,
        metricLabel: 'awareness',
        args: {'payer': m.ownerCompanyId, 'movieId': m.id, 'amount': amount},
        reviewDays: 120,
      ));
    }
    // Games near launch.
    for (final p in state.empire.gameProjects) {
      if (!_inGroup(state, p.ownerCompanyId) || p.cancelled) continue;
      final gEntKey = 'game_studio:${p.studioId}';
      if (AssistantGovernance.effectiveEntityMode(state, gEntKey) == 'off') continue;
      if (!(p.stage == GameProjectStage.releasePrep || p.stage.isLive)) continue;
      if (p.hype >= 60) continue;
      if (!AssistantGovernance.canRunMarketing(state, targetKey: 'game:${p.id}', roleId: profile.role.id)) continue;
      final gap = (60.0 - p.hype).clamp(5.0, 60.0);
      final amount = SimMath.round2(SimMath.clamp(gap * 0.08 + p.budgetM * 0.05, 0.5, profile.limits.maxTransactionM));
      out.add(_Candidate(
        actionId: 'game_marketing',
        category: 'marketing',
        summary: 'Promote "${p.title}" with a ${SimMath.formatMoney(amount)} campaign',
        rationale: 'Hype is ${p.hype.round()}/100 ahead of launch/live-service growth; no overlapping push.',
        payerCompanyId: p.ownerCompanyId,
        costM: amount,
        expectedBenefitM: SimMath.round2(amount * 1.3),
        risk: 0.4,
        targetId: '${p.id}',
        entityKey: gEntKey,
        permissionKey: AssistantPermission.manageMarketing,
        baselineMetricValue: p.lifetimeRevenueM,
        metricLabel: 'game_rev_M',
        args: {'payer': p.ownerCompanyId, 'entityKey': gEntKey, 'projectId': p.id, 'amount': amount},
        reviewDays: 90,
      ));
    }
    // Social platform awareness.
    for (final s in state.empire.socialPlatforms) {
      if (!_inGroup(state, s.ownerCompanyId) || !s.isLive) continue;
      final sEntKey = 'social:${s.id}';
      if (AssistantGovernance.effectiveEntityMode(state, sEntKey) == 'off') continue;
      if (s.marketingMonthlyM >= 3.0 || s.retention30 < 0.22) continue;
      if (!AssistantGovernance.canRunMarketing(state, targetKey: 'social:${s.id}', roleId: profile.role.id)) continue;
      out.add(_Candidate(
        actionId: 'social_budget',
        category: 'marketing',
        summary: 'Increase ${s.name} user acquisition to ${SimMath.formatMoney(3.0)}/month',
        rationale: 'Healthy retention (${(s.retention30 * 100).round()}%) supports scaling acquisition.',
        payerCompanyId: s.ownerCompanyId,
        costM: 3.0,
        commitmentM: 36.0,
        recurringMonthlyM: 3.0,
        expectedBenefitM: SimMath.round2(4.5 + s.mauM * 0.18),
        risk: 0.35,
        targetId: '${s.id}',
        entityKey: sEntKey,
        permissionKey: AssistantPermission.manageMarketing,
        baselineMetricValue: s.mauM,
        metricLabel: 'social_mau_M',
        args: {'payer': s.ownerCompanyId, 'entityKey': sEntKey, 'platformId': s.id, 'marketing': 3.0},
        reviewDays: 90,
      ));
    }
    // v62.1: Coordinated OTT retention/awareness marketing (fatigue + cooldown guarded).
    for (final plat in state.platforms) {
      if (!_inGroup(state, plat.ownerCompanyId) || !plat.active) continue;
      final oEntKey = 'ott:${plat.id}';
      if (AssistantGovernance.effectiveEntityMode(state, oEntKey) == 'off') continue;
      if (!AssistantGovernance.isPermissionAllowed(state, oEntKey, AssistantPermission.manageMarketing)) continue;
      if (!AssistantGovernance.canRunMarketing(state, targetKey: 'ott:${plat.id}', roleId: profile.role.id, cooldownDays: 45)) continue;
      if (plat.currentChurnRateMonthly > 0.055 && plat.monthlyMarketingBudgetM < 8.0) {
        final nextMkt = SimMath.round2(SimMath.clamp(plat.monthlyMarketingBudgetM + 1.5, 1.0, 12.0));
        out.add(_Candidate(
          actionId: 'ott_marketing',
          category: 'marketing',
          summary: 'Raise ${plat.name} retention/awareness marketing to ${SimMath.formatMoney(nextMkt)}/mo',
          rationale: 'Churn ${(plat.currentChurnRateMonthly * 100).toStringAsFixed(1)}% warrants targeted campaign without overlapping active push.',
          payerCompanyId: plat.ownerCompanyId,
          costM: 1.5,
          recurringMonthlyM: nextMkt,
          expectedBenefitM: SimMath.round2(2.4 + plat.totalPaidSubscribersM * 0.15),
          risk: 0.28,
          targetId: '${plat.id}',
          entityKey: oEntKey,
          permissionKey: AssistantPermission.manageMarketing,
          baselineMetricValue: plat.totalPaidSubscribersM,
          metricLabel: 'ott_subs_M',
          args: {'payer': plat.ownerCompanyId, 'entityKey': oEntKey, 'platformId': plat.id, 'monthlyMkt': nextMkt},
          reviewDays: 90,
        ));
      }
    }
    return out;
  }

  static List<_Candidate> _gatherFinance(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    for (final c in _group(state)) {
      final loans = c.loans.where((l) => !l.isRepaid && l.balanceM > 0.01).toList()
        ..sort((a, b) => b.annualRate.compareTo(a.annualRate));
      if (loans.isEmpty) continue;
      // Protect company obligations, emergency floor, AND player-protected cash!
      final free = AssistantBudgetEngine.freeCashForCompanyM(
        state,
        c.id,
        assistantMinReserveM: profile.limits.minCashReserveM + AssistantBudgetEngine.companyMonthlyObligationsM(state, c) * 2.0,
      );
      if (free <= 0.5) continue;
      final loan = loans.first;
      // v62.1: Explicit approval-gated refinancing proposal when rates drop >= 1.5% below loan APR.
      final marketApr = FinanceRules.borrowingApr(c, state.economy.baseInterestRate);
      if (loan.annualRate >= marketApr + 0.015 && loan.balanceM >= 5.0) {
        final refiFee = SimMath.round2(loan.balanceM * 0.005);
        final annualSave = SimMath.round2(loan.balanceM * (loan.annualRate - marketApr));
        out.add(_Candidate(
          actionId: 'finance_refinance_proposal',
          category: 'loan',
          summary: 'Refinance ${c.name} Loan #${loan.id} from ${(loan.annualRate * 100).toStringAsFixed(1)}% to ${(marketApr * 100).toStringAsFixed(1)}% APR',
          rationale: 'Requires CEO approval. Refinancing fee ${SimMath.formatMoney(refiFee)} saves ~${SimMath.formatMoney(annualSave)}/yr.',
          payerCompanyId: c.id,
          costM: refiFee,
          expectedBenefitM: SimMath.round2(annualSave * 2.0 - refiFee),
          risk: 0.08,
          targetId: '${loan.id}',
          permissionKey: AssistantPermission.issueFinancing,
          baselineMetricValue: loan.annualRate,
          metricLabel: 'loan_apr',
          args: {'payer': c.id, 'loanId': loan.id, 'newApr': marketApr, 'fee': refiFee},
          reviewDays: 180,
        ));
      }
      // Chunk repayment to fit inside maxTransactionM AND explicitly pass loanId!
      final pay = SimMath.round2(SimMath.min(profile.limits.maxTransactionM, SimMath.min(free, loan.balanceM)));
      if (pay <= 0.5) continue;
      final annualSavings = SimMath.round2(pay * loan.annualRate);
      out.add(_Candidate(
        actionId: 'finance_repay',
        category: 'operating',
        summary: 'Repay ${SimMath.formatMoney(pay)} of ${c.name} Loan #${loan.id} (${(loan.annualRate * 100).toStringAsFixed(1)}% APR)',
        rationale: 'Targeted highest-rate debt instrument (#${loan.id}); saves ${SimMath.formatMoney(annualSavings)}/yr in interest without touching protected production cash.',
        payerCompanyId: c.id,
        costM: pay,
        expectedBenefitM: SimMath.round2(annualSavings * 2.5),
        risk: 0.05,
        targetId: '${loan.id}',
        permissionKey: AssistantPermission.manageDebt,
        baselineMetricValue: loan.balanceM,
        metricLabel: 'loan_balance_M',
        args: {'payer': c.id, 'loanId': loan.id, 'amount': pay, 'annualRate': loan.annualRate},
        reviewDays: 90,
      ));
    }
    // v62.1: Cost-cut bloated optional marketing when company liquidity runway < 2 months.
    for (final c in _group(state)) {
      final obl = AssistantBudgetEngine.companyMonthlyObligationsM(state, c);
      if (obl > 1.0 && c.cashM < obl * 2.0) {
        final plat = state.platforms.where((p) => p.ownerCompanyId == c.id && p.active && p.monthlyMarketingBudgetM > 2.0).firstOrNull;
        if (plat != null) {
          final nextMkt = SimMath.round2(plat.monthlyMarketingBudgetM * 0.65);
          out.add(_Candidate(
            actionId: 'finance_cost_cut',
            category: 'operating',
            summary: 'Trim ${plat.name} monthly marketing from ${SimMath.formatMoney(plat.monthlyMarketingBudgetM)} to ${SimMath.formatMoney(nextMkt)}',
            rationale: 'Cash runway (${SimMath.formatMoney(c.cashM)}) is under 2 months of obligations (${SimMath.formatMoney(obl)}/mo); preserving liquidity.',
            payerCompanyId: c.id,
            expectedBenefitM: SimMath.round2((plat.monthlyMarketingBudgetM - nextMkt) * 3.0),
            risk: 0.15,
            targetId: '${plat.id}',
            entityKey: 'ott:${plat.id}',
            permissionKey: AssistantPermission.manageMarketing,
            baselineMetricValue: c.cashM,
            metricLabel: 'cash_M',
            args: {'payer': c.id, 'entityKey': 'ott:${plat.id}', 'platformId': plat.id, 'monthlyMkt': nextMkt},
            reviewDays: 60,
          ));
        }
      }
    }
    return out;
  }

  static List<_Candidate> _gatherStrategy(WorldState state, AssistantProfile profile) {
    final out = <_Candidate>[];
    // Acquire ONLY profitable, low-distress strategic fits (never just cheapest!).
    if (!profile.hasRestriction('no_acquisitions') &&
        AssistantGovernance.isPermissionAllowed(state, 'global', AssistantPermission.acquireCompanies)) {
      final targets = state.companies
          .where((c) => c.isActive && !c.isPlayer && c.parentCompanyId.isEmpty && c.weeksInDistress == 0 && c.reputation >= 45)
          .toList();
      final scored = <({CompanyEntity target, AcquisitionQuote quote, double fitScore})>[];
      for (final t in targets) {
        final q = MaSystem.quoteCompany(state, t.id);
        final total = SimMath.round2(q.offerPriceM + q.integrationCostM);
        if (total <= 0.5 || total > profile.limits.maxTransactionM) continue;
        final debtRatio = t.totalDebtM / SimMath.max(1.0, q.enterpriseValueM);
        if (debtRatio > 0.65) continue; // Reject heavily leveraged targets!
        final fit = (t.reputation * 0.4 + (1.0 - debtRatio) * 35.0 + q.regulatoryApprovalOdds * 25.0);
        scored.add((target: t, quote: q, fitScore: fit));
      }
      scored.sort((a, b) => b.fitScore.compareTo(a.fitScore));
      for (final e in scored.take(1)) {
        final total = SimMath.round2(e.quote.offerPriceM + e.quote.integrationCostM);
        final free = AssistantBudgetEngine.freeCashForCompanyM(state, state.playerCompanyId, assistantMinReserveM: profile.limits.minCashReserveM);
        if (free < total * 1.6) continue;
        out.add(_Candidate(
          actionId: 'strategy_acquire',
          category: 'acquisition',
          summary: 'Acquire ${e.target.name} for ${SimMath.formatMoney(total)} (fit ${e.fitScore.round()}/100)',
          rationale: 'Strategic fit ${e.fitScore.round()}/100, low debt load, rep ${e.target.reputation.round()}/100, reg odds ${(e.quote.regulatoryApprovalOdds * 100).round()}%.',
          payerCompanyId: state.playerCompanyId,
          costM: total,
          expectedBenefitM: SimMath.round2(e.quote.enterpriseValueM * 0.22),
          risk: SimMath.round2(1.05 - e.quote.regulatoryApprovalOdds),
          targetId: e.target.id,
          permissionKey: AssistantPermission.acquireCompanies,
          baselineMetricValue: e.quote.enterpriseValueM,
          metricLabel: 'target_ev_M',
          args: {'payer': state.playerCompanyId, 'targetId': e.target.id},
          reviewDays: 365,
        ));
      }
    }
    // v62 fix: NEVER spawn inactive subsidiaries solely because cash > $300M!
    // Only propose a subsidiary when there is a concrete missing business line.
    final needsGames = EraSystem.isAvailable(state, BusinessLine.gameStudio) &&
        state.empire.gameStudios.where((s) => _inGroup(state, s.ownerCompanyId)).isEmpty;
    final needsSocial = EraSystem.isAvailable(state, BusinessLine.socialPlatform) &&
        state.empire.socialPlatforms.where((s) => _inGroup(state, s.ownerCompanyId)).isEmpty;
    if ((needsGames || needsSocial) &&
        groupSubsidiaryCount(state) < 3 &&
        AssistantGovernance.isPermissionAllowed(state, 'global', AssistantPermission.foundSubsidiaries) &&
        profile.limits.maxActiveProjects > 0) {
      final div = needsGames ? BusinessLine.gameStudio : BusinessLine.socialPlatform;
      final capital = SimMath.round2(SimMath.clamp(25.0, 12.0, profile.limits.maxTransactionM));
      final free = AssistantBudgetEngine.freeCashForCompanyM(state, state.playerCompanyId, assistantMinReserveM: profile.limits.minCashReserveM);
      if (free >= capital * 2.5) {
        out.add(_Candidate(
          actionId: 'strategy_found_subsidiary',
          category: 'production',
          summary: 'Incorporate dedicated ${div.label} subsidiary (${SimMath.formatMoney(capital)} capital)',
          rationale: 'Fills missing strategic business line (${div.label}) with adequate parent liquidity.',
          payerCompanyId: state.playerCompanyId,
          costM: SimMath.round2(capital + 1.5),
          expectedBenefitM: SimMath.round2(capital * 0.25 + 6),
          risk: 0.35,
          permissionKey: AssistantPermission.foundSubsidiaries,
          args: {
            'payer': state.playerCompanyId,
            'name': '${state.playerCompany.name} ${div.label}',
            'division': div.id,
            'capital': capital,
          },
          reviewDays: 365,
        ));
      }
    }
    return out;
  }

  static int groupSubsidiaryCount(WorldState state) =>
      CorporateSystem.subsidiariesOf(state, state.playerCompanyId).length;

  // ─────────────────────────────────────────────────────────────────────────
  // Execution dispatch — every action goes through validated systems
  // ─────────────────────────────────────────────────────────────────────────

  static SimResult<dynamic> _execute(WorldState state, AssistantProfile profile, _Candidate c) {
    final payerId = c.args['payer'] is String ? c.args['payer'] as String : c.payerCompanyId;
    switch (c.actionId) {
      case 'movie_greenlight':
        final pid = c.args['proposalId'];
        if (pid is int && pid > 0) {
          return AssistantGovernance.executeProposal(state, pid);
        }
        return const SimResult.failure('Incomplete movie proposal rejected (requires research, script, director & cast).');
      case 'movie_option_script':
        return MovieSystem.optionScript(state, c.args['opportunityId'] as int);
      case 'movie_marketing':
        return MarketingSystem.fundMovieCampaign(
          state,
          movieId: c.args['movieId'] as int,
          amountM: (c.args['amount'] as num).toDouble(),
        );
      case 'ott_original_movie':
        final pid = c.args['proposalId'];
        if (pid is int && pid > 0) {
          return AssistantGovernance.executeProposal(state, pid);
        }
        return const SimResult.failure('Incomplete OTT movie proposal rejected.');
      case 'ott_original_series':
        final sr = state.talent.where((t) => !t.retired && t.isAvailableOn(state.calendar.dayIndex)).firstOrNull;
        return SeriesSystem.greenlightSeries(
          state,
          companyId: payerId,
          title: c.args['title'] as String,
          genreId: c.args['genreId'] as String,
          format: SeriesFormat.multiSeason,
          episodeCount: c.args['episodes'] as int,
          budgetPerEpisodeM: (c.args['budgetPerEp'] as num).toDouble(),
          releaseStrategy: c.args['weekly'] == true ? SeriesReleaseStrategy.weekly : SeriesReleaseStrategy.binge,
          showrunnerId: sr?.id ?? 0,
          targetPlatformId: c.args['platformId'] as int,
        );
      case 'ott_renew_series':
        return SeriesSystem.renewSeries(state, c.args['seriesId'] as int);
      case 'ott_schedule_premiere':
        return ProgrammingCalendarSystem.scheduleMoviePremiere(
          state,
          platformId: c.args['platformId'] as int,
          movieId: c.args['movieId'] as int,
          scheduledDay: c.args['day'] as int,
        );
      case 'ott_launch_market':
        return OttSystem.launchMarket(
          state,
          platformId: c.args['platformId'] as int,
          marketId: c.args['marketId'] as String,
          priceIndex: 0.95,
          localizationInvestmentM: (c.args['localization'] as num?)?.toDouble() ?? 2.0,
        );
      case 'ott_tech_upgrade':
        return OttSystem.upgradeTech(state, c.args['platformId'] as int);
      case 'ott_license_title':
      case 'ott_license_series':
        return _licenseTitle(
          state,
          platformId: c.args['platformId'] as int,
          titleId: c.args['titleId'] as int,
          feeM: (c.args['fee'] as num).toDouble(),
        );
      case 'ott_renew_rights':
        final r = RightsSystem.renewContract(state, contractId: c.args['contractId'] as int, extraDays: 365);
        if (r.ok && c.args['platformId'] is int) {
          StreamingEmpireSystem.recordPlatformContentCashOut(state, c.args['platformId'] as int, c.costM);
        }
        return r;
      case 'ott_commission_movie':
        final r = CommissionSystem.commissionMovie(
          state,
          platformId: c.args['platformId'] as int,
          producerCompanyId: c.args['producerId'] as String,
          title: c.args['title'] as String,
          genreId: c.args['genreId'] as String,
          scale: MovieScale.fromId(c.args['scale'] as String),
          budgetM: (c.args['budget'] as num).toDouble(),
          deliveryDeadlineDay: c.args['deadline'] as int,
        );
        if (r.ok) {
          StreamingEmpireSystem.recordPlatformContentCashOut(state, c.args['platformId'] as int, c.costM);
        }
        return r;
      case 'ott_marketing':
      case 'finance_cost_cut':
        final r = OttSystem.setPlatformBudgets(
          state,
          platformId: c.args['platformId'] as int,
          monthlyMarketingM: (c.args['monthlyMkt'] as num).toDouble(),
        );
        if (r.ok && c.actionId == 'ott_marketing') {
          AssistantGovernance.recordMarketingRun(
            state,
            targetKey: 'ott:${c.args['platformId']}',
            roleId: profile.role.id,
            spendM: c.costM,
            cooldownDays: 45,
          );
        }
        return r;
      case 'ott_price_adjust':
        return OttSystem.configurePlan(
          state,
          platformId: c.args['platformId'] as int,
          planType: SubscriptionPlanType.fromId(c.args['planType'] as String),
          active: c.args['active'] != false,
          monthlyPriceUsd: (c.args['price'] as num).toDouble(),
        );
      case 'game_greenlight':
        return GameStudioSystem.greenlight(
          state,
          studioId: c.args['studioId'] as int,
          spec: GameProjectSpec(
            title: c.args['title'] as String,
            genreId: c.args['genreId'] as String,
            platforms: (c.args['platforms'] as List).cast<String>(),
            monetization: GameMonetization.fromId(c.args['monetization'] as String),
            budgetM: (c.args['budget'] as num).toDouble(),
            teamSize: c.args['teamSize'] as int,
            engineId: c.args['engineId'] as String,
            scope: c.args['scope'] as String,
            storyFocus: (c.args['storyFocus'] as num?)?.toDouble() ?? 55.0,
            playabilityFocus: (c.args['playabilityFocus'] as num?)?.toDouble() ?? 60.0,
            techFocus: (c.args['techFocus'] as num?)?.toDouble() ?? 55.0,
            isLiveService: c.args['liveService'] == true,
            franchiseId: (c.args['franchiseId'] as int?) ?? 0,
          ),
        );
      case 'game_marketing':
        return GameStudioSystem.addMarketing(
          state,
          c.args['projectId'] as int,
          (c.args['amount'] as num).toDouble(),
        );
      case 'game_qa':
        return GameStudioSystem.runQaPass(state, c.args['projectId'] as int);
      case 'game_cancel':
        return GameStudioSystem.cancelProject(state, c.args['projectId'] as int);
      case 'game_retire':
        return GameStudioSystem.retireGame(state, c.args['projectId'] as int);
      case 'game_tech_upgrade':
        return GameStudioSystem.upgradeTech(state, c.args['studioId'] as int);
      case 'game_publish_deal':
        return GamePublishingSystem.signPublishingDeal(
          state,
          projectId: c.args['projectId'] as int,
          publisherCompanyId: payerId,
          advanceM: (c.args['advance'] as num).toDouble(),
          revenueSharePct: (c.args['revSharePct'] as num).toDouble(),
        );
      case 'game_dlc':
        return GamePublishingSystem.releaseDlc(
          state,
          c.args['projectId'] as int,
          dlcTitle: c.args['dlcTitle'] as String,
          devCostM: (c.args['cost'] as num).toDouble(),
        );
      case 'social_found':
        return SocialPlatformSystem.foundPlatform(
          state,
          companyId: payerId,
          name: c.args['name'] as String,
          category: SocialCategory.fromId(c.args['category'] as String),
          primaryMarketId: c.args['marketId'] as String,
        );
      case 'social_upgrade':
        return SocialPlatformSystem.investLevel(
          state,
          c.args['platformId'] as int,
          track: c.args['track'] as String,
        );
      case 'social_budget':
        return SocialPlatformSystem.setBudgets(
          state,
          c.args['platformId'] as int,
          creatorFundMonthlyM: (c.args['creatorFund'] as num?)?.toDouble(),
          marketingMonthlyM: (c.args['marketing'] as num?)?.toDouble(),
        );
      case 'social_expand':
        return SocialPlatformSystem.expandMarket(
          state,
          c.args['platformId'] as int,
          c.args['marketId'] as String,
        );
      case 'cinema_buy_chain':
        return CinemaOpsSystem.acquireChain(
          state,
          buyerCompanyId: payerId,
          chainId: c.args['chainId'] as String,
        );
      case 'cinema_build':
        return CinemaOpsSystem.addScreens(state, c.args['chainId'] as String, c.args['count'] as int);
      case 'cinema_plf':
        return CinemaOpsSystem.upgradePlf(
          state,
          c.args['chainId'] as String,
          screens: c.args['screens'] as int,
        );
      case 'cinema_maintenance':
        return CinemaOpsSystem.performMaintenance(
          state,
          c.args['chainId'] as String,
          (c.args['amount'] as num).toDouble(),
        );
      case 'cinema_price':
        return CinemaOpsSystem.setPricing(
          state,
          c.args['chainId'] as String,
          ticketPriceIndex: (c.args['priceIndex'] as num).toDouble(),
        );
      case 'cinema_optimize_bookings':
        final fromB = state.v61.cinemaBookings.where((b) => b.id == c.args['fromId'] && b.active).firstOrNull;
        final toB = state.v61.cinemaBookings.where((b) => b.id == c.args['toId'] && b.active).firstOrNull;
        final shift = (c.args['screens'] as int?) ?? 6;
        if (fromB == null || toB == null || fromB.screens <= shift) {
          return const SimResult.failure('Bookings changed before reallocation.');
        }
        fromB.screens -= shift;
        toB.screens += shift;
        return SimResult.success(toB, 'Shifted $shift screens from booking #${fromB.id} to #${toB.id}.');
      case 'finance_refinance_proposal':
        final comp = state.companyById(payerId);
        final loan = comp?.loans.where((l) => l.id == c.args['loanId'] && !l.isRepaid).firstOrNull;
        if (comp == null || loan == null) {
          return const SimResult.failure('Selected loan unavailable for refinancing.');
        }
        final fee = (c.args['fee'] as num).toDouble();
        final newApr = (c.args['newApr'] as num).toDouble();
        if (!comp.ledger.spend(TxCategory.interest, fee, idempotencyKey: 'refi_${loan.id}_${state.calendar.dayIndex}')) {
          return SimResult.failure('Insufficient cash for ${SimMath.formatMoney(fee)} refinancing fee.');
        }
        final oldApr = loan.annualRate;
        loan.annualRate = SimMath.round2(newApr);
        return SimResult.success(loan, 'Refinanced Loan #${loan.id} from ${(oldApr * 100).toStringAsFixed(1)}% to ${(newApr * 100).toStringAsFixed(1)}% APR.');
      case 'finance_repay':
        return FinanceSystem.repayLoan(
          state,
          companyId: payerId,
          amountM: (c.args['amount'] as num).toDouble(),
          loanId: (c.args['loanId'] as int?) ?? 0,
        );
      case 'strategy_acquire':
        return MaSystem.acquireCompany(
          state,
          buyerCompanyId: payerId,
          targetCompanyId: c.args['targetId'] as String,
        );
      case 'strategy_found_subsidiary':
        return CorporateSystem.foundSubsidiary(
          state,
          parentId: payerId,
          name: c.args['name'] as String,
          divisionId: c.args['division'] as String,
          capitalM: (c.args['capital'] as num).toDouble(),
        );
      default:
        return const SimResult.failure('This assistant action is not supported.');
    }
  }

  static String _platformPrimaryMarket(WorldState state, OttPlatform plat) =>
      plat.launchedMarketIds.isNotEmpty ? plat.launchedMarketIds.first : state.primaryMarketId;

  /// Delegates directly to the validated [RightsSystem.executeLicense] path —
  /// ZERO assistant-specific shortcuts, honest non-exclusive scope.
  static SimResult<dynamic> _licenseTitle(
    WorldState state, {
    required int platformId,
    required int titleId,
    required double feeM,
  }) {
    final plat = state.platformById(platformId);
    final title = state.titleById(titleId);
    if (plat == null || title == null) return const SimResult.failure('Title or platform not found.');
    if (!title.isDelivered) return const SimResult.failure('Title has not been delivered yet.');
    if (title.ownerCompanyId == plat.ownerCompanyId) {
      return const SimResult.failure('Owned titles are scheduled directly, not licensed.');
    }
    final platformMarkets = plat.launchedMarketIds.isEmpty ? <String>[state.primaryMarketId] : plat.launchedMarketIds;
    final res = RightsSystem.executeLicense(
      state: state,
      titleId: titleId,
      licenseePlatformId: platformId,
      scope: RightsScope.nonExclusive,
      territories: [platformMarkets.first],
      durationDays: 730,
      feeUpfrontM: feeM,
    );
    if (!res.ok) return SimResult.failure(res.message);
    return SimResult.success(title, 'Licensed "${title.title}" (non-exclusive) for ${plat.name}.');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Honest Outcome Review (ZERO fake multipliers; unfinished stay pending!)
  // ─────────────────────────────────────────────────────────────────────────

  static void _reviewOutcomes(WorldState state, AssistantProfile profile, int today) {
    for (final d in profile.decisions) {
      if (d.reviewed || d.reviewDay <= 0 || d.reviewDay > today) continue;
      if (d.status != AssistantActionStatus.executed) {
        d.outcomeStatus = AssistantOutcomeStatus.insufficientData;
        d.reviewed = true;
        continue;
      }
      double benefit = 0.0;
      var note = '';
      var status = AssistantOutcomeStatus.insufficientData;
      var keepOpen = false;
      switch (d.actionId) {
        case 'movie_greenlight':
        case 'ott_original_movie':
          final m = int.tryParse(d.targetId) != null ? state.movieById(int.parse(d.targetId)) : null;
          if (m == null) {
            note = 'Linked movie not found.';
            status = AssistantOutcomeStatus.insufficientData;
          } else if (m.phase != ProductionPhase.released) {
            note = 'Pending evaluation: still in ${m.phase.label}.';
            status = AssistantOutcomeStatus.pendingEvaluation;
            keepOpen = true;
          } else {
            benefit = m.netProfitM;
            status = AssistantOutcomeStatus.measured;
            note = 'Released; measured lifetime net profit ${SimMath.formatMoney(m.netProfitM)}.';
          }
        case 'game_greenlight':
          final p = int.tryParse(d.targetId) != null ? state.empire.projectById(int.parse(d.targetId)) : null;
          if (p == null) {
            note = 'Linked game not found.';
          } else if (p.cancelled) {
            benefit = -p.spentM;
            status = AssistantOutcomeStatus.measured;
            note = 'Cancelled before launch; sunk cost ${SimMath.formatMoney(p.spentM)}.';
          } else if (!p.stage.isLive && p.stage != GameProjectStage.endOfSupport) {
            note = 'Pending evaluation: still in ${p.stage.label}.';
            status = AssistantOutcomeStatus.pendingEvaluation;
            keepOpen = true;
          } else {
            benefit = p.lifetimeRevenueM - p.spentM;
            status = AssistantOutcomeStatus.measured;
            note = 'Measured game operating profit ${SimMath.formatMoney(benefit)}.';
          }
        case 'social_found':
          final s = int.tryParse(d.targetId) != null ? state.empire.socialById(int.parse(d.targetId)) : null;
          if (s == null) {
            note = 'Linked social platform not found.';
          } else if (!s.isLive) {
            note = 'Pending evaluation: still in ${s.stage.label}.';
            status = AssistantOutcomeStatus.pendingEvaluation;
            keepOpen = true;
          } else {
            benefit = s.totalRevenueM - s.totalCostM;
            status = AssistantOutcomeStatus.measured;
            note = 'Live with ${s.mauM.toStringAsFixed(1)}M MAU; net ${SimMath.formatMoney(benefit)}.';
          }
        case 'cinema_buy_chain':
        case 'cinema_plf':
        case 'cinema_build':
        case 'cinema_maintenance':
        case 'cinema_price':
          final idx = state.cinemaChains.indexWhere((c) => c.id == d.targetId);
          if (idx >= 0) {
            final ops = CinemaOpsSystem.ensureOps(state, state.cinemaChains[idx]);
            benefit = SimMath.round2(ops.cumulativeProfitM - d.baselineMetricValue);
            status = AssistantOutcomeStatus.measured;
            note = 'Incremental cinema profit delta ${SimMath.formatMoney(benefit)}.';
          } else {
            note = 'Insufficient data: chain not found.';
          }
        case 'ott_launch_market':
        case 'ott_license_title':
        case 'ott_license_series':
        case 'ott_renew_rights':
        case 'ott_commission_movie':
        case 'ott_marketing':
        case 'ott_price_adjust':
        case 'ott_original_series':
        case 'ott_renew_series':
          final p = int.tryParse(d.targetId) != null ? state.platformById(int.parse(d.targetId)) : null;
          if (p != null) {
            final subDelta = SimMath.round2(p.totalPaidSubscribersM - d.baselineMetricValue);
            benefit = 0.0;
            status = AssistantOutcomeStatus.indirectImpact;
            note = 'Incremental subscriber delta: ${subDelta >= 0 ? '+' : ''}${subDelta.toStringAsFixed(2)}M (multi-factor impact).';
          } else {
            status = AssistantOutcomeStatus.insufficientData;
            note = 'Insufficient data to isolate platform effect.';
          }
        case 'finance_repay':
          final estInterestSaved = SimMath.round2(d.actualCostM * 0.08 * 0.25);
          benefit = estInterestSaved;
          status = AssistantOutcomeStatus.estimatedContribution;
          note = 'Estimated quarterly interest saved ~${SimMath.formatMoney(estInterestSaved)} on repaid principal ${SimMath.formatMoney(d.actualCostM)}.';
        default:
          // Strictly NO fake `d.actualCostM * 0.6` multiplier!
          benefit = 0.0;
          status = AssistantOutcomeStatus.indirectImpact;
          note = 'Indirect operating effect — tracked via division P&L.';
      }
      d.outcomeStatus = status;
      d.actualBenefitM = SimMath.round2(benefit);
      d.outcomeNote = note;
      if (keepOpen) {
        d.reviewDay = today + 45;
        d.reviewed = false;
      } else {
        d.reviewed = true;
      }
    }
  }
}
