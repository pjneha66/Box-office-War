/// Box Office War v62.0.0 — Intelligent Assistants overhaul models.
///
/// Additive, migration-safe state stored under `WorldState.v62` (JSON key `'v62'`).
/// All newly introduced permissions and protections default safely so migrated
/// v60/v61 saves never gain unintended autonomous authority.
library;

import '../core/math_utils.dart';

double _v62d(dynamic v, [double fallback = 0.0]) =>
    v is num && v.isFinite ? v.toDouble() : fallback;

int _v62i(dynamic v, [int fallback = 0]) =>
    v is num && v.isFinite ? v.toInt() : fallback;

String _v62s(dynamic v, [String fallback = '']) => v is String ? v : fallback;

List<int> _v62il(dynamic v) =>
    v is List ? v.whereType<num>().map((e) => e.toInt()).toList() : <int>[];

Map<String, dynamic> _v62m(dynamic v) => v is Map
    ? v.map((k, val) => MapEntry(k.toString(), val))
    : <String, dynamic>{};

/// Granular per-business permission keys enforced centrally on EVERY candidate
/// action and approval execution.
class AssistantPermission {
  AssistantPermission._();

  static const String createOriginalMovies = 'create_original_movies';
  static const String createSeries = 'create_series';
  static const String commissionContent = 'commission_content';
  static const String licenseMovies = 'license_movies';
  static const String licenseSeries = 'license_series';
  static const String renewRights = 'renew_rights';
  static const String renewSeries = 'renew_series';
  static const String changeReleaseDates = 'change_release_dates';
  static const String managePrices = 'manage_prices';
  static const String manageMarketing = 'manage_marketing';
  static const String expandMarkets = 'expand_markets';
  static const String upgradeTech = 'upgrade_tech';
  static const String developGames = 'develop_games';
  static const String publishGames = 'publish_games';
  static const String retireGames = 'retire_games';
  static const String cancelProjects = 'cancel_projects';
  static const String operateSocial = 'operate_social';
  static const String operateCinema = 'operate_cinema';
  static const String manageDebt = 'manage_debt';
  static const String issueFinancing = 'issue_financing';
  static const String acquireCompanies = 'acquire_companies';
  static const String foundSubsidiaries = 'found_subsidiaries';

  static const List<String> all = [
    createOriginalMovies,
    createSeries,
    commissionContent,
    licenseMovies,
    licenseSeries,
    renewRights,
    renewSeries,
    changeReleaseDates,
    managePrices,
    manageMarketing,
    expandMarkets,
    upgradeTech,
    developGames,
    publishGames,
    retireGames,
    cancelProjects,
    operateSocial,
    operateCinema,
    manageDebt,
    issueFinancing,
    acquireCompanies,
    foundSubsidiaries,
  ];
}

/// Strategy presets for the Quick Assistant Setup Wizard & per-business controls.
enum AssistantStrategyPreset {
  movieStudioPriority('movie_studio_priority', 'Movie Studio Priority'),
  conservative('conservative', 'Conservative'),
  balanced('balanced', 'Balanced'),
  aggressiveGrowth('aggressive_growth', 'Aggressive Growth'),
  maxProfit('max_profit', 'Maximum Profit'),
  premiumContent('premium_content', 'Premium Content'),
  regionalExpansion('regional_expansion', 'Regional Expansion'),
  debtRecovery('debt_recovery', 'Debt Recovery');

  const AssistantStrategyPreset(this.id, this.label);
  final String id;
  final String label;

  static AssistantStrategyPreset fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => AssistantStrategyPreset.balanced,
      );
}

/// Honest outcome measurement classification — replaces fake multipliers.
class AssistantOutcomeStatus {
  AssistantOutcomeStatus._();

  static const String pendingEvaluation = 'pending_evaluation';
  static const String insufficientData = 'insufficient_data';
  static const String indirectImpact = 'indirect_impact';
  static const String estimatedContribution = 'estimated_contribution';
  static const String measured = 'measured';
}

/// Player-protected assets that assistants may NEVER cancel, modify, license
/// exclusively away, or consume budgets/talent reserved for.
class AssistantProtectionSet {
  AssistantProtectionSet({
    Set<int>? protectedMovieIds,
    Set<int>? protectedFranchiseIds,
    Set<int>? protectedScriptIds,
    Set<int>? protectedTalentIds,
    Set<int>? protectedReleaseDays,
    this.movieStudioPriority = false,
  })  : protectedMovieIds = Set.of(protectedMovieIds ?? const {}),
        protectedFranchiseIds = Set.of(protectedFranchiseIds ?? const {}),
        protectedScriptIds = Set.of(protectedScriptIds ?? const {}),
        protectedTalentIds = Set.of(protectedTalentIds ?? const {}),
        protectedReleaseDays = Set.of(protectedReleaseDays ?? const {});

