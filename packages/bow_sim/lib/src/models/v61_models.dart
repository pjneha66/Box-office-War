/// Box Office War v61.0.0 — Intelligent Empire additive models.
///
/// Layered cleanly on top of v50–v60 under `WorldState.v61` (JSON key `'v61'`).
/// Covers Assistant 2.0 tasks/evaluations/reservations/per-business profiles,
/// Creative Script Studio, Characters & Casting, Cinematic Universes & Phases,
/// Episode-level Series metadata, Game Publishing & DLC, Social Creators &
/// Organic Trends, Title-level Cinema Bookings, Interactive News Articles,
/// Historical Analytics Snapshots, and Personalized Focus Settings.
library;

import '../core/math_utils.dart';

double _v61d(dynamic v, [double fallback = 0.0]) =>
    v is num && v.isFinite ? v.toDouble() : fallback;

int _v61i(dynamic v, [int fallback = 0]) =>
    v is num && v.isFinite ? v.toInt() : fallback;

String _v61s(dynamic v, [String fallback = '']) => v is String ? v : fallback;

List<String> _v61sl(dynamic v) =>
    v is List ? v.whereType<String>().toList() : <String>[];

List<int> _v61il(dynamic v) =>
    v is List ? v.whereType<num>().map((e) => e.toInt()).toList() : <int>[];

Map<String, dynamic> _v61m(dynamic v) => v is Map
    ? v.map((k, val) => MapEntry(k.toString(), val))
    : <String, dynamic>{};

// ─────────────────────────────────────────────────────────────────────────────
// 1. Assistant 2.0 — Tasks, Evaluations, Budget Reservations & Entity Profiles
// ─────────────────────────────────────────────────────────────────────────────

enum AssistantTaskStatus {
  pending('pending', 'Pending'),
  planning('planning', 'Planning'),
  inProgress('in_progress', 'In Progress'),
  blocked('blocked', 'Blocked'),
  awaitingApproval('awaiting_approval', 'Awaiting Approval'),
  completed('completed', 'Completed'),
  failed('failed', 'Failed'),
  cancelled('cancelled', 'Cancelled');

  const AssistantTaskStatus(this.id, this.label);
  final String id;
  final String label;

  bool get isTerminal =>
      this == completed || this == failed || this == cancelled;

  static AssistantTaskStatus fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantTaskStatus.pending,
      );
}

class AssistantTask {
  AssistantTask({
    required this.id,
    required this.roleId,
    required this.name,
    required this.metricId,
    required this.startValue,
    required this.targetValue,
    required this.deadlineDay,
    this.targetEntityKey = '',
    this.priority = 2, // 1=low, 2=normal, 3=high, 4=critical
    this.maxBudgetM = 100.0,
    this.spentBudgetM = 0.0,
    List<int>? dependencyTaskIds,
    this.progress = 0.0,
    this.status = AssistantTaskStatus.pending,
    this.failureReason = '',
    this.recurring = false,
    this.recurringPeriodDays = 365,
    this.createdDay = 0,
  }) : dependencyTaskIds = List.of(dependencyTaskIds ?? const []);

  final int id;
  final String roleId;
  String name;
  String targetEntityKey; // e.g. 'ott:12', 'game_studio:34', '' = group
  String metricId;
  double startValue;
  double targetValue;
  int deadlineDay;
  int priority;
  double maxBudgetM;
  double spentBudgetM;
  List<int> dependencyTaskIds;
  double progress; // 0..1
  AssistantTaskStatus status;
  String failureReason;
  bool recurring;
  int recurringPeriodDays;
  int createdDay;

  int get completionPct => (SimMath.clamp(progress, 0.0, 1.0) * 100).round();

  Map<String, dynamic> toJson() => {
        'id': id,
        'r': roleId,
        'n': name,
        'ek': targetEntityKey,
        'm': metricId,
        'sv': startValue,
        'tv': targetValue,
        'dd': deadlineDay,
        'pr': priority,
        'mb': maxBudgetM,
        'sb': spentBudgetM,
        'dep': dependencyTaskIds,
        'pg': progress,
        'st': status.id,
        'fr': failureReason,
        'rc': recurring,
        'rp': recurringPeriodDays,
        'cd': createdDay,
      };

  factory AssistantTask.fromJson(Map<String, dynamic> j) => AssistantTask(
        id: _v61i(j['id']),
        roleId: _v61s(j['r'], 'movie_studio'),
        name: _v61s(j['n'], 'Task'),
        targetEntityKey: _v61s(j['ek']),
        metricId: _v61s(j['m'], 'monthlyProfitM'),
        startValue: _v61d(j['sv']),
        targetValue: _v61d(j['tv']),
        deadlineDay: _v61i(j['dd']),
        priority: _v61i(j['pr'], 2).clamp(1, 4),
        maxBudgetM: SimMath.clamp(_v61d(j['mb'], 100.0), 0.0, 50000.0),
        spentBudgetM: SimMath.clamp(_v61d(j['sb']), 0.0, 50000.0),
        dependencyTaskIds: _v61il(j['dep']),
        progress: SimMath.clamp(_v61d(j['pg']), 0.0, 1.0),
        status: AssistantTaskStatus.fromId(_v61s(j['st'], 'pending')),
        failureReason: _v61s(j['fr']),
        recurring: j['rc'] == true,
        recurringPeriodDays: _v61i(j['rp'], 365).clamp(30, 1825),
        createdDay: _v61i(j['cd']),
      );
}

class AssistantEvaluation {
  AssistantEvaluation({
    required this.id,
    required this.roleId,
    required this.periodLabel,
    required this.day,
    required this.kind, // monthly | annual
    this.expectedBenefitM = 0.0,
    this.actualBenefitM = 0.0,
    this.budgetSpentM = 0.0,
    this.budgetCapM = 0.0,
    this.tasksCompleted = 0,
    this.tasksFailed = 0,
    this.projectsSucceeded = 0,
    this.projectsFailed = 0,
    this.riskExposure = 0.0,
    this.avoidedWasteM = 0.0,
    this.score = 50.0,
    this.summary = '',
  });

