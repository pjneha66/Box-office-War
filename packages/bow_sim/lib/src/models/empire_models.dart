/// Box Office War v60 — Entertainment Empire models.
///
/// Additive, migration-safe models layered on top of the v50–v52.1 simulation:
///  * Autonomous Executive Assistant profiles, budgets, policies & decisions.
///  * Game development studios, projects & publishing lifecycle.
///  * Social media platforms, creator economy & infrastructure.
///  * Cinema exhibition operations & dynamic pricing.
///  * Corporate groups / subsidiaries, technological eras and the shared IP registry.
library;

import '../core/math_utils.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Era / technology progression
// ─────────────────────────────────────────────────────────────────────────────

enum TechEra {
  traditionalCinema('traditional_cinema', 'Traditional Cinema', 1900),
  homeVideo('home_video', 'Home Video Era', 1980),
  digitalDistribution('digital_distribution', 'Digital Distribution', 1995),
  onlineSubscription('online_subscription', 'Online Subscriptions', 2007),
  mobileGaming('mobile_gaming', 'Mobile Gaming', 2010),
  socialVideo('social_video', 'Social Video', 2014),
  premiumStreaming('premium_streaming', 'Premium Streaming', 2019),
  creatorEconomy('creator_economy', 'Creator Economy', 2023),
  advancedEntertainment('advanced_entertainment', 'Advanced Entertainment Tech', 2032);

  const TechEra(this.id, this.label, this.year);
  final String id;
  final String label;
  final int year;

  static TechEra fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => TechEra.traditionalCinema,
      );

  static TechEra eraForYear(int year) {
    var found = TechEra.traditionalCinema;
    for (final e in values) {
      if (year >= e.year) found = e;
    }
    return found;
  }
}

enum BusinessLine {
  movieStudio('movie_studio', 'Movie Studio', TechEra.traditionalCinema),
  cinemaChain('cinema_chain', 'Cinema Chain', TechEra.traditionalCinema),
  homeVideo('home_video', 'Home Video Label', TechEra.homeVideo),
  animationStudio('animation_studio', 'Animation Studio', TechEra.digitalDistribution),
  ottPlatform('ott_platform', 'OTT Platform', TechEra.onlineSubscription),
  gameStudio('game_studio', 'Game Studio', TechEra.mobileGaming),
  gamePublisher('game_publisher', 'Game Publisher', TechEra.mobileGaming),
  socialPlatform('social_platform', 'Social Platform', TechEra.socialVideo),
  creatorAgency('creator_agency', 'Creator Management Agency', TechEra.creatorEconomy),
  ipLicensing('ip_licensing', 'IP & Franchise Licensing', TechEra.creatorEconomy);

  const BusinessLine(this.id, this.label, this.minEra);
  final String id;
  final String label;
  final TechEra minEra;

  static BusinessLine fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => BusinessLine.movieStudio,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Executive assistants
// ─────────────────────────────────────────────────────────────────────────────

enum AssistantRole {
  movieStudio('movie_studio', 'Movie Studio Assistant'),
  ott('ott', 'OTT Executive Assistant'),
  gameStudio('game_studio', 'Game Studio Assistant'),
  social('social', 'Social Platform Assistant'),
  cinema('cinema', 'Cinema Management Assistant'),
  marketing('marketing', 'Marketing Assistant'),
  finance('finance', 'Finance Assistant'),
  strategy('strategy', 'Corporate Strategy Assistant');

  const AssistantRole(this.id, this.label);
  final String id;
  final String label;

  static AssistantRole fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantRole.movieStudio,
      );
}

enum AssistantMode {
  off('off', 'OFF'),
  manual('manual', 'Manual'),
  advisory('advisory', 'Advisory'),
  autonomous('autonomous', 'Autonomous');

  const AssistantMode(this.id, this.label);
  final String id;
  final String label;

  static AssistantMode fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantMode.manual,
      );
}

enum AssistantObjective {
  maximizeProfit('maximize_profit', 'Maximize Profit'),
  maximizeSubscribers('maximize_subscribers', 'Maximize Subscribers'),
  growUsers('grow_users', 'Increase Active Users'),
  improveRetention('improve_retention', 'Improve Retention'),
  marketShare('market_share', 'Increase Market Share'),
  expandInternational('expand_international', 'Expand Internationally'),
  premiumContent('premium_content', 'Develop Premium Content'),
  cutCosts('cut_costs', 'Reduce Operating Costs'),
  reduceDebt('reduce_debt', 'Reduce Debt'),
  buildFranchise('build_franchise', 'Build Franchise Value'),
  stableCash('stable_cash', 'Maintain Stable Cash Flow'),
  brandReputation('brand_reputation', 'Improve Brand Reputation'),
  distressRecovery('distress_recovery', 'Recover from Financial Distress');

  const AssistantObjective(this.id, this.label);
  final String id;
  final String label;

  static AssistantObjective fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantObjective.maximizeProfit,
      );
}

enum AssistantActionStatus {
  executed('executed', 'Executed'),
  recommended('recommended', 'Advisory Recommendation'),
  pendingApproval('pending_approval', 'Awaiting CEO Approval'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected'),
  blocked('blocked', 'Blocked by Policy'),
  failed('failed', 'Failed'),
  expired('expired', 'Expired'),
  observed('observed', 'Watched');

  const AssistantActionStatus(this.id, this.label);
  final String id;
  final String label;

  static AssistantActionStatus fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantActionStatus.observed,
      );
}

class AssistantLimits {
  AssistantLimits({
    this.dailyLimitM = 25.0,
    this.weeklyLimitM = 80.0,
    this.monthlyLimitM = 250.0,
    this.annualLimitM = 1500.0,
    this.maxTransactionM = 40.0,
    this.minCashReserveM = 60.0,
    this.maxProjectBudgetM = 80.0,
    this.maxAuthorizedDebtM = 0.0,
    this.maxActiveProjects = 3,
    this.riskTolerance = 0.45,
  });

  double dailyLimitM;
  double weeklyLimitM;
  double monthlyLimitM;
  double annualLimitM;
  double maxTransactionM;
  double minCashReserveM;
  double maxProjectBudgetM;
  double maxAuthorizedDebtM;
  int maxActiveProjects;
  double riskTolerance; // 0..1

  Map<String, dynamic> toJson() => {
        'dl': dailyLimitM,
        'wl': weeklyLimitM,
        'ml': monthlyLimitM,
        'al': annualLimitM,
        'mt': maxTransactionM,
        'mr': minCashReserveM,
        'mp': maxProjectBudgetM,
        'md': maxAuthorizedDebtM,
        'ap': maxActiveProjects,
        'rt': riskTolerance,
      };

  factory AssistantLimits.fromJson(Map<String, dynamic> j) => AssistantLimits(
        dailyLimitM: _c(j['dl'], 25.0, 0, 100000),
        weeklyLimitM: _c(j['wl'], 80.0, 0, 100000),
        monthlyLimitM: _c(j['ml'], 250.0, 0, 100000),
        annualLimitM: _c(j['al'], 1500.0, 0, 1000000),
        maxTransactionM: _c(j['mt'], 40.0, 0, 100000),
        minCashReserveM: _c(j['mr'], 60.0, 0, 100000),
        maxProjectBudgetM: _c(j['mp'], 80.0, 0, 100000),
        maxAuthorizedDebtM: _c(j['md'], 0.0, 0, 100000),
        maxActiveProjects: ((j['ap'] is num ? (j['ap'] as num).toInt() : 3).clamp(0, 20)),
        riskTolerance: _c(j['rt'], 0.45, 0, 1),
      );

  static double _c(dynamic v, double fallback, double lo, double hi) =>
      SimMath.clamp(v is num && v.isFinite ? v.toDouble() : fallback, lo, hi);
}