  Set<int> protectedMovieIds;
  Set<int> protectedFranchiseIds;
  Set<int> protectedScriptIds;
  Set<int> protectedTalentIds;
  Set<int> protectedReleaseDays;
  bool movieStudioPriority;

  Map<String, dynamic> toJson() => {
        'm': protectedMovieIds.toList(),
        'f': protectedFranchiseIds.toList(),
        's': protectedScriptIds.toList(),
        't': protectedTalentIds.toList(),
        'd': protectedReleaseDays.toList(),
        'msp': movieStudioPriority,
      };

  factory AssistantProtectionSet.fromJson(Map<String, dynamic> j) =>
      AssistantProtectionSet(
        protectedMovieIds: _v62il(j['m']).toSet(),
        protectedFranchiseIds: _v62il(j['f']).toSet(),
        protectedScriptIds: _v62il(j['s']).toSet(),
        protectedTalentIds: _v62il(j['t']).toSet(),
        protectedReleaseDays: _v62il(j['d']).toSet(),
        movieStudioPriority: j['msp'] == true,
      );
}

/// Complete researched production proposal created by Movie/OTT/Game/Social
/// assistants before committing capital. Supports manual editing, approval,
/// rejection, or qualified auto-approval.
class ContentProposal {
  ContentProposal({
    required this.id,
    required this.roleId,
    required this.entityKey,
    required this.kind, // movie | ott_movie | ott_series | game | social
    required this.payerCompanyId,
    required this.title,
    required this.synopsis,
    required this.genreId,
    this.subgenre = '',
    this.language = 'English',
    this.targetRegion = 'us_ca',
    this.targetAudience = 'four_quadrant',
    this.scriptSource = 'original_draft',
    this.scriptProjectId = 0,
    this.scriptQuality = 62.0,
    this.directorTalentId = 0,
    Map<String, int>? crewIds,
    List<int>? castTalentIds,
    this.scaleId = 'mid',
    this.budgetM = 20.0,
    this.talentCostM = 0.0,
    this.marketingBudgetM = 4.0,
    this.durationDays = 140,
    this.releaseStrategy = 'theatrical_exclusive',
    this.premiereTargetDay = 0,
    this.platformId = 0,
    this.expectedDownsideM = 0.0,
    this.expectedBaseM = 0.0,
    this.expectedUpsideM = 0.0,
    this.expectedSubsImpactM = 0.0,
    this.riskScore = 0.4,
    this.rationale = '',
    this.status = 'proposed', // proposed | approved | rejected | executed | expired
    this.createdDay = 0,
    this.expiresDay = 0,
    this.createdEntityId = 0,
  })  : castTalentIds = List.of(castTalentIds ?? const []),
        crewIds = Map.of(crewIds ?? const {});

  final int id;
  final String roleId;
  final String entityKey;
  final String kind;
  final String payerCompanyId;
  String title;
  String synopsis;
  String genreId;
  String subgenre;
  String language;
  String targetRegion;
  String targetAudience;
  String scriptSource;
  int scriptProjectId;
  double scriptQuality;
  int directorTalentId;
  Map<String, int> crewIds;
  List<int> castTalentIds;
  String scaleId;
  double budgetM;
  double talentCostM;
  double marketingBudgetM;
  int durationDays;
  String releaseStrategy;
  int premiereTargetDay;
  int platformId;
  double expectedDownsideM;
  double expectedBaseM;
  double expectedUpsideM;
  double expectedSubsImpactM;
  double riskScore;
  String rationale;
  String status;
  int createdDay;
  int expiresDay;
  int createdEntityId;