  final int id;
  final String roleId;
  final String periodLabel;
  final int day;
  final String kind;
  double expectedBenefitM;
  double actualBenefitM;
  double budgetSpentM;
  double budgetCapM;
  int tasksCompleted;
  int tasksFailed;
  int projectsSucceeded;
  int projectsFailed;
  double riskExposure;
  double avoidedWasteM;
  double score; // 0..100
  String summary;

  double get roi => budgetSpentM > 0.01 ? (actualBenefitM - budgetSpentM) / budgetSpentM : 0.0;
  double get utilization => budgetCapM > 0.01 ? SimMath.clamp(budgetSpentM / budgetCapM, 0.0, 2.0) : 0.0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'r': roleId,
        'p': periodLabel,
        'd': day,
        'k': kind,
        'eb': expectedBenefitM,
        'ab': actualBenefitM,
        'bs': budgetSpentM,
        'bc': budgetCapM,
        'tc': tasksCompleted,
        'tf': tasksFailed,
        'ps': projectsSucceeded,
        'pf': projectsFailed,
        're': riskExposure,
        'aw': avoidedWasteM,
        'sc': score,
        'sm': summary,
      };

  factory AssistantEvaluation.fromJson(Map<String, dynamic> j) => AssistantEvaluation(
        id: _v61i(j['id']),
        roleId: _v61s(j['r']),
        periodLabel: _v61s(j['p']),
        day: _v61i(j['d']),
        kind: _v61s(j['k'], 'monthly'),
        expectedBenefitM: _v61d(j['eb']),
        actualBenefitM: _v61d(j['ab']),
        budgetSpentM: _v61d(j['bs']),
        budgetCapM: _v61d(j['bc']),
        tasksCompleted: _v61i(j['tc']),
        tasksFailed: _v61i(j['tf']),
        projectsSucceeded: _v61i(j['ps']),
        projectsFailed: _v61i(j['pf']),
        riskExposure: _v61d(j['re']),
        avoidedWasteM: _v61d(j['aw']),
        score: SimMath.clamp(_v61d(j['sc'], 50.0), 0.0, 100.0),
        summary: _v61s(j['sm']),
      );
}

class BudgetReservation {
  BudgetReservation({
    required this.id,
    required this.payerCompanyId,
    required this.ownerRoleId,
    required this.actionKey,
    required this.immediateM,
    this.futureCommitmentM = 0.0,
    this.recurringMonthlyM = 0.0,
    required this.createdDay,
    required this.expiresDay,
    this.status = 'active', // active, released, consumed
  });

  final int id;
  final String payerCompanyId;
  final String ownerRoleId;
  final String actionKey;
  double immediateM;
  double futureCommitmentM;
  double recurringMonthlyM;
  int createdDay;
  int expiresDay;
  String status;

  bool get isActive => status == 'active';
  double get totalHeldM => SimMath.round2(immediateM + futureCommitmentM);

  Map<String, dynamic> toJson() => {
        'id': id,
        'pc': payerCompanyId,
        'or': ownerRoleId,
        'ak': actionKey,
        'im': immediateM,
        'fc': futureCommitmentM,
        'rm': recurringMonthlyM,
        'cd': createdDay,
        'ed': expiresDay,
        'st': status,
      };

  factory BudgetReservation.fromJson(Map<String, dynamic> j) => BudgetReservation(
        id: _v61i(j['id']),
        payerCompanyId: _v61s(j['pc']),
        ownerRoleId: _v61s(j['or']),
        actionKey: _v61s(j['ak']),
        immediateM: SimMath.clamp(_v61d(j['im']), 0.0, 50000.0),
        futureCommitmentM: SimMath.clamp(_v61d(j['fc']), 0.0, 50000.0),
        recurringMonthlyM: SimMath.clamp(_v61d(j['rm']), 0.0, 10000.0),
        createdDay: _v61i(j['cd']),
        expiresDay: _v61i(j['ed']),
        status: _v61s(j['st'], 'active'),
      );
}

class EntityManagementProfile {
  EntityManagementProfile({
    required this.entityKey, // 'ott:12', 'game_studio:34', 'social:56', 'sub:sub_1'
    required this.label,
    this.enabled = false,
    this.mode = 'manual', // manual | advisory | autonomous
    this.strategy = 'balanced',
    this.annualBudgetM = 60.0,
    this.spentYearM = 0.0,
    this.lastYear = 0,
    List<String>? targetMarkets,
    Set<String>? policies,
  })  : targetMarkets = List.of(targetMarkets ?? const []),
        policies = Set.of(policies ?? const {});

  final String entityKey;
  String label;
  bool enabled;
  String mode;
  String strategy;
  double annualBudgetM;
  double spentYearM;
  int lastYear;
  List<String> targetMarkets;
  /// e.g. 'originals_only', 'prefer_licensing', 'regional_content',
  /// 'premium_originals', 'low_budget_profitable', 'protect_theatrical',
  /// 'weekly_retention', 'auto_renew_hits'.
  Set<String> policies;

  bool hasPolicy(String p) => policies.contains(p);
  double get remainingAnnualM => (annualBudgetM - spentYearM).clamp(0.0, annualBudgetM);

  Map<String, dynamic> toJson() => {
        'ek': entityKey,
        'l': label,
        'on': enabled,
        'm': mode,
        's': strategy,
        'ab': annualBudgetM,
        'sy': spentYearM,
        'ly': lastYear,
        'tm': targetMarkets,
        'pol': policies.toList(),
      };

  factory EntityManagementProfile.fromJson(Map<String, dynamic> j) =>
      EntityManagementProfile(
        entityKey: _v61s(j['ek']),
        label: _v61s(j['l']),
        enabled: j['on'] == true,
        mode: _v61s(j['m'], 'manual'),
        strategy: _v61s(j['s'], 'balanced'),
        annualBudgetM: SimMath.clamp(_v61d(j['ab'], 60.0), 0.0, 50000.0),
        spentYearM: SimMath.clamp(_v61d(j['sy']), 0.0, 50000.0),
        lastYear: _v61i(j['ly']),
        targetMarkets: _v61sl(j['tm']),
        policies: _v61sl(j['pol']).toSet(),
      );
}