class AssistantApprovalPolicy {
  AssistantApprovalPolicy({
    this.largeProductions = true,
    this.acquisitions = true,
    this.loans = true,
    this.equityIssuance = true,
    this.exclusiveTalent = true,
    this.seriesRenewals = true,
    this.subscriptionPriceChanges = true,
    this.marketExpansion = true,
    this.layoffs = true,
    this.majorLicensing = true,
  });

  bool largeProductions;
  bool acquisitions;
  bool loans;
  bool equityIssuance;
  bool exclusiveTalent;
  bool seriesRenewals;
  bool subscriptionPriceChanges;
  bool marketExpansion;
  bool layoffs;
  bool majorLicensing;

  Map<String, dynamic> toJson() => {
        'lp': largeProductions,
        'aq': acquisitions,
        'ln': loans,
        'eq': equityIssuance,
        'et': exclusiveTalent,
        'sr': seriesRenewals,
        'pc': subscriptionPriceChanges,
        'me': marketExpansion,
        'lo': layoffs,
        'ml': majorLicensing,
      };

  factory AssistantApprovalPolicy.fromJson(Map<String, dynamic> j) =>
      AssistantApprovalPolicy(
        largeProductions: j['lp'] != false,
        acquisitions: j['aq'] != false,
        loans: j['ln'] != false,
        equityIssuance: j['eq'] != false,
        exclusiveTalent: j['et'] != false,
        seriesRenewals: j['sr'] != false,
        subscriptionPriceChanges: j['pc'] != false,
        marketExpansion: j['me'] != false,
        layoffs: j['lo'] != false,
        majorLicensing: j['ml'] != false,
      );
}

/// A measurable objective derived from either a preset task or a custom task.
class AssistantGoal {
  AssistantGoal({
    required this.metricId,
    required this.targetValue,
    required this.deadlineDay,
    required this.label,
    this.startValue = 0.0,
  });

  /// Supported metrics:
  ///  monthlyProfitM, cashM, subscribersM, mauM, gameRevenueAnnualM,
  ///  gameDevSpendAnnualM, socialAdRevenueAnnualM, usersM, debtM,
  ///  marketCount, franchiseValueM, reputation, retention.
  String metricId;
  double targetValue;
  double startValue;
  int deadlineDay;
  String label;

  Map<String, dynamic> toJson() => {
        'm': metricId,
        't': targetValue,
        's': startValue,
        'd': deadlineDay,
        'l': label,
      };

  factory AssistantGoal.fromJson(Map<String, dynamic> j) => AssistantGoal(
        metricId: j['m'] is String ? j['m'] as String : '',
        targetValue: j['t'] is num && (j['t'] as num).isFinite ? (j['t'] as num).toDouble() : 0,
        startValue: j['s'] is num && (j['s'] as num).isFinite ? (j['s'] as num).toDouble() : 0,
        deadlineDay: j['d'] is num ? (j['d'] as num).toInt() : 0,
        label: j['l'] is String ? j['l'] as String : '',
      );
}

class AssistantDecision {
  AssistantDecision({
    required this.id,
    required this.role,
    required this.day,
    required this.actionId,
    required this.summary,
    required this.rationale,
    this.expectedBenefitM = 0.0,
    this.expectedCostM = 0.0,
    this.actualBenefitM = 0.0,
    this.actualCostM = 0.0,
    this.status = AssistantActionStatus.observed,
    this.targetId = '',
    this.entityKey = '',
    this.outcomeStatus = 'pending_evaluation',
    this.baselineMetricValue = 0.0,
    this.metricLabel = '',
    this.reviewDay = 0,
    this.reviewed = false,
    this.outcomeNote = '',
  });

  final int id;
  final AssistantRole role;
  final int day;
  final String actionId;
  final String summary;
  final String rationale;
  final double expectedBenefitM;
  final double expectedCostM;
  double actualBenefitM;
  double actualCostM;
  AssistantActionStatus status;
  String targetId;
  String entityKey;
  /// Honest evaluation state: pending_evaluation | insufficient_data |
  /// indirect_impact | estimated_contribution | measured
  String outcomeStatus;
  double baselineMetricValue;
  String metricLabel;
  int reviewDay;
  bool reviewed;
  String outcomeNote;

  Map<String, dynamic> toJson() => {
        'id': id,
        'r': role.id,
        'd': day,
        'a': actionId,
        'sum': summary,
        'why': rationale,
        'eb': expectedBenefitM,
        'ec': expectedCostM,
        'ab': actualBenefitM,
        'ac': actualCostM,
        'st': status.id,
        'tg': targetId,
        'ek': entityKey,
        'os': outcomeStatus,
        'bm': baselineMetricValue,
        'ml': metricLabel,
        'rv': reviewDay,
        'rd': reviewed,
        'on': outcomeNote,
      };

  static AssistantDecision fromJson(Map<String, dynamic> j) => AssistantDecision(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        role: AssistantRole.fromId(j['r'] is String ? j['r'] as String : 'movie_studio'),
        day: j['d'] is num ? (j['d'] as num).toInt() : 0,
        actionId: j['a'] is String ? j['a'] as String : '',
        summary: j['sum'] is String ? j['sum'] as String : '',
        rationale: j['why'] is String ? j['why'] as String : '',
        expectedBenefitM: _d(j['eb']),
        expectedCostM: _d(j['ec']),
        actualBenefitM: _d(j['ab']),
        actualCostM: _d(j['ac']),
        status: AssistantActionStatus.fromId(j['st'] is String ? j['st'] as String : 'observed'),
        targetId: j['tg'] is String ? j['tg'] as String : '',
        entityKey: j['ek'] is String ? j['ek'] as String : '',
        outcomeStatus: j['os'] is String ? j['os'] as String : 'pending_evaluation',
        baselineMetricValue: _d(j['bm']),
        metricLabel: j['ml'] is String ? j['ml'] as String : '',
        reviewDay: j['rv'] is num ? (j['rv'] as num).toInt() : 0,
        reviewed: j['rd'] == true,
        outcomeNote: j['on'] is String ? j['on'] as String : '',
      );

  static double _d(dynamic v) => v is num && v.isFinite ? v.toDouble() : 0.0;
}

/// A recommendation awaiting explicit CEO approval before execution.
class AssistantApproval {
  AssistantApproval({
    required this.id,
    required this.role,
    required this.actionId,
    required this.summary,
    required this.rationale,
    required this.requestedDay,
    required this.expiresDay,
    this.costM = 0.0,
    this.commitmentM = 0.0,
    this.recurringMonthlyM = 0.0,
    this.requiredReserveM = 0.0,
    this.maxAuthorizedCostM = 0.0,
    this.payerCompanyId = '',
    this.entityKey = '',
    this.permissionKey = '',
    this.expectedBenefitM = 0.0,
    this.targetId = '',
    Map<String, dynamic>? args,
    this.status = 'pending',
  }) : args = Map.of(args ?? const {});

  final int id;
  final AssistantRole role;
  final String actionId;
  final String summary;
  final String rationale;
  final int requestedDay;
  final int expiresDay;
  final double costM;
  final double commitmentM;
  final double recurringMonthlyM;
  final double requiredReserveM;
  final double maxAuthorizedCostM;
  final String payerCompanyId;
  final String entityKey;
  final String permissionKey;
  final double expectedBenefitM;
  final String targetId;
  final Map<String, dynamic> args;
  String status; // pending, approved, rejected, expired

  bool get isPending => status == 'pending';