  bool get isCompleteForMovie =>
      title.trim().length >= 2 &&
      synopsis.trim().length >= 8 &&
      directorTalentId > 0 &&
      castTalentIds.isNotEmpty &&
      scriptQuality >= 40 &&
      budgetM > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'r': roleId,
        'ek': entityKey,
        'k': kind,
        'pc': payerCompanyId,
        't': title,
        'syn': synopsis,
        'g': genreId,
        'sg': subgenre,
        'l': language,
        'reg': targetRegion,
        'aud': targetAudience,
        'src': scriptSource,
        'sp': scriptProjectId,
        'sq': scriptQuality,
        'dir': directorTalentId,
        'crew': crewIds,
        'cast': castTalentIds,
        'sc': scaleId,
        'b': budgetM,
        'tc': talentCostM,
        'mb': marketingBudgetM,
        'dur': durationDays,
        'rs': releaseStrategy,
        'pd': premiereTargetDay,
        'pid': platformId,
        'dn': expectedDownsideM,
        'bs': expectedBaseM,
        'up': expectedUpsideM,
        'si': expectedSubsImpactM,
        'rk': riskScore,
        'why': rationale,
        'st': status,
        'cd': createdDay,
        'ex': expiresDay,
        'ce': createdEntityId,
      };

  factory ContentProposal.fromJson(Map<String, dynamic> j) => ContentProposal(
        id: _v62i(j['id']),
        roleId: _v62s(j['r'], 'movie_studio'),
        entityKey: _v62s(j['ek']),
        kind: _v62s(j['k'], 'movie'),
        payerCompanyId: _v62s(j['pc'], 'player'),
        title: _v62s(j['t']),
        synopsis: _v62s(j['syn']),
        genreId: _v62s(j['g'], 'drama'),
        subgenre: _v62s(j['sg']),
        language: _v62s(j['l'], 'English'),
        targetRegion: _v62s(j['reg'], 'us_ca'),
        targetAudience: _v62s(j['aud'], 'four_quadrant'),
        scriptSource: _v62s(j['src'], 'original_draft'),
        scriptProjectId: _v62i(j['sp']),
        scriptQuality: SimMath.clamp(_v62d(j['sq'], 62), 0, 100),
        directorTalentId: _v62i(j['dir']),
        crewIds: (j['crew'] is Map)
            ? (j['crew'] as Map).map((k, v) => MapEntry('$k', _v62i(v)))
            : const {},
        castTalentIds: _v62il(j['cast']),
        scaleId: _v62s(j['sc'], 'mid'),
        budgetM: SimMath.clamp(_v62d(j['b'], 20), 0, 1000),
        talentCostM: SimMath.clamp(_v62d(j['tc']), 0, 500),
        marketingBudgetM: SimMath.clamp(_v62d(j['mb'], 4), 0, 500),
        durationDays: _v62i(j['dur'], 140).clamp(14, 1500),
        releaseStrategy: _v62s(j['rs'], 'theatrical_exclusive'),
        premiereTargetDay: _v62i(j['pd']),
        platformId: _v62i(j['pid']),
        expectedDownsideM: _v62d(j['dn']),
        expectedBaseM: _v62d(j['bs']),
        expectedUpsideM: _v62d(j['up']),
        expectedSubsImpactM: _v62d(j['si']),
        riskScore: SimMath.clamp(_v62d(j['rk'], 0.4), 0, 1),
        rationale: _v62s(j['why']),
        status: _v62s(j['st'], 'proposed'),
        createdDay: _v62i(j['cd']),
        expiresDay: _v62i(j['ex']),
        createdEntityId: _v62i(j['ce']),
      );
}

/// Shared marketing coordination record preventing duplicate spend across
/// movie, OTT, game, social, and marketing assistants.
class SharedMarketingEntry {
  SharedMarketingEntry({
    required this.targetKey, // 'movie:12', 'game:34', 'social:56', 'ott:7'
    required this.ownerRoleId,
    required this.lastDay,
    required this.spendM,
    required this.cooldownUntilDay,
  });

  final String targetKey;
  final String ownerRoleId;
  int lastDay;
  double spendM;
  int cooldownUntilDay;

  Map<String, dynamic> toJson() => {
        'tk': targetKey,
        'r': ownerRoleId,
        'd': lastDay,
        'sp': spendM,
        'cd': cooldownUntilDay,
      };

  factory SharedMarketingEntry.fromJson(Map<String, dynamic> j) =>
      SharedMarketingEntry(
        targetKey: _v62s(j['tk']),
        ownerRoleId: _v62s(j['r']),
        lastDay: _v62i(j['d']),
        spendM: SimMath.clamp(_v62d(j['sp']), 0, 1000),
        cooldownUntilDay: _v62i(j['cd']),
      );
}