class AssistantStrategicPlan {
  AssistantStrategicPlan({
    required this.roleId,
    this.longTermStrategy = 'Sustainable multi-year profitability and franchise building.',
    this.annualObjective = 'Deliver planned releases inside budget caps.',
    this.quarterlyMilestone = 'Execute prioritized queue with reserve protection.',
    this.monthlyPlan = 'Review unit economics and fill pipeline gaps.',
    List<String>? weeklyPriorities,
    List<String>? risks,
    this.lastUpdatedDay = 0,
    this.adaptiveRiskDelta = 0.0,
    Map<String, int>? blockedUntilDayByKey,
  })  : weeklyPriorities = List.of(weeklyPriorities ?? const []),
        risks = List.of(risks ?? const []),
        blockedUntilDayByKey = Map.of(blockedUntilDayByKey ?? const {});

  final String roleId;
  String longTermStrategy;
  String annualObjective;
  String quarterlyMilestone;
  String monthlyPlan;
  List<String> weeklyPriorities;
  List<String> risks;
  int lastUpdatedDay;
  double adaptiveRiskDelta; // deterministic adaptation from evaluations (-0.2..+0.2)
  Map<String, int> blockedUntilDayByKey;

  Map<String, dynamic> toJson() => {
        'r': roleId,
        'lt': longTermStrategy,
        'ao': annualObjective,
        'qm': quarterlyMilestone,
        'mp': monthlyPlan,
        'wp': weeklyPriorities,
        'rk': risks,
        'lu': lastUpdatedDay,
        'ad': adaptiveRiskDelta,
        'bk': blockedUntilDayByKey,
      };

  factory AssistantStrategicPlan.fromJson(Map<String, dynamic> j) {
    final bk = <String, int>{};
    if (j['bk'] is Map) {
      (j['bk'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is num) bk[k.toString()] = v.toInt();
      });
    }
    return AssistantStrategicPlan(
      roleId: _v61s(j['r']),
      longTermStrategy: _v61s(j['lt']),
      annualObjective: _v61s(j['ao']),
      quarterlyMilestone: _v61s(j['qm']),
      monthlyPlan: _v61s(j['mp']),
      weeklyPriorities: _v61sl(j['wp']),
      risks: _v61sl(j['rk']),
      lastUpdatedDay: _v61i(j['lu']),
      adaptiveRiskDelta: SimMath.clamp(_v61d(j['ad']), -0.25, 0.25),
      blockedUntilDayByKey: bk,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Creative Development Studio (Pre-greenlight Screenplays) & Characters
// ─────────────────────────────────────────────────────────────────────────────

class CreativeScriptProject {
  CreativeScriptProject({
    required this.id,
    required this.ownerCompanyId,
    required this.title,
    required this.genreId,
    this.targetAudience = 'four_quadrant',
    this.ageRating = 'PG-13',
    this.logline = '',
    this.sourceType = 'original', // original, novel, comic, adaptation, true_story
    this.writerId = 0,
    this.draftNumber = 1,
    this.storyStructure = 55.0,
    this.dialogueQuality = 55.0,
    this.emotionalDepth = 52.0,
    this.commercialPotential = 56.0,
    this.originality = 60.0,
    this.budgetFeasibility = 68.0,
    this.totalSpentM = 0.0,
    this.revisionsCount = 0,
    this.maxRevisions = 6,
    this.revisionDaysLeft = 0,
    this.readingDone = false,
    this.producerNotes = '',
    this.franchiseId = 0,
    this.universeId = 0,
    this.linkedMovieId = 0,
    this.status = 'developing', // developing, ready, greenlit, abandoned
    this.createdDay = 0,
  });

  final int id;
  final String ownerCompanyId;
  String title;
  String genreId;
  String targetAudience;
  String ageRating;
  String logline;
  String sourceType;
  int writerId;
  int draftNumber;
  double storyStructure;
  double dialogueQuality;
  double emotionalDepth;
  double commercialPotential;
  double originality;
  double budgetFeasibility;
  double totalSpentM;
  int revisionsCount;
  int maxRevisions;
  int revisionDaysLeft;
  bool readingDone;
  String producerNotes;
  int franchiseId;
  int universeId;
  int linkedMovieId;
  String status;
  int createdDay;

  double get overallQuality => SimMath.round1(SimMath.clamp(
        storyStructure * 0.24 +
            dialogueQuality * 0.18 +
            emotionalDepth * 0.16 +
            commercialPotential * 0.18 +
            originality * 0.12 +
            budgetFeasibility * 0.12,
        15.0,
        98.0,
      ));

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        't': title,
        'g': genreId,
        'ta': targetAudience,
        'ar': ageRating,
        'log': logline,
        'src': sourceType,
        'w': writerId,
        'dr': draftNumber,
        'ss': storyStructure,
        'dq': dialogueQuality,
        'ed': emotionalDepth,
        'cp': commercialPotential,
        'or': originality,
        'bf': budgetFeasibility,
        'sp': totalSpentM,
        'rc': revisionsCount,
        'mr': maxRevisions,
        'rdl': revisionDaysLeft,
        'rd': readingDone,
        'pn': producerNotes,
        'fr': franchiseId,
        'un': universeId,
        'lm': linkedMovieId,
        'st': status,
        'cd': createdDay,
      };

  factory CreativeScriptProject.fromJson(Map<String, dynamic> j) =>
      CreativeScriptProject(
        id: _v61i(j['id']),
        ownerCompanyId: _v61s(j['own'], 'player'),
        title: _v61s(j['t'], 'Untitled Script'),
        genreId: _v61s(j['g'], 'drama'),
        targetAudience: _v61s(j['ta'], 'four_quadrant'),
        ageRating: _v61s(j['ar'], 'PG-13'),
        logline: _v61s(j['log']),
        sourceType: _v61s(j['src'], 'original'),
        writerId: _v61i(j['w']),
        draftNumber: _v61i(j['dr'], 1).clamp(1, 20),
        storyStructure: SimMath.clamp(_v61d(j['ss'], 55), 5, 99),
        dialogueQuality: SimMath.clamp(_v61d(j['dq'], 55), 5, 99),
        emotionalDepth: SimMath.clamp(_v61d(j['ed'], 52), 5, 99),
        commercialPotential: SimMath.clamp(_v61d(j['cp'], 56), 5, 99),
        originality: SimMath.clamp(_v61d(j['or'], 60), 5, 99),
        budgetFeasibility: SimMath.clamp(_v61d(j['bf'], 68), 5, 99),
        totalSpentM: SimMath.clamp(_v61d(j['sp']), 0, 500),
        revisionsCount: _v61i(j['rc']),
        maxRevisions: _v61i(j['mr'], 6).clamp(1, 12),
        revisionDaysLeft: _v61i(j['rdl']),
        readingDone: j['rd'] == true,
        producerNotes: _v61s(j['pn']),
        franchiseId: _v61i(j['fr']),
        universeId: _v61i(j['un']),
        linkedMovieId: _v61i(j['lm']),
        status: _v61s(j['st'], 'developing'),
        createdDay: _v61i(j['cd']),
      );
}

class StoryCharacter {
  StoryCharacter({
    required this.id,
    required this.name,
    required this.ownerCompanyId,
    this.franchiseId = 0,
    this.universeId = 0,
    this.ageRange = '25-35',
    this.roleImportance = 'lead', // lead, supporting, cameo, voice, antagonist
    this.personality = 'determined',
    this.requiredActing = 62.0,
    this.genreSuitability = 'action',
    this.appearanceTag = 'iconic',
    this.continuityNotes = '',
    this.popularity = 25.0,
    this.fanLoyalty = 30.0,
    this.merchDemand = 15.0,
    this.fatigue = 0.0,
    this.appearancesCount = 0,
    this.avgReception = 0.0,
    this.actorTalentId = 0,
    Map<String, double>? regionalPopularity,
    this.visualSeed = 0,
  }) : regionalPopularity = Map.of(regionalPopularity ?? const {});