  Map<String, dynamic> toJson() => {
        'id': id,
        'r': role.id,
        'a': actionId,
        'sum': summary,
        'why': rationale,
        'rqd': requestedDay,
        'ex': expiresDay,
        'c': costM,
        'cm': commitmentM,
        'rm': recurringMonthlyM,
        'rr': requiredReserveM,
        'mx': maxAuthorizedCostM,
        'pc': payerCompanyId,
        'ek': entityKey,
        'pk': permissionKey,
        'eb': expectedBenefitM,
        'tg': targetId,
        'args': args,
        'st': status,
      };

  factory AssistantApproval.fromJson(Map<String, dynamic> j) => AssistantApproval(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        role: AssistantRole.fromId(j['r'] is String ? j['r'] as String : 'movie_studio'),
        actionId: j['a'] is String ? j['a'] as String : '',
        summary: j['sum'] is String ? j['sum'] as String : '',
        rationale: j['why'] is String ? j['why'] as String : '',
        requestedDay: j['rqd'] is num ? (j['rqd'] as num).toInt() : 0,
        expiresDay: j['ex'] is num ? (j['ex'] as num).toInt() : 0,
        costM: AssistantDecision._d(j['c']),
        commitmentM: AssistantDecision._d(j['cm']),
        recurringMonthlyM: AssistantDecision._d(j['rm']),
        requiredReserveM: AssistantDecision._d(j['rr']),
        maxAuthorizedCostM: AssistantDecision._d(j['mx']),
        payerCompanyId: j['pc'] is String ? j['pc'] as String : '',
        entityKey: j['ek'] is String ? j['ek'] as String : '',
        permissionKey: j['pk'] is String ? j['pk'] as String : '',
        expectedBenefitM: AssistantDecision._d(j['eb']),
        targetId: j['tg'] is String ? j['tg'] as String : '',
        args: j['args'] is Map
            ? (j['args'] as Map<dynamic, dynamic>).map((k, v) => MapEntry(k.toString(), v))
            : const {},
        status: j['st'] is String ? j['st'] as String : 'pending',
      );
}

/// Persistent executive assistant configuration + runtime counters.
class AssistantProfile {
  AssistantProfile({
    required this.role,
    this.enabled = false,
    this.mode = AssistantMode.manual,
    AssistantLimits? limits,
    AssistantApprovalPolicy? policy,
    this.primaryObjective = AssistantObjective.maximizeProfit,
    this.secondaryObjective = AssistantObjective.stableCash,
    this.targetMarketId = '',
    this.targetAudience = 'four_quadrant',
    List<String>? preferredGenres,
    this.strategy = 'balanced',
    this.reviewFrequencyDays = 7,
    this.approvalThresholdM = 30.0,
    this.customTask = '',
    List<String>? restrictions,
    List<AssistantGoal>? goals,
    List<AssistantDecision>? decisions,
    this.spentTodayM = 0.0,
    this.spentWeekM = 0.0,
    this.spentMonthM = 0.0,
    this.spentYearM = 0.0,
    this.lastSpendDay = 0,
    this.lastSpendWeek = 0,
    this.lastSpendMonth = 0,
    this.lastSpendYear = 0,
    this.lastPlanDay = -999,
    this.lastReviewDay = -999,
    this.lastReportDay = -999,
    this.lifetimeSpentM = 0.0,
    this.lifetimeExpectedBenefitM = 0.0,
    this.executedCount = 0,
    this.blockedCount = 0,
    this.failedCount = 0,
    this.consecutiveFailures = 0,
    this.cooldownUntilDay = 0,
    this.visualSeed = 0,
  })  : limits = limits ?? AssistantLimits(),
        policy = policy ?? AssistantApprovalPolicy(),
        preferredGenres = List.of(preferredGenres ?? const []),
        restrictions = Set.of(restrictions ?? const []),
        goals = List.of(goals ?? const []),
        decisions = List.of(decisions ?? const []);

  final AssistantRole role;
  bool enabled;

  /// Manual = observe only. Advisory = recommend without spending.
  /// Autonomous = execute within limits/policy.
  AssistantMode mode;
  AssistantLimits limits;
  AssistantApprovalPolicy policy;
  AssistantObjective primaryObjective;
  AssistantObjective secondaryObjective;
  String targetMarketId;
  String targetAudience;
  List<String> preferredGenres;
  String strategy;
  int reviewFrequencyDays;
  double approvalThresholdM;
  String customTask;

  /// Free-form policy flags: e.g. 'no_new_debt', 'no_equity', 'no_acquisitions',
  /// 'protect_franchises', 'no_sell_ip', 'no_layoffs', 'no_price_above_market'.
  Set<String> restrictions;
  List<AssistantGoal> goals;
  List<AssistantDecision> decisions;

  // Runtime budget counters (rolled by AssistantSystem each tick).
  double spentTodayM;
  double spentWeekM;
  double spentMonthM;
  double spentYearM;
  int lastSpendDay;
  int lastSpendWeek;
  int lastSpendMonth;
  int lastSpendYear;
  int lastPlanDay;
  int lastReviewDay;
  int lastReportDay;
  double lifetimeSpentM;
  double lifetimeExpectedBenefitM;
  int executedCount;
  int blockedCount;
  int failedCount;
  int consecutiveFailures;
  int cooldownUntilDay;
  int visualSeed;

  bool get isAutonomous => enabled && mode == AssistantMode.autonomous;
  bool get isAdvisory => enabled && mode == AssistantMode.advisory;

  bool hasRestriction(String id) => restrictions.contains(id);

  bool isApprovalGated(String category) {
    if (approvalThresholdM <= 0) return false;
    return switch (category) {
      'production' => policy.largeProductions,
      'acquisition' => policy.acquisitions,
      'loan' => policy.loans,
      'equity' => policy.equityIssuance,
      'exclusive_talent' => policy.exclusiveTalent,
      'renewal' => policy.seriesRenewals,
      'price_change' => policy.subscriptionPriceChanges,
      'market_expansion' => policy.marketExpansion,
      'layoff' => policy.layoffs,
      'licensing' => policy.majorLicensing,
      _ => false,
    };
  }

  void rollBudgetCounters({
    required int dayIndex,
    required int weekIndex,
    required int year,
    required int month,
  }) {
    if (lastSpendDay != dayIndex) {
      spentTodayM = 0.0;
      lastSpendDay = dayIndex;
    }
    if (lastSpendWeek != weekIndex) {
      spentWeekM = 0.0;
      lastSpendWeek = weekIndex;
    }
    if (lastSpendMonth != year * 12 + month) {
      spentMonthM = 0.0;
      lastSpendMonth = year * 12 + month;
    }
    if (lastSpendYear != year) {
      spentYearM = 0.0;
      lastSpendYear = year;
    }
  }

  Map<String, dynamic> toJson() => {
        'r': role.id,
        'on': enabled,
        'mode': mode.id,
        'lim': limits.toJson(),
        'pol': policy.toJson(),
        'po': primaryObjective.id,
        'so': secondaryObjective.id,
        'tm': targetMarketId,
        'ta': targetAudience,
        'pg': preferredGenres,
        'str': strategy,
        'rf': reviewFrequencyDays,
        'at': approvalThresholdM,
        'ct': customTask,
        'res': restrictions.toList(),
        'goals': goals.map((g) => g.toJson()).toList(),
        'dec': decisions.map((d) => d.toJson()).toList(),
        'sd': spentTodayM,
        'sw': spentWeekM,
        'sm': spentMonthM,
        'sy': spentYearM,
        'lsd': lastSpendDay,
        'lsw': lastSpendWeek,
        'lsm': lastSpendMonth,
        'lsy': lastSpendYear,
        'lpd': lastPlanDay,
        'lrd': lastReviewDay,
        'lrp': lastReportDay,
        'lts': lifetimeSpentM,
        'leb': lifetimeExpectedBenefitM,
        'ec': executedCount,
        'bc': blockedCount,
        'fc': failedCount,
        'cf': consecutiveFailures,
        'cd': cooldownUntilDay,
        'vs': visualSeed,
      };