/// Root v62 state container persisted on `WorldState.v62`.
class V62AssistantState {
  V62AssistantState({
    AssistantProtectionSet? protections,
    Map<String, Set<String>>? entityDeniedPermissions,
    Map<String, Set<String>>? entityAllowedPermissions,
    Map<String, String>? entityModes,
    Map<String, String>? inactivityReasonByRole,
    List<ContentProposal>? proposals,
    Map<String, SharedMarketingEntry>? marketingCoord,
    Map<String, int>? lastQuarterlyReviewDayByRole,
    Map<String, int>? lastAnnualReviewDayByRole,
    this.movieStudioPresetApplied = false,
  })  : protections = protections ?? AssistantProtectionSet(),
        entityDeniedPermissions = Map.of(entityDeniedPermissions ?? const {}),
        entityAllowedPermissions = Map.of(entityAllowedPermissions ?? const {}),
        entityModes = Map.of(entityModes ?? const {}),
        inactivityReasonByRole = Map.of(inactivityReasonByRole ?? const {}),
        proposals = List.of(proposals ?? const []),
        marketingCoord = Map.of(marketingCoord ?? const {}),
        lastQuarterlyReviewDayByRole = Map.of(lastQuarterlyReviewDayByRole ?? const {}),
        lastAnnualReviewDayByRole = Map.of(lastAnnualReviewDayByRole ?? const {});

  AssistantProtectionSet protections;
  /// Per-entity explicit denied permission keys (`ott:12` -> {'create_original_movies'}).
  Map<String, Set<String>> entityDeniedPermissions;
  /// Optional explicit allow-list per entity; when non-empty, ONLY listed keys run.
  Map<String, Set<String>> entityAllowedPermissions;
  /// Explicit 4-mode override per business (`off`, `manual`, `advisory`, `autonomous`).
  Map<String, String> entityModes;
  /// Honest explanation of why an assistant remained inactive during its last cycle.
  Map<String, String> inactivityReasonByRole;
  List<ContentProposal> proposals;
  Map<String, SharedMarketingEntry> marketingCoord;
  Map<String, int> lastQuarterlyReviewDayByRole;
  Map<String, int> lastAnnualReviewDayByRole;
  bool movieStudioPresetApplied;

  Map<String, dynamic> toJson() => {
        'pt': protections.toJson(),
        'dp': entityDeniedPermissions.map((k, v) => MapEntry(k, v.toList())),
        'ap': entityAllowedPermissions.map((k, v) => MapEntry(k, v.toList())),
        'em': entityModes,
        'ir': inactivityReasonByRole,
        'pr': proposals.map((p) => p.toJson()).toList(),
        'mc': marketingCoord.map((k, v) => MapEntry(k, v.toJson())),
        'qr': lastQuarterlyReviewDayByRole,
        'ar': lastAnnualReviewDayByRole,
        'msp': movieStudioPresetApplied,
      };

  factory V62AssistantState.fromJson(Map<String, dynamic> j) {
    Map<String, Set<String>> decSetMap(String key) {
      final out = <String, Set<String>>{};
      if (j[key] is Map) {
        (j[key] as Map<dynamic, dynamic>).forEach((k, v) {
          if (v is List) out[k.toString()] = v.whereType<String>().toSet();
        });
      }
      return out;
    }

    Map<String, int> decIntMap(String key) {
      final out = <String, int>{};
      if (j[key] is Map) {
        (j[key] as Map<dynamic, dynamic>).forEach((k, v) {
          if (v is num) out[k.toString()] = v.toInt();
        });
      }
      return out;
    }

    final em = <String, String>{};
    if (j['em'] is Map) {
      (j['em'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is String) em[k.toString()] = v;
      });
    }
    final ir = <String, String>{};
    if (j['ir'] is Map) {
      (j['ir'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is String) ir[k.toString()] = v;
      });
    }
    final mc = <String, SharedMarketingEntry>{};
    if (j['mc'] is Map) {
      (j['mc'] as Map<dynamic, dynamic>).forEach((k, v) {
        if (v is Map) mc[k.toString()] = SharedMarketingEntry.fromJson(_v62m(v));
      });
    }
    return V62AssistantState(
      protections: j['pt'] is Map
          ? AssistantProtectionSet.fromJson(_v62m(j['pt']))
          : AssistantProtectionSet(),
      entityDeniedPermissions: decSetMap('dp'),
      entityAllowedPermissions: decSetMap('ap'),
      entityModes: em,
      inactivityReasonByRole: ir,
      proposals: (j['pr'] is List ? j['pr'] as List : const <dynamic>[])
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => ContentProposal.fromJson(_v62m(m)))
          .toList(),
      marketingCoord: mc,
      lastQuarterlyReviewDayByRole: decIntMap('qr'),
      lastAnnualReviewDayByRole: decIntMap('ar'),
      movieStudioPresetApplied: j['msp'] == true,
    );
  }
}