  final int id;
  String name;
  String ownerCompanyId;
  int franchiseId;
  int universeId;
  String ageRange;
  String roleImportance;
  String personality;
  double requiredActing;
  String genreSuitability;
  String appearanceTag;
  String continuityNotes;
  double popularity; // 0..100
  double fanLoyalty; // 0..100
  double merchDemand; // 0..100
  double fatigue; // 0..1.5
  int appearancesCount;
  double avgReception;
  int actorTalentId;
  Map<String, double> regionalPopularity;
  int visualSeed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'own': ownerCompanyId,
        'fr': franchiseId,
        'un': universeId,
        'ar': ageRange,
        'ri': roleImportance,
        'ps': personality,
        'ra': requiredActing,
        'gs': genreSuitability,
        'ap': appearanceTag,
        'cn': continuityNotes,
        'pop': popularity,
        'fl': fanLoyalty,
        'md': merchDemand,
        'fat': fatigue,
        'ac': appearancesCount,
        'rec': avgReception,
        'tid': actorTalentId,
        'rp': regionalPopularity,
        'vs': visualSeed,
      };

  factory StoryCharacter.fromJson(Map<String, dynamic> j) {
    final rp = <String, double>{};
    if (j['rp'] is Map) {
      (j['rp'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is num && v.isFinite) rp[k.toString()] = v.toDouble();
      });
    }
    return StoryCharacter(
      id: _v61i(j['id']),
      name: _v61s(j['n'], 'Character'),
      ownerCompanyId: _v61s(j['own'], 'player'),
      franchiseId: _v61i(j['fr']),
      universeId: _v61i(j['un']),
      ageRange: _v61s(j['ar'], '25-35'),
      roleImportance: _v61s(j['ri'], 'lead'),
      personality: _v61s(j['ps'], 'determined'),
      requiredActing: SimMath.clamp(_v61d(j['ra'], 62), 10, 99),
      genreSuitability: _v61s(j['gs'], 'action'),
      appearanceTag: _v61s(j['ap'], 'iconic'),
      continuityNotes: _v61s(j['cn']),
      popularity: SimMath.clamp(_v61d(j['pop'], 25), 0, 100),
      fanLoyalty: SimMath.clamp(_v61d(j['fl'], 30), 0, 100),
      merchDemand: SimMath.clamp(_v61d(j['md'], 15), 0, 100),
      fatigue: SimMath.clamp(_v61d(j['fat']), 0, 1.5),
      appearancesCount: _v61i(j['ac']),
      avgReception: SimMath.clamp(_v61d(j['rec']), 0, 100),
      actorTalentId: _v61i(j['tid']),
      regionalPopularity: rp,
      visualSeed: _v61i(j['vs']),
    );
  }
}

class CastingRecord {
  CastingRecord({
    required this.id,
    required this.characterId,
    required this.talentId,
    this.projectMovieId = 0,
    this.projectSeriesId = 0,
    this.roleType = 'lead', // lead, supporting, voice, cameo
    this.auditionScore = 60.0,
    this.chemistryScore = 60.0,
    this.directorFit = 60.0,
    this.agreedFeeM = 0.0,
    this.isReplacement = false,
    this.status = 'shortlisted', // shortlisted, tested, signed, released
  });