  factory AssistantProfile.fromJson(Map<String, dynamic> j) {
    final limRaw = j['lim'] is Map ? j['lim'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final polRaw = j['pol'] is Map ? j['pol'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return AssistantProfile(
      role: AssistantRole.fromId(j['r'] is String ? j['r'] as String : 'movie_studio'),
      enabled: j['on'] == true,
      mode: AssistantMode.fromId(j['mode'] is String ? j['mode'] as String : 'manual'),
      limits: AssistantLimits.fromJson(limRaw.map((k, v) => MapEntry(k.toString(), v))),
      policy: AssistantApprovalPolicy.fromJson(polRaw.map((k, v) => MapEntry(k.toString(), v))),
      primaryObjective: AssistantObjective.fromId(j['po'] is String ? j['po'] as String : 'maximize_profit'),
      secondaryObjective: AssistantObjective.fromId(j['so'] is String ? j['so'] as String : 'stable_cash'),
      targetMarketId: j['tm'] is String ? j['tm'] as String : '',
      targetAudience: j['ta'] is String ? j['ta'] as String : 'four_quadrant',
      preferredGenres: j['pg'] is List ? (j['pg'] as List).whereType<String>().toList() : const [],
      strategy: j['str'] is String ? j['str'] as String : 'balanced',
      reviewFrequencyDays: ((j['rf'] is num ? (j['rf'] as num).toInt() : 7).clamp(1, 90)),
      approvalThresholdM: AssistantDecision._d(j['at'] is num ? j['at'] : 30),
      customTask: j['ct'] is String ? j['ct'] as String : '',
      restrictions: j['res'] is List ? (j['res'] as List).whereType<String>().toList() : const [],
      goals: j['goals'] is List
          ? (j['goals'] as List)
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => AssistantGoal.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
              .toList()
          : const [],
      decisions: j['dec'] is List
          ? (j['dec'] as List)
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => AssistantDecision.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
              .toList()
          : const [],
      spentTodayM: AssistantDecision._d(j['sd']),
      spentWeekM: AssistantDecision._d(j['sw']),
      spentMonthM: AssistantDecision._d(j['sm']),
      spentYearM: AssistantDecision._d(j['sy']),
      lastSpendDay: j['lsd'] is num ? (j['lsd'] as num).toInt() : 0,
      lastSpendWeek: j['lsw'] is num ? (j['lsw'] as num).toInt() : 0,
      lastSpendMonth: j['lsm'] is num ? (j['lsm'] as num).toInt() : 0,
      lastSpendYear: j['lsy'] is num ? (j['lsy'] as num).toInt() : 0,
      lastPlanDay: j['lpd'] is num ? (j['lpd'] as num).toInt() : -999,
      lastReviewDay: j['lrd'] is num ? (j['lrd'] as num).toInt() : -999,
      lastReportDay: j['lrp'] is num ? (j['lrp'] as num).toInt() : -999,
      lifetimeSpentM: AssistantDecision._d(j['lts']),
      lifetimeExpectedBenefitM: AssistantDecision._d(j['leb']),
      executedCount: j['ec'] is num ? (j['ec'] as num).toInt() : 0,
      blockedCount: j['bc'] is num ? (j['bc'] as num).toInt() : 0,
      failedCount: j['fc'] is num ? (j['fc'] as num).toInt() : 0,
      consecutiveFailures: j['cf'] is num ? (j['cf'] as num).toInt() : 0,
      cooldownUntilDay: j['cd'] is num ? (j['cd'] as num).toInt() : 0,
      visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
    );
  }
}

class ExecutiveReport {
  ExecutiveReport({
    required this.id,
    required this.periodLabel,
    required this.day,
    required this.kind, // weekly | monthly
    required this.lines,
  });

  final int id;
  final String periodLabel;
  final int day;
  final String kind;
  final List<String> lines;

  Map<String, dynamic> toJson() => {
        'id': id,
        'p': periodLabel,
        'd': day,
        'k': kind,
        'l': lines,
      };

  factory ExecutiveReport.fromJson(Map<String, dynamic> j) => ExecutiveReport(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        periodLabel: j['p'] is String ? j['p'] as String : '',
        day: j['d'] is num ? (j['d'] as num).toInt() : 0,
        kind: j['k'] is String ? j['k'] as String : 'weekly',
        lines: j['l'] is List ? (j['l'] as List).whereType<String>().toList() : const [],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Game development & publishing
// ─────────────────────────────────────────────────────────────────────────────

enum GameStudioTier {
  indie('indie', 'Independent Studio', 6, 12, 0.9),
  mobile('mobile', 'Mobile Studio', 14, 40, 1.8),
  midSize('midsize', 'Mid-Sized Studio', 35, 120, 4.5),
  aaa('aaa', 'AAA Studio', 80, 400, 14.0);

  const GameStudioTier(this.id, this.label, this.baseStaff, this.maxStaff, this.monthlyPayrollM);
  final String id;
  final String label;
  final int baseStaff;
  final int maxStaff;
  final double monthlyPayrollM;

  static GameStudioTier fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GameStudioTier.indie,
      );
}

enum GamePlatform {
  android('android', 'Android', 0.72, 0.16, 0.30),
  ios('ios', 'iOS', 0.78, 0.18, 0.32),
  pc('pc', 'PC', 0.80, 0.14, 0.35),
  console('console', 'Console (fictional)', 0.70, 0.26, 0.25),
  handheld('handheld', 'Handheld', 0.74, 0.20, 0.25),
  cloud('cloud', 'Cloud Gaming', 0.62, 0.22, 0.22);

  const GamePlatform(this.id, this.label, this.revenueShare, this.commissionRate, this.addressableShare);
  final String id;
  final String label;
  final double revenueShare; // relative unit demand weight
  final double commissionRate; // store/platform cut
  final double addressableShare; // fraction of the player base reachable

  static GamePlatform fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GamePlatform.android,
      );
}

enum GameGenre {
  action('action', 'Action', 1.05, 0.45),
  adventure('adventure', 'Adventure', 0.95, 0.40),
  rpg('rpg', 'RPG', 1.00, 0.55),
  sports('sports', 'Sports', 1.05, 0.48),
  racing('racing', 'Racing', 0.92, 0.42),
  horror('horror', 'Horror', 0.88, 0.35),
  simulation('simulation', 'Simulation', 0.90, 0.50),
  strategy('strategy', 'Strategy', 0.88, 0.52),
  fighting('fighting', 'Fighting', 0.85, 0.38),
  puzzle('puzzle', 'Puzzle', 0.82, 0.30),
  platformer('platformer', 'Platformer', 0.88, 0.34),
  openWorld('open_world', 'Open World', 1.10, 0.65),
  multiplayer('multiplayer', 'Multiplayer', 1.02, 0.60),
  casual('casual', 'Casual', 0.85, 0.28);

  const GameGenre(this.id, this.label, this.demandMult, this.costIntensity);
  final String id;
  final String label;
  final double demandMult;
  final double costIntensity;

  static GameGenre fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GameGenre.action,
      );
}

enum GameMonetization {
  premium('premium', 'Premium Purchase'),
  freeToPlay('f2p', 'Free-to-Play'),
  adSupported('ad_supported', 'Ad-Supported'),
  subscription('subscription', 'Subscription Catalog');

  const GameMonetization(this.id, this.label);
  final String id;
  final String label;

  static GameMonetization fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GameMonetization.premium,
      );
}