  final int id;
  final int characterId;
  final int talentId;
  int projectMovieId;
  int projectSeriesId;
  String roleType;
  double auditionScore;
  double chemistryScore;
  double directorFit;
  double agreedFeeM;
  bool isReplacement;
  String status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ch': characterId,
        'tid': talentId,
        'pm': projectMovieId,
        'ps': projectSeriesId,
        'rt': roleType,
        'au': auditionScore,
        'cm': chemistryScore,
        'df': directorFit,
        'fee': agreedFeeM,
        'rep': isReplacement,
        'st': status,
      };

  factory CastingRecord.fromJson(Map<String, dynamic> j) => CastingRecord(
        id: _v61i(j['id']),
        characterId: _v61i(j['ch']),
        talentId: _v61i(j['tid']),
        projectMovieId: _v61i(j['pm']),
        projectSeriesId: _v61i(j['ps']),
        roleType: _v61s(j['rt'], 'lead'),
        auditionScore: SimMath.clamp(_v61d(j['au'], 60), 0, 100),
        chemistryScore: SimMath.clamp(_v61d(j['cm'], 60), 0, 100),
        directorFit: SimMath.clamp(_v61d(j['df'], 60), 0, 100),
        agreedFeeM: SimMath.clamp(_v61d(j['fee']), 0, 500),
        isReplacement: j['rep'] == true,
        status: _v61s(j['st'], 'shortlisted'),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Cinematic Universes, Phases & Story Events
// ─────────────────────────────────────────────────────────────────────────────

class UniversePhase {
  UniversePhase({
    required this.phaseNumber,
    required this.title,
    this.budgetTargetM = 120.0,
    this.targetYear = 2027,
    List<int>? plannedMovieIds,
    List<int>? plannedSeriesIds,
    List<int>? plannedGameIds,
    this.dependsOnPhase = 0,
    this.status = 'planned', // planned, active, completed
  })  : plannedMovieIds = List.of(plannedMovieIds ?? const []),
        plannedSeriesIds = List.of(plannedSeriesIds ?? const []),
        plannedGameIds = List.of(plannedGameIds ?? const []);

  final int phaseNumber;
  String title;
  double budgetTargetM;
  int targetYear;
  List<int> plannedMovieIds;
  List<int> plannedSeriesIds;
  List<int> plannedGameIds;
  int dependsOnPhase;
  String status;

  Map<String, dynamic> toJson() => {
        'pn': phaseNumber,
        't': title,
        'bt': budgetTargetM,
        'ty': targetYear,
        'pm': plannedMovieIds,
        'ps': plannedSeriesIds,
        'pg': plannedGameIds,
        'dp': dependsOnPhase,
        'st': status,
      };

  factory UniversePhase.fromJson(Map<String, dynamic> j) => UniversePhase(
        phaseNumber: _v61i(j['pn'], 1),
        title: _v61s(j['t'], 'Phase'),
        budgetTargetM: SimMath.clamp(_v61d(j['bt'], 120), 0, 5000),
        targetYear: _v61i(j['ty'], 2027),
        plannedMovieIds: _v61il(j['pm']),
        plannedSeriesIds: _v61il(j['ps']),
        plannedGameIds: _v61il(j['pg']),
        dependsOnPhase: _v61i(j['dp']),
        status: _v61s(j['st'], 'planned'),
      );
}

class StoryEvent {
  StoryEvent({
    required this.id,
    required this.title,
    required this.timelineTag, // main, prequel, alternate, reboot
    this.mediaKind = 'movie', // movie, series, game, crossover
    this.mediaId = 0,
    this.continuityImpact = 0.0,
    this.dayIndex = 0,
  });

  final int id;
  String title;
  String timelineTag;
  String mediaKind;
  int mediaId;
  double continuityImpact;
  int dayIndex;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        'tl': timelineTag,
        'mk': mediaKind,
        'mid': mediaId,
        'ci': continuityImpact,
        'd': dayIndex,
      };

  factory StoryEvent.fromJson(Map<String, dynamic> j) => StoryEvent(
        id: _v61i(j['id']),
        title: _v61s(j['t'], 'Event'),
        timelineTag: _v61s(j['tl'], 'main'),
        mediaKind: _v61s(j['mk'], 'movie'),
        mediaId: _v61i(j['mid']),
        continuityImpact: _v61d(j['ci']),
        dayIndex: _v61i(j['d']),
      );
}

class CinematicUniverse {
  CinematicUniverse({
    required this.id,
    required this.name,
    required this.ownerCompanyId,
    this.continuityScore = 85.0,
    this.satisfactionScore = 70.0,
    this.saturationFatigue = 0.0,
    this.activeTimeline = 'main',
    List<int>? franchiseIds,
    List<String>? locations,
    List<UniversePhase>? phases,
    List<StoryEvent>? events,
    this.visualSeed = 0,
  })  : franchiseIds = List.of(franchiseIds ?? const []),
        locations = List.of(locations ?? const []),
        phases = List.of(phases ?? const []),
        events = List.of(events ?? const []);