enum GameProjectStage {
  concept('concept', 'Concept & Pre-Production', 14),
  design('design', 'Game Design', 21),
  prototype('prototype', 'Prototype', 28),
  production('production', 'Full Production', 70),
  alpha('alpha', 'Alpha', 30),
  beta('beta', 'Beta', 21),
  qa('qa', 'Quality Assurance', 18),
  releasePrep('release_prep', 'Release Preparation', 10),
  launched('launched', 'Launched', 0),
  liveOps('live_ops', 'Post-Launch Support', 0),
  endOfSupport('end_of_support', 'End of Support', 0),
  cancelled('cancelled', 'Cancelled', 0);

  const GameProjectStage(this.id, this.label, this.baseDays);
  final String id;
  final String label;
  final int baseDays;

  bool get isPreLaunch =>
      this == concept ||
      this == design ||
      this == prototype ||
      this == production ||
      this == alpha ||
      this == beta ||
      this == qa ||
      this == releasePrep;

  bool get isLive => this == launched || this == liveOps;

  static GameProjectStage fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GameProjectStage.concept,
      );
}

class GameStudio {
  GameStudio({
    required this.id,
    required this.ownerCompanyId,
    required this.name,
    required this.tier,
    this.staff = 6,
    this.reputation = 30.0,
    this.techLevel = 1,
    this.engineId = 'inhouse',
    this.foundedDay = 0,
    this.marketingBudgetMonthlyM = 0.0,
    this.visualSeed = 0,
    this.totalRevenueM = 0.0,
    this.totalCostM = 0.0,
    this.gamesShipped = 0,
    this.qualityAssuranceLevel = 1,
  });

  final int id;
  final String ownerCompanyId;
  String name;
  GameStudioTier tier;
  int staff;
  double reputation;
  int techLevel; // 1..10
  String engineId; // inhouse, unreal_like, unity_like, proprietary
  int foundedDay;
  double marketingBudgetMonthlyM;
  int visualSeed;
  double totalRevenueM;
  double totalCostM;
  int gamesShipped;
  int qualityAssuranceLevel; // 1..5

  double get monthlyPayrollM {
    final perHead = switch (tier) {
      GameStudioTier.indie => 0.0085,
      GameStudioTier.mobile => 0.011,
      GameStudioTier.midSize => 0.013,
      GameStudioTier.aaa => 0.016,
    };
    return SimMath.round2(staff * perHead);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        'n': name,
        'tier': tier.id,
        'st': staff,
        'rep': reputation,
        'tech': techLevel,
        'eng': engineId,
        'fd': foundedDay,
        'mkt': marketingBudgetMonthlyM,
        'vs': visualSeed,
        'rev': totalRevenueM,
        'cost': totalCostM,
        'ship': gamesShipped,
        'qal': qualityAssuranceLevel,
      };

  factory GameStudio.fromJson(Map<String, dynamic> j) => GameStudio(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
        name: j['n'] is String ? j['n'] as String : 'Game Studio',
        tier: GameStudioTier.fromId(j['tier'] is String ? j['tier'] as String : 'indie'),
        staff: (j['st'] is num ? (j['st'] as num).toInt() : 6).clamp(1, 2000),
        reputation: SimMath.clamp(AssistantDecision._d(j['rep'] is num ? j['rep'] : 30), 0, 100),
        techLevel: (j['tech'] is num ? (j['tech'] as num).toInt() : 1).clamp(1, 10),
        engineId: j['eng'] is String ? j['eng'] as String : 'inhouse',
        foundedDay: j['fd'] is num ? (j['fd'] as num).toInt() : 0,
        marketingBudgetMonthlyM: AssistantDecision._d(j['mkt']),
        visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
        totalRevenueM: AssistantDecision._d(j['rev']),
        totalCostM: AssistantDecision._d(j['cost']),
        gamesShipped: j['ship'] is num ? (j['ship'] as num).toInt() : 0,
        qualityAssuranceLevel: (j['qal'] is num ? (j['qal'] as num).toInt() : 1).clamp(1, 5),
      );
}

class GameProject {
  GameProject({
    required this.id,
    required this.studioId,
    required this.ownerCompanyId,
    required this.title,
    required this.genreId,
    required List<String> platforms,
    required this.monetization,
    this.stage = GameProjectStage.concept,
    this.stageDaysLeft = 14,
    this.budgetM = 5.0,
    this.spentM = 0.0,
    this.teamSize = 6,
    this.engineId = 'inhouse',
    this.artDirection = 'stylized',
    this.scope = 'medium',
    this.storyQuality = 55.0,
    this.techQuality = 55.0,
    this.gameplayQuality = 55.0,
    this.bugLevel = 8.0,
    this.delayDays = 0,
    this.qualityOverall = 50.0,
    this.criticScore = 0.0,
    this.userScore = 0.0,
    this.unitsSoldM = 0.0,
    this.mauM = 0.0,
    this.revenueM = 0.0,
    this.revenueThisMonthM = 0.0,
    this.lifetimeRevenueM = 0.0,
    this.marketingSpendM = 0.0,
    this.serverCostM = 0.0,
    this.refundRate = 0.02,
    this.launchDay = 0,
    this.lastSalesDay = 0,
    this.liveServiceMonths = 0,
    this.isLiveService = false,
    this.franchiseId = 0,
    this.sequelOfId = 0,
    this.cancelled = false,
    this.visualSeed = 0,
    this.hype = 0.0,
    this.salesCurve = 1.0,
    this.salesWindowMonths = 0,
  }) : platforms = List.of(platforms);

  final int id;
  final int studioId;
  final String ownerCompanyId;
  String title;
  String genreId;
  final List<String> platforms;
  GameMonetization monetization;
  GameProjectStage stage;
  int stageDaysLeft;
  double budgetM;
  double spentM;
  int teamSize;
  String engineId;
  String artDirection;
  String scope;
  double storyQuality;
  double techQuality;
  double gameplayQuality;
  double bugLevel;
  int delayDays;
  double qualityOverall;
  double criticScore;
  double userScore;
  double unitsSoldM;
  double mauM;
  double revenueM;
  double revenueThisMonthM;
  double lifetimeRevenueM;
  double marketingSpendM;
  double serverCostM;
  double refundRate;
  int launchDay;
  int lastSalesDay;
  int liveServiceMonths;
  bool isLiveService;
  int franchiseId;
  int sequelOfId;
  bool cancelled;
  int visualSeed;
  double hype;
  double salesCurve;
  int salesWindowMonths;

  double get remainingBudgetM => SimMath.round2((budgetM - spentM).clamp(0.0, budgetM));

  Map<String, dynamic> toJson() => {
        'id': id,
        'sid': studioId,
        'own': ownerCompanyId,
        't': title,
        'g': genreId,
        'pl': platforms,
        'mon': monetization.id,
        'stg': stage.id,
        'sdl': stageDaysLeft,
        'b': budgetM,
        'sp': spentM,
        'team': teamSize,
        'eng': engineId,
        'art': artDirection,
        'scope': scope,
        'sq': storyQuality,
        'tq': techQuality,
        'gq': gameplayQuality,
        'bug': bugLevel,
        'dl': delayDays,
        'q': qualityOverall,
        'cr': criticScore,
        'us': userScore,
        'units': unitsSoldM,
        'mau': mauM,
        'rev': revenueM,
        'rtm': revenueThisMonthM,
        'lrev': lifetimeRevenueM,
        'mkt': marketingSpendM,
        'srv': serverCostM,
        'ref': refundRate,
        'ld': launchDay,
        'lsd': lastSalesDay,
        'lsm': liveServiceMonths,
        'lives': isLiveService,
        'fr': franchiseId,
        'sqo': sequelOfId,
        'can': cancelled,
        'vs': visualSeed,
        'hyp': hype,
        'sc': salesCurve,
        'swm': salesWindowMonths,
      };

  factory GameProject.fromJson(Map<String, dynamic> j) => GameProject(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        studioId: j['sid'] is num ? (j['sid'] as num).toInt() : 0,
        ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
        title: j['t'] is String ? j['t'] as String : 'Untitled Game',
        genreId: j['g'] is String ? j['g'] as String : 'action',
        platforms: j['pl'] is List
            ? (j['pl'] as List).whereType<String>().toList()
            : const ['android'],
        monetization: GameMonetization.fromId(j['mon'] is String ? j['mon'] as String : 'premium'),
        stage: GameProjectStage.fromId(j['stg'] is String ? j['stg'] as String : 'concept'),
        stageDaysLeft: j['sdl'] is num ? (j['sdl'] as num).toInt() : 14,
        budgetM: AssistantDecision._d(j['b'] is num ? j['b'] : 5),
        spentM: AssistantDecision._d(j['sp']),
        teamSize: (j['team'] is num ? (j['team'] as num).toInt() : 6).clamp(1, 1000),
        engineId: j['eng'] is String ? j['eng'] as String : 'inhouse',
        artDirection: j['art'] is String ? j['art'] as String : 'stylized',
        scope: j['scope'] is String ? j['scope'] as String : 'medium',
        storyQuality: SimMath.clamp(AssistantDecision._d(j['sq'] is num ? j['sq'] : 55), 5, 99),
        techQuality: SimMath.clamp(AssistantDecision._d(j['tq'] is num ? j['tq'] : 55), 5, 99),
        gameplayQuality: SimMath.clamp(AssistantDecision._d(j['gq'] is num ? j['gq'] : 55), 5, 99),
        bugLevel: SimMath.clamp(AssistantDecision._d(j['bug'] is num ? j['bug'] : 8), 0, 100),
        delayDays: j['dl'] is num ? (j['dl'] as num).toInt() : 0,
        qualityOverall: SimMath.clamp(AssistantDecision._d(j['q'] is num ? j['q'] : 50), 5, 99),
        criticScore: AssistantDecision._d(j['cr']),
        userScore: AssistantDecision._d(j['us']),
        unitsSoldM: AssistantDecision._d(j['units']),
        mauM: AssistantDecision._d(j['mau']),
        revenueM: AssistantDecision._d(j['rev']),
        revenueThisMonthM: AssistantDecision._d(j['rtm']),
        lifetimeRevenueM: AssistantDecision._d(j['lrev']),
        marketingSpendM: AssistantDecision._d(j['mkt']),
        serverCostM: AssistantDecision._d(j['srv']),
        refundRate: AssistantDecision._d(j['ref']),
        launchDay: j['ld'] is num ? (j['ld'] as num).toInt() : 0,
        lastSalesDay: j['lsd'] is num ? (j['lsd'] as num).toInt() : 0,
        liveServiceMonths: j['lsm'] is num ? (j['lsm'] as num).toInt() : 0,
        isLiveService: j['lives'] == true,
        franchiseId: j['fr'] is num ? (j['fr'] as num).toInt() : 0,
        sequelOfId: j['sqo'] is num ? (j['sqo'] as num).toInt() : 0,
        cancelled: j['can'] == true,
        visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
        hype: SimMath.clamp(AssistantDecision._d(j['hyp']), 0, 100),
        salesCurve: SimMath.clamp(AssistantDecision._d(j['sc'] is num ? j['sc'] : 1.0), 0.0, 5.0),
        salesWindowMonths: j['swm'] is num ? (j['swm'] as num).toInt() : 0,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Social platforms
// ─────────────────────────────────────────────────────────────────────────────

enum SocialCategory {
  shortVideo('short_video', 'Short-Form Video', 1.12),
  longVideo('long_video', 'Long-Form Video', 0.98),
  photo('photo', 'Photo Sharing', 0.86),
  microblog('microblog', 'Microblogging', 0.82),
  community('community', 'Community Discussion', 0.78),
  liveStreaming('live_streaming', 'Live Streaming', 0.95),
  creatorSubscription('creator_subscription', 'Creator Subscription', 0.88),
  fanCommunity('fan_community', 'Entertainment Fan Community', 0.80);

  const SocialCategory(this.id, this.label, this.engagementMult);
  final String id;
  final String label;
  final double engagementMult;

  static SocialCategory fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => SocialCategory.shortVideo,
      );
}

enum SocialStage {
  concept('concept', 'Product Concept', 14),
  prototype('prototype', 'Prototype', 21),
  backend('backend', 'Backend Development', 35),
  mobileApp('mobile_app', 'Mobile Application', 35),
  recommendations('recommendations', 'Recommendation Systems', 35),
  creatorTools('creator_tools', 'Creator Tools', 28),
  adTools('ad_tools', 'Advertising Tools', 28),
  beta('beta', 'Beta Testing', 21),
  launched('launched', 'Public Launch', 0),
  scaling('scaling', 'Regional Expansion', 0);

  const SocialStage(this.id, this.label, this.baseDays);
  final String id;
  final String label;
  final int baseDays;

  bool get isPreLaunch => this != launched && this != scaling;

  static SocialStage fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => SocialStage.concept,
      );
}

class SocialPlatform {
  SocialPlatform({
    required this.id,
    required this.ownerCompanyId,
    required this.name,
    required this.category,
    this.stage = SocialStage.concept,
    this.stageDaysLeft = 14,
    this.registeredUsersM = 0.0,
    this.mauM = 0.0,
    this.dauM = 0.0,
    this.creatorsK = 0.0,
    this.engagementMinutes = 0.0,
    this.retention30 = 0.0,
    this.infraLevel = 1,
    this.moderationLevel = 1,
    this.recsysLevel = 1,
    this.adTechLevel = 1,
    this.creatorToolsLevel = 1,
    this.creatorFundMonthlyM = 0.0,
    this.marketingMonthlyM = 0.0,
    this.moderationBudgetMonthlyM = 0.0,
    this.adRevenueM = 0.0,
    this.subscriptionRevenueM = 0.0,
    this.creatorPayoutsM = 0.0,
    this.infraCostM = 0.0,
    this.moderationCostM = 0.0,
    this.totalRevenueM = 0.0,
    this.totalCostM = 0.0,
    this.launchedDay = 0,
    this.reputation = 50.0,
    this.contentQuality = 50.0,
    this.churnMonthly = 0.06,
    List<String>? markets,
    this.visualSeed = 0,
    this.lastTickMonth = 0,
    this.betaUsersM = 0.0,
    this.satisfaction = 55.0,
    this.userGeneratedContentM = 0.0,
  }) : markets = List.of(markets ?? const ['us_ca']);

  final int id;
  final String ownerCompanyId;
  String name;
  SocialCategory category;
  SocialStage stage;
  int stageDaysLeft;
  double registeredUsersM;
  double mauM;
  double dauM;
  double creatorsK;
  double engagementMinutes;
  double retention30;
  int infraLevel; // 1..10
  int moderationLevel; // 1..5
  int recsysLevel; // 1..10
  int adTechLevel; // 1..10
  int creatorToolsLevel; // 1..10
  double creatorFundMonthlyM;
  double marketingMonthlyM;
  double moderationBudgetMonthlyM;
  double adRevenueM;
  double subscriptionRevenueM;
  double creatorPayoutsM;
  double infraCostM;
  double moderationCostM;
  double totalRevenueM;
  double totalCostM;
  int launchedDay;
  double reputation;
  double contentQuality;
  double churnMonthly;
  List<String> markets;
  int visualSeed;
  int lastTickMonth;
  double betaUsersM;
  double satisfaction;
  double userGeneratedContentM;