  final int id;
  String name;
  String ownerCompanyId;
  double continuityScore; // 0..100
  double satisfactionScore; // 0..100
  double saturationFatigue; // 0..1.5
  String activeTimeline;
  List<int> franchiseIds;
  List<String> locations;
  List<UniversePhase> phases;
  List<StoryEvent> events;
  int visualSeed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'own': ownerCompanyId,
        'cs': continuityScore,
        'ss': satisfactionScore,
        'sf': saturationFatigue,
        'at': activeTimeline,
        'fr': franchiseIds,
        'loc': locations,
        'ph': phases.map((p) => p.toJson()).toList(),
        'ev': events.map((e) => e.toJson()).toList(),
        'vs': visualSeed,
      };

  factory CinematicUniverse.fromJson(Map<String, dynamic> j) =>
      CinematicUniverse(
        id: _v61i(j['id']),
        name: _v61s(j['n'], 'Universe'),
        ownerCompanyId: _v61s(j['own'], 'player'),
        continuityScore: SimMath.clamp(_v61d(j['cs'], 85), 0, 100),
        satisfactionScore: SimMath.clamp(_v61d(j['ss'], 70), 0, 100),
        saturationFatigue: SimMath.clamp(_v61d(j['sf']), 0, 1.5),
        activeTimeline: _v61s(j['at'], 'main'),
        franchiseIds: _v61il(j['fr']),
        locations: _v61sl(j['loc']),
        phases: (j['ph'] is List ? j['ph'] as List : const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((m) => UniversePhase.fromJson(_v61m(m)))
            .toList(),
        events: (j['ev'] is List ? j['ev'] as List : const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((m) => StoryEvent.fromJson(_v61m(m)))
            .toList(),
        visualSeed: _v61i(j['vs']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Game Publishing, Social Creators, Trends & Cinema Bookings
// ─────────────────────────────────────────────────────────────────────────────

class GamePublishingDeal {
  GamePublishingDeal({
    required this.id,
    required this.projectId,
    required this.publisherCompanyId,
    this.advanceM = 0.0,
    this.revenueSharePct = 0.25, // publisher cut
    this.exclusivePlatform = '',
    this.wishlistsK = 0.0,
    this.preordersK = 0.0,
    this.earlyAccess = false,
    this.dlcCount = 0,
    this.remastered = false,
    this.liveSeasonsCount = 0,
    this.communityScore = 65.0,
  });

  final int id;
  final int projectId;
  final String publisherCompanyId;
  double advanceM;
  double revenueSharePct;
  String exclusivePlatform;
  double wishlistsK;
  double preordersK;
  bool earlyAccess;
  int dlcCount;
  bool remastered;
  int liveSeasonsCount;
  double communityScore;

  Map<String, dynamic> toJson() => {
        'id': id,
        'pid': projectId,
        'pub': publisherCompanyId,
        'adv': advanceM,
        'rs': revenueSharePct,
        'ex': exclusivePlatform,
        'wl': wishlistsK,
        'po': preordersK,
        'ea': earlyAccess,
        'dlc': dlcCount,
        'rem': remastered,
        'ls': liveSeasonsCount,
        'cs': communityScore,
      };

  factory GamePublishingDeal.fromJson(Map<String, dynamic> j) =>
      GamePublishingDeal(
        id: _v61i(j['id']),
        projectId: _v61i(j['pid']),
        publisherCompanyId: _v61s(j['pub']),
        advanceM: SimMath.clamp(_v61d(j['adv']), 0, 500),
        revenueSharePct: SimMath.clamp(_v61d(j['rs'], 0.25), 0.05, 0.70),
        exclusivePlatform: _v61s(j['ex']),
        wishlistsK: SimMath.clamp(_v61d(j['wl']), 0, 50000),
        preordersK: SimMath.clamp(_v61d(j['po']), 0, 20000),
        earlyAccess: j['ea'] == true,
        dlcCount: _v61i(j['dlc']),
        remastered: j['rem'] == true,
        liveSeasonsCount: _v61i(j['ls']),
        communityScore: SimMath.clamp(_v61d(j['cs'], 65), 0, 100),
      );
}

class SocialCreatorProfile {
  SocialCreatorProfile({
    required this.id,
    required this.name,
    required this.category, // film, gaming, comedy, lifestyle, music, tech
    this.platformId = 0,
    this.followersM = 1.2,
    this.engagementRate = 0.06,
    this.reputation = 60.0,
    this.loyalty = 55.0, // 0..100
    this.contractMonthlyFeeM = 0.0,
    this.contractExpiresDay = 0,
  });

  final int id;
  String name;
  String category;
  int platformId; // 0 = unsigned / multi-platform
  double followersM;
  double engagementRate; // 0..0.4
  double reputation;
  double loyalty;
  double contractMonthlyFeeM;
  int contractExpiresDay;

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'cat': category,
        'pid': platformId,
        'fol': followersM,
        'eng': engagementRate,
        'rep': reputation,
        'loy': loyalty,
        'fee': contractMonthlyFeeM,
        'exp': contractExpiresDay,
      };

  factory SocialCreatorProfile.fromJson(Map<String, dynamic> j) =>
      SocialCreatorProfile(
        id: _v61i(j['id']),
        name: _v61s(j['n'], 'Creator'),
        category: _v61s(j['cat'], 'film'),
        platformId: _v61i(j['pid']),
        followersM: SimMath.clamp(_v61d(j['fol'], 1.0), 0.05, 500.0),
        engagementRate: SimMath.clamp(_v61d(j['eng'], 0.06), 0.005, 0.40),
        reputation: SimMath.clamp(_v61d(j['rep'], 60), 0, 100),
        loyalty: SimMath.clamp(_v61d(j['loy'], 55), 0, 100),
        contractMonthlyFeeM: SimMath.clamp(_v61d(j['fee']), 0, 50),
        contractExpiresDay: _v61i(j['exp']),
      );
}

class SocialTrend {
  SocialTrend({
    required this.id,
    required this.topic,
    required this.kind, // movie, series, game, talent, franchise, trailer, music
    required this.entityId,
    this.sentiment = 0.6, // 0..1
    this.heat = 40.0, // 0..100
    this.startedDay = 0,
    this.expiresDay = 0,
  });

  final int id;
  String topic;
  String kind;
  int entityId;
  double sentiment;
  double heat;
  int startedDay;
  int expiresDay;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tp': topic,
        'k': kind,
        'eid': entityId,
        's': sentiment,
        'h': heat,
        'sd': startedDay,
        'ed': expiresDay,
      };

  factory SocialTrend.fromJson(Map<String, dynamic> j) => SocialTrend(
        id: _v61i(j['id']),
        topic: _v61s(j['tp']),
        kind: _v61s(j['k'], 'movie'),
        entityId: _v61i(j['eid']),
        sentiment: SimMath.clamp(_v61d(j['s'], 0.6), 0, 1),
        heat: SimMath.clamp(_v61d(j['h'], 40), 0, 100),
        startedDay: _v61i(j['sd']),
        expiresDay: _v61i(j['ed']),
      );
}

class CinemaBooking {
  CinemaBooking({
    required this.id,
    required this.movieId,
    required this.chainId,
    required this.marketId,
    required this.screens,
    required this.showsPerDay,
    required this.seatsPerShow,
    required this.ticketPriceUsd,
    this.plfScreens = 0,
    required this.startDay,
    required this.endDay,
    required this.studioRentalShare,
    this.grossM = 0.0,
    this.exhibitorShareM = 0.0,
    this.distributorShareM = 0.0,
    this.active = true,
  });

  final int id;
  final int movieId;
  final String chainId;
  final String marketId;
  int screens;
  int showsPerDay;
  int seatsPerShow;
  double ticketPriceUsd;
  int plfScreens;
  int startDay;
  int endDay;
  double studioRentalShare;
  double grossM;
  double exhibitorShareM;
  double distributorShareM;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mid': movieId,
        'cid': chainId,
        'mkt': marketId,
        'sc': screens,
        'sh': showsPerDay,
        'st': seatsPerShow,
        'tp': ticketPriceUsd,
        'plf': plfScreens,
        'sd': startDay,
        'ed': endDay,
        'ss': studioRentalShare,
        'g': grossM,
        'ex': exhibitorShareM,
        'ds': distributorShareM,
        'act': active,
      };

  factory CinemaBooking.fromJson(Map<String, dynamic> j) => CinemaBooking(
        id: _v61i(j['id']),
        movieId: _v61i(j['mid']),
        chainId: _v61s(j['cid']),
        marketId: _v61s(j['mkt']),
        screens: _v61i(j['sc']).clamp(0, 50000),
        showsPerDay: _v61i(j['sh'], 4).clamp(1, 12),
        seatsPerShow: _v61i(j['st'], 140).clamp(20, 600),
        ticketPriceUsd: SimMath.clamp(_v61d(j['tp'], 10.0), 1.0, 45.0),
        plfScreens: _v61i(j['plf']).clamp(0, 20000),
        startDay: _v61i(j['sd']),
        endDay: _v61i(j['ed']),
        studioRentalShare: SimMath.clamp(_v61d(j['ss'], 0.45), 0.15, 0.75),
        grossM: SimMath.clamp(_v61d(j['g']), 0, 50000),
        exhibitorShareM: SimMath.clamp(_v61d(j['ex']), 0, 50000),
        distributorShareM: SimMath.clamp(_v61d(j['ds']), 0, 50000),
        active: j['act'] != false,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Historical Analytics Snapshots & Interactive News Network
// ─────────────────────────────────────────────────────────────────────────────

class AnalyticsSnapshot {
  AnalyticsSnapshot({
    required this.day,
    required this.periodLabel,
    this.worldwideBoM = 0.0,
    this.playerBoShare = 0.0,
    this.ottSubsM = 0.0,
    this.ottWatchHoursM = 0.0,
    this.gameRevenueM = 0.0,
    this.gameActivePlayersM = 0.0,
    this.socialMauM = 0.0,
    this.cinemaOccupancy = 0.0,
    this.groupValuationM = 0.0,
    this.franchiseProfitM = 0.0,
    this.assistantEffectiveness = 0.0,
  });

  final int day;
  final String periodLabel;
  double worldwideBoM;
  double playerBoShare;
  double ottSubsM;
  double ottWatchHoursM;
  double gameRevenueM;
  double gameActivePlayersM;
  double socialMauM;
  double cinemaOccupancy;
  double groupValuationM;
  double franchiseProfitM;
  double assistantEffectiveness;

  Map<String, dynamic> toJson() => {
        'd': day,
        'p': periodLabel,
        'bo': worldwideBoM,
        'sh': playerBoShare,
        'os': ottSubsM,
        'oh': ottWatchHoursM,
        'gr': gameRevenueM,
        'gp': gameActivePlayersM,
        'sm': socialMauM,
        'co': cinemaOccupancy,
        'gv': groupValuationM,
        'fp': franchiseProfitM,
        'ae': assistantEffectiveness,
      };

  factory AnalyticsSnapshot.fromJson(Map<String, dynamic> j) =>
      AnalyticsSnapshot(
        day: _v61i(j['d']),
        periodLabel: _v61s(j['p']),
        worldwideBoM: _v61d(j['bo']),
        playerBoShare: _v61d(j['sh']),
        ottSubsM: _v61d(j['os']),
        ottWatchHoursM: _v61d(j['oh']),
        gameRevenueM: _v61d(j['gr']),
        gameActivePlayersM: _v61d(j['gp']),
        socialMauM: _v61d(j['sm']),
        cinemaOccupancy: SimMath.clamp(_v61d(j['co']), 0, 1),
        groupValuationM: _v61d(j['gv']),
        franchiseProfitM: _v61d(j['fp']),
        assistantEffectiveness: SimMath.clamp(_v61d(j['ae']), 0, 100),
      );
}

class IndustryArticle {
  IndustryArticle({
    required this.id,
    required this.day,
    required this.section, // box_office, streaming, games, social, casting, finance, awards, rumors
    required this.headline,
    required this.body,
    this.entityType = '',
    this.entityId = '',
    this.isRumor = false,
  });

  final int id;
  final int day;
  final String section;
  final String headline;
  final String body;
  final String entityType;
  final String entityId;
  final bool isRumor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'd': day,
        'sec': section,
        'h': headline,
        'b': body,
        'et': entityType,
        'eid': entityId,
        'rm': isRumor,
      };

  factory IndustryArticle.fromJson(Map<String, dynamic> j) => IndustryArticle(
        id: _v61i(j['id']),
        day: _v61i(j['d']),
        section: _v61s(j['sec'], 'box_office'),
        headline: _v61s(j['h']),
        body: _v61s(j['b']),
        entityType: _v61s(j['et']),
        entityId: _v61s(j['eid']),
        isRumor: j['rm'] == true,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Root v61 state container persisted on WorldState.v61
// ─────────────────────────────────────────────────────────────────────────────

class IntelligentEmpireState {
  IntelligentEmpireState({
    List<AssistantTask>? tasks,
    List<AssistantEvaluation>? evaluations,
    List<BudgetReservation>? reservations,
    Map<String, EntityManagementProfile>? entityProfiles,
    Map<String, AssistantStrategicPlan>? strategicPlans,
    List<CreativeScriptProject>? scriptProjects,
    List<StoryCharacter>? characters,
    List<CastingRecord>? castingRecords,
    List<CinematicUniverse>? universes,
    List<GamePublishingDeal>? gamePublishingDeals,
    List<SocialCreatorProfile>? creators,
    List<SocialTrend>? trends,
    List<CinemaBooking>? cinemaBookings,
    List<AnalyticsSnapshot>? analyticsHistory,
    List<IndustryArticle>? articles,
    this.playerFocusMode = 'full', // full, movie, ott, games, social
    this.autoHideManagedDivisions = false,
    this.playerReservedCashM = 0.0,
    this.emergencyLiquidityM = 15.0,
    this.lastAttentionShareDay = 0,
    Map<String, double>? sharedAttentionUsedByMarket,
  })  : tasks = List.of(tasks ?? const []),
        evaluations = List.of(evaluations ?? const []),
        reservations = List.of(reservations ?? const []),
        entityProfiles = Map.of(entityProfiles ?? const {}),
        strategicPlans = Map.of(strategicPlans ?? const {}),
        scriptProjects = List.of(scriptProjects ?? const []),
        characters = List.of(characters ?? const []),
        castingRecords = List.of(castingRecords ?? const []),
        universes = List.of(universes ?? const []),
        gamePublishingDeals = List.of(gamePublishingDeals ?? const []),
        creators = List.of(creators ?? const []),
        trends = List.of(trends ?? const []),
        cinemaBookings = List.of(cinemaBookings ?? const []),
        analyticsHistory = List.of(analyticsHistory ?? const []),
        articles = List.of(articles ?? const []),
        sharedAttentionUsedByMarket = Map.of(sharedAttentionUsedByMarket ?? const {});

  List<AssistantTask> tasks;
  List<AssistantEvaluation> evaluations;
  List<BudgetReservation> reservations;
  Map<String, EntityManagementProfile> entityProfiles;
  Map<String, AssistantStrategicPlan> strategicPlans;
  List<CreativeScriptProject> scriptProjects;
  List<StoryCharacter> characters;
  List<CastingRecord> castingRecords;
  List<CinematicUniverse> universes;
  List<GamePublishingDeal> gamePublishingDeals;
  List<SocialCreatorProfile> creators;
  List<SocialTrend> trends;
  List<CinemaBooking> cinemaBookings;
  List<AnalyticsSnapshot> analyticsHistory;
  List<IndustryArticle> articles;
  String playerFocusMode;
  bool autoHideManagedDivisions;
  double playerReservedCashM;
  double emergencyLiquidityM;
  int lastAttentionShareDay;
  Map<String, double> sharedAttentionUsedByMarket;

  AssistantStrategicPlan planFor(String roleId) =>
      strategicPlans.putIfAbsent(roleId, () => AssistantStrategicPlan(roleId: roleId));

  Map<String, dynamic> toJson() => {
        'tk': tasks.map((e) => e.toJson()).toList(),
        'ev': evaluations.map((e) => e.toJson()).toList(),
        'rs': reservations.map((e) => e.toJson()).toList(),
        'ep': entityProfiles.map((k, v) => MapEntry(k, v.toJson())),
        'sp': strategicPlans.map((k, v) => MapEntry(k, v.toJson())),
        'scr': scriptProjects.map((e) => e.toJson()).toList(),
        'ch': characters.map((e) => e.toJson()).toList(),
        'cr': castingRecords.map((e) => e.toJson()).toList(),
        'un': universes.map((e) => e.toJson()).toList(),
        'gp': gamePublishingDeals.map((e) => e.toJson()).toList(),
        'sc': creators.map((e) => e.toJson()).toList(),
        'tr': trends.map((e) => e.toJson()).toList(),
        'cb': cinemaBookings.map((e) => e.toJson()).toList(),
        'an': analyticsHistory.map((e) => e.toJson()).toList(),
        'ar': articles.map((e) => e.toJson()).toList(),
        'fm': playerFocusMode,
        'ah': autoHideManagedDivisions,
        'pr': playerReservedCashM,
        'el': emergencyLiquidityM,
        'la': lastAttentionShareDay,
        'sa': sharedAttentionUsedByMarket,
      };

  factory IntelligentEmpireState.fromJson(Map<String, dynamic> j) {
    List<T> dec<T>(String k, T Function(Map<String, dynamic>) fn) {
      final raw = j[k];
      if (raw is! List) return [];
      return raw.whereType<Map<dynamic, dynamic>>().map((m) => fn(_v61m(m))).toList();
    }

    final ep = <String, EntityManagementProfile>{};
    if (j['ep'] is Map) {
      (j['ep'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is Map) ep[k.toString()] = EntityManagementProfile.fromJson(_v61m(v));
      });
    }
    final sp = <String, AssistantStrategicPlan>{};
    if (j['sp'] is Map) {
      (j['sp'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is Map) sp[k.toString()] = AssistantStrategicPlan.fromJson(_v61m(v));
      });
    }
    final sa = <String, double>{};
    if (j['sa'] is Map) {
      (j['sa'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is num && v.isFinite) sa[k.toString()] = v.toDouble();
      });
    }
    return IntelligentEmpireState(
      tasks: dec('tk', AssistantTask.fromJson),
      evaluations: dec('ev', AssistantEvaluation.fromJson),
      reservations: dec('rs', BudgetReservation.fromJson),
      entityProfiles: ep,
      strategicPlans: sp,
      scriptProjects: dec('scr', CreativeScriptProject.fromJson),
      characters: dec('ch', StoryCharacter.fromJson),
      castingRecords: dec('cr', CastingRecord.fromJson),
      universes: dec('un', CinematicUniverse.fromJson),
      gamePublishingDeals: dec('gp', GamePublishingDeal.fromJson),
      creators: dec('sc', SocialCreatorProfile.fromJson),
      trends: dec('tr', SocialTrend.fromJson),
      cinemaBookings: dec('cb', CinemaBooking.fromJson),
      analyticsHistory: dec('an', AnalyticsSnapshot.fromJson),
      articles: dec('ar', IndustryArticle.fromJson),
      playerFocusMode: _v61s(j['fm'], 'full'),
      autoHideManagedDivisions: j['ah'] == true,
      playerReservedCashM: SimMath.clamp(_v61d(j['pr']), 0, 50000),
      emergencyLiquidityM: SimMath.clamp(_v61d(j['el'], 15.0), 0, 10000),
      lastAttentionShareDay: _v61i(j['la']),
      sharedAttentionUsedByMarket: sa,
    );
  }
}