  bool get isLive => stage == SocialStage.launched || stage == SocialStage.scaling;
  double get revenuePerMau => mauM > 0.001 ? totalRevenueM / mauM : 0.0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        'n': name,
        'cat': category.id,
        'stg': stage.id,
        'sdl': stageDaysLeft,
        'reg': registeredUsersM,
        'mau': mauM,
        'dau': dauM,
        'cr': creatorsK,
        'eng': engagementMinutes,
        'ret': retention30,
        'inf': infraLevel,
        'mod': moderationLevel,
        'rec': recsysLevel,
        'adt': adTechLevel,
        'ct': creatorToolsLevel,
        'cf': creatorFundMonthlyM,
        'mkt': marketingMonthlyM,
        'mb': moderationBudgetMonthlyM,
        'adr': adRevenueM,
        'subr': subscriptionRevenueM,
        'pay': creatorPayoutsM,
        'ic': infraCostM,
        'mc': moderationCostM,
        'trev': totalRevenueM,
        'tcost': totalCostM,
        'ld': launchedDay,
        'rep': reputation,
        'cq': contentQuality,
        'churn': churnMonthly,
        'mk': markets,
        'vs': visualSeed,
        'ltm': lastTickMonth,
        'bu': betaUsersM,
        'sat': satisfaction,
        'ugc': userGeneratedContentM,
      };

  factory SocialPlatform.fromJson(Map<String, dynamic> j) => SocialPlatform(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
        name: j['n'] is String ? j['n'] as String : 'Social Platform',
        category: SocialCategory.fromId(j['cat'] is String ? j['cat'] as String : 'short_video'),
        stage: SocialStage.fromId(j['stg'] is String ? j['stg'] as String : 'concept'),
        stageDaysLeft: j['sdl'] is num ? (j['sdl'] as num).toInt() : 14,
        registeredUsersM: AssistantDecision._d(j['reg']),
        mauM: AssistantDecision._d(j['mau']),
        dauM: AssistantDecision._d(j['dau']),
        creatorsK: AssistantDecision._d(j['cr']),
        engagementMinutes: AssistantDecision._d(j['eng']),
        retention30: AssistantDecision._d(j['ret']),
        infraLevel: (j['inf'] is num ? (j['inf'] as num).toInt() : 1).clamp(1, 10),
        moderationLevel: (j['mod'] is num ? (j['mod'] as num).toInt() : 1).clamp(1, 5),
        recsysLevel: (j['rec'] is num ? (j['rec'] as num).toInt() : 1).clamp(1, 10),
        adTechLevel: (j['adt'] is num ? (j['adt'] as num).toInt() : 1).clamp(1, 10),
        creatorToolsLevel: (j['ct'] is num ? (j['ct'] as num).toInt() : 1).clamp(1, 10),
        creatorFundMonthlyM: AssistantDecision._d(j['cf']),
        marketingMonthlyM: AssistantDecision._d(j['mkt']),
        moderationBudgetMonthlyM: AssistantDecision._d(j['mb']),
        adRevenueM: AssistantDecision._d(j['adr']),
        subscriptionRevenueM: AssistantDecision._d(j['subr']),
        creatorPayoutsM: AssistantDecision._d(j['pay']),
        infraCostM: AssistantDecision._d(j['ic']),
        moderationCostM: AssistantDecision._d(j['mc']),
        totalRevenueM: AssistantDecision._d(j['trev']),
        totalCostM: AssistantDecision._d(j['tcost']),
        launchedDay: j['ld'] is num ? (j['ld'] as num).toInt() : 0,
        reputation: SimMath.clamp(AssistantDecision._d(j['rep'] is num ? j['rep'] : 50), 0, 100),
        contentQuality: SimMath.clamp(AssistantDecision._d(j['cq'] is num ? j['cq'] : 50), 0, 100),
        churnMonthly: SimMath.clamp(AssistantDecision._d(j['churn']), 0, 1),
        markets: j['mk'] is List ? (j['mk'] as List).whereType<String>().toList() : const ['us_ca'],
        visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
        lastTickMonth: j['ltm'] is num ? (j['ltm'] as num).toInt() : 0,
        betaUsersM: AssistantDecision._d(j['bu']),
        satisfaction: SimMath.clamp(AssistantDecision._d(j['sat']), 0, 100),
        userGeneratedContentM: AssistantDecision._d(j['ugc']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Cinema operations
// ─────────────────────────────────────────────────────────────────────────────

class CinemaOpsState {
  CinemaOpsState({
    required this.chainId,
    this.ticketPriceIndex = 1.0,
    this.concessionSpendPerPatron = 0.0,
    this.occupancyTarget = 0.35,
    this.maintenanceBacklog = 0.0,
    this.operatorCompanyId = '',
    this.lastWeekendAttendanceM = 0.0,
    this.lastWeekendRevenueM = 0.0,
    this.lastWeekendConcessionsM = 0.0,
    this.lastWeekendOpexM = 0.0,
    this.cumulativeRevenueM = 0.0,
    this.cumulativeProfitM = 0.0,
    this.premiumFormatInvestment = 0.0,
  });

  final String chainId;
  double ticketPriceIndex; // 0.7..1.6
  double concessionSpendPerPatron; // $ per attendee
  double occupancyTarget;
  double maintenanceBacklog; // 0..100; degrades screens & satisfaction
  String operatorCompanyId;
  double lastWeekendAttendanceM;
  double lastWeekendRevenueM;
  double lastWeekendConcessionsM;
  double lastWeekendOpexM;
  double cumulativeRevenueM;
  double cumulativeProfitM;
  double premiumFormatInvestment;

  Map<String, dynamic> toJson() => {
        'c': chainId,
        'pi': ticketPriceIndex,
        'csp': concessionSpendPerPatron,
        'ot': occupancyTarget,
        'mb': maintenanceBacklog,
        'op': operatorCompanyId,
        'la': lastWeekendAttendanceM,
        'lr': lastWeekendRevenueM,
        'lc': lastWeekendConcessionsM,
        'lo': lastWeekendOpexM,
        'cr': cumulativeRevenueM,
        'cp': cumulativeProfitM,
        'pf': premiumFormatInvestment,
      };

  factory CinemaOpsState.fromJson(Map<String, dynamic> j) => CinemaOpsState(
        chainId: j['c'] is String ? j['c'] as String : '',
        ticketPriceIndex: SimMath.clamp(AssistantDecision._d(j['pi'] is num ? j['pi'] : 1.0), 0.6, 1.8),
        concessionSpendPerPatron: AssistantDecision._d(j['csp']),
        occupancyTarget: SimMath.clamp(AssistantDecision._d(j['ot'] is num ? j['ot'] : 0.35), 0.05, 0.9),
        maintenanceBacklog: SimMath.clamp(AssistantDecision._d(j['mb']), 0, 100),
        operatorCompanyId: j['op'] is String ? j['op'] as String : '',
        lastWeekendAttendanceM: AssistantDecision._d(j['la']),
        lastWeekendRevenueM: AssistantDecision._d(j['lr']),
        lastWeekendConcessionsM: AssistantDecision._d(j['lc']),
        lastWeekendOpexM: AssistantDecision._d(j['lo']),
        cumulativeRevenueM: AssistantDecision._d(j['cr']),
        cumulativeProfitM: AssistantDecision._d(j['cp']),
        premiumFormatInvestment: AssistantDecision._d(j['pf']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared IP registry
// ─────────────────────────────────────────────────────────────────────────────

class IpAsset {
  IpAsset({
    required this.id,
    required this.name,
    required this.ownerCompanyId,
    required this.kind, // franchise, movie, series, character, game
    this.sourceId = 0,
    this.franchiseId = 0,
    this.commercialValueM = 0.0,
    this.licensingRevenueM = 0.0,
    this.licensingDeals = 0,
    this.protectedAsset = false,
    this.createdDay = 0,
    this.visualSeed = 0,
  });

  final int id;
  String name;
  String ownerCompanyId;
  String kind;
  int sourceId;
  int franchiseId;
  double commercialValueM;
  double licensingRevenueM;
  int licensingDeals;
  bool protectedAsset;
  int createdDay;
  int visualSeed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'own': ownerCompanyId,
        'k': kind,
        'src': sourceId,
        'fr': franchiseId,
        'val': commercialValueM,
        'lrev': licensingRevenueM,
        'ld': licensingDeals,
        'prot': protectedAsset,
        'cd': createdDay,
        'vs': visualSeed,
      };

  factory IpAsset.fromJson(Map<String, dynamic> j) => IpAsset(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        name: j['n'] is String ? j['n'] as String : 'IP Asset',
        ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
        kind: j['k'] is String ? j['k'] as String : 'franchise',
        sourceId: j['src'] is num ? (j['src'] as num).toInt() : 0,
        franchiseId: j['fr'] is num ? (j['fr'] as num).toInt() : 0,
        commercialValueM: AssistantDecision._d(j['val']),
        licensingRevenueM: AssistantDecision._d(j['lrev']),
        licensingDeals: j['ld'] is num ? (j['ld'] as num).toInt() : 0,
        protectedAsset: j['prot'] == true,
        createdDay: j['cd'] is num ? (j['cd'] as num).toInt() : 0,
        visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
      );
}

/// Root container for every v60 expansion subsystem, persisted inside WorldState.
class EmpireState {
  EmpireState({
    Map<String, AssistantProfile>? assistants,
    List<AssistantApproval>? approvals,
    List<ExecutiveReport>? reports,
    this.emergencyStop = false,
    List<GameStudio>? gameStudios,
    List<GameProject>? gameProjects,
    List<SocialPlatform>? socialPlatforms,
    Map<String, CinemaOpsState>? cinemaOps,
    List<IpAsset>? ipAssets,
    int? assistantCounter,
    int? reportCounter,
    int? eraUnlockedYear,
    this.sandboxUnlockAll = false,
    Map<String, double>? rndSpendByRole,
    this.lastSocialTickMonth = 0,
    this.assistantEnabledOnce = false,
    List<String>? milestones,
  })  : assistants = Map.of(assistants ?? const {}),
        approvals = List.of(approvals ?? const []),
        reports = List.of(reports ?? const []),
        gameStudios = List.of(gameStudios ?? const []),
        gameProjects = List.of(gameProjects ?? const []),
        socialPlatforms = List.of(socialPlatforms ?? const []),
        cinemaOps = Map.of(cinemaOps ?? const {}),
        ipAssets = List.of(ipAssets ?? const []),
        assistantCounter = assistantCounter ?? 1,
        reportCounter = reportCounter ?? 1,
        eraUnlockedYear = eraUnlockedYear ?? 0,
        rndSpendByRole = Map.of(rndSpendByRole ?? const {}),
        milestones = List.of(milestones ?? const []) {
    for (final role in AssistantRole.values) {
      this.assistants.putIfAbsent(role.id, () => AssistantProfile(role: role));
    }
  }

  Map<String, AssistantProfile> assistants;
  List<AssistantApproval> approvals;
  List<ExecutiveReport> reports;
  bool emergencyStop; // halts ALL autonomous execution; obligations continue
  List<GameStudio> gameStudios;
  List<GameProject> gameProjects;
  List<SocialPlatform> socialPlatforms;
  Map<String, CinemaOpsState> cinemaOps;
  List<IpAsset> ipAssets;
  int assistantCounter;
  int reportCounter;
  int eraUnlockedYear;
  bool sandboxUnlockAll;
  Map<String, double> rndSpendByRole;
  int lastSocialTickMonth;
  bool assistantEnabledOnce;
  List<String> milestones;

  AssistantProfile assistant(AssistantRole role) =>
      assistants.putIfAbsent(role.id, () => AssistantProfile(role: role));

  List<AssistantApproval> get pendingApprovals =>
      approvals.where((a) => a.isPending).toList();

  GameStudio? studioById(int id) {
    for (final s in gameStudios) {
      if (s.id == id) return s;
    }
    return null;
  }

  GameProject? projectById(int id) {
    for (final p in gameProjects) {
      if (p.id == id) return p;
    }
    return null;
  }

  SocialPlatform? socialById(int id) {
    for (final s in socialPlatforms) {
      if (s.id == id) return s;
    }
    return null;
  }

  int nextAssistantId() => assistantCounter++;

  int nextReportId() => reportCounter++;

  Map<String, dynamic> toJson() => {
        'ast': assistants.map((k, v) => MapEntry(k, v.toJson())),
        'apr': approvals.map((a) => a.toJson()).toList(),
        'rep': reports.map((r) => r.toJson()).toList(),
        'stop': emergencyStop,
        'gs': gameStudios.map((s) => s.toJson()).toList(),
        'gp': gameProjects.map((p) => p.toJson()).toList(),
        'soc': socialPlatforms.map((s) => s.toJson()).toList(),
        'cin': cinemaOps.map((k, v) => MapEntry(k, v.toJson())),
        'ip': ipAssets.map((a) => a.toJson()).toList(),
        'ac': assistantCounter,
        'rc': reportCounter,
        'euy': eraUnlockedYear,
        'sua': sandboxUnlockAll,
        'rs': rndSpendByRole,
        'lst': lastSocialTickMonth,
        'aeo': assistantEnabledOnce,
        'ms': milestones,
      };

  factory EmpireState.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String k, T Function(Map<String, dynamic>) fn) {
      final raw = j[k];
      if (raw is! List) return [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => fn(m.map((kk, v) => MapEntry(kk.toString(), v))))
          .toList();
    }

    final ast = <String, AssistantProfile>{};
    if (j['ast'] is Map) {
      (j['ast'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is Map) {
          ast[k.toString()] = AssistantProfile.fromJson(
              v.map((kk, vv) => MapEntry(kk.toString(), vv)));
        }
      });
    }
    final cin = <String, CinemaOpsState>{};
    if (j['cin'] is Map) {
      (j['cin'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is Map) {
          cin[k.toString()] = CinemaOpsState.fromJson(
              v.map((kk, vv) => MapEntry(kk.toString(), vv)));
        }
      });
    }
    final rs = <String, double>{};
    if (j['rs'] is Map) {
      (j['rs'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is num && v.isFinite) rs[k.toString()] = v.toDouble();
      });
    }
    return EmpireState(
      assistants: ast,
      approvals: list('apr', AssistantApproval.fromJson),
      reports: list('rep', ExecutiveReport.fromJson),
      emergencyStop: j['stop'] == true,
      gameStudios: list('gs', GameStudio.fromJson),
      gameProjects: list('gp', GameProject.fromJson),
      socialPlatforms: list('soc', SocialPlatform.fromJson),
      cinemaOps: cin,
      ipAssets: list('ip', IpAsset.fromJson),
      assistantCounter: j['ac'] is num ? (j['ac'] as num).toInt() : 1,
      reportCounter: j['rc'] is num ? (j['rc'] as num).toInt() : 1,
      eraUnlockedYear: j['euy'] is num ? (j['euy'] as num).toInt() : 0,
      sandboxUnlockAll: j['sua'] == true,
      rndSpendByRole: rs,
      lastSocialTickMonth: j['lst'] is num ? (j['lst'] as num).toInt() : 0,
      assistantEnabledOnce: j['aeo'] == true,
      milestones: j['ms'] is List ? (j['ms'] as List).whereType<String>().toList() : const [],
    );
  }
}
