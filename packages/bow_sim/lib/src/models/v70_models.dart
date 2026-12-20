/// Box Office War v70.0.0 — Streaming Empire Models (v63–v70).
///
/// Pure Dart, deterministic, JSON-serializable, additive under `WorldState.v70`
/// (schema version 70). Covers:
/// - v63: Per-platform accounting, amortization, cash flow vs profit & lifecycle
/// - v64: Title-level attribution, ranks & profitability
/// - v65: Unified 12-format streaming content & renewal evaluations
/// - v66: Global streaming wars leaderboard
/// - v67: Dynamic 8-segment subscriber customer-choice mix
/// - v68: Advertising inventory & sponsorship contracts
/// - v69: Assistant 3.0 3-alternative comparisons & natural directives
library;

import '../core/math_utils.dart';

double _v70d(dynamic v, [double fallback = 0.0]) {
  if (v is num && v.isFinite) return v.toDouble();
  return fallback;
}

int _v70i(dynamic v, [int fallback = 0]) =>
    v is num && v.isFinite ? v.toInt() : fallback;

String _v70s(dynamic v, [String fallback = '']) => v is String ? v : fallback;

/// v63: 6-tier OTT platform lifecycle stage driven strictly by real performance.
enum OttLifecycleStage {
  startup('startup', 'Startup'),
  regionalChallenger('regional_challenger', 'Regional Challenger'),
  emergingPlatform('emerging_platform', 'Emerging Platform'),
  establishedPlatform('established_platform', 'Established Platform'),
  globalLeader('global_leader', 'Global Streaming Leader'),
  entertainmentGiant('entertainment_giant', 'Entertainment Giant');

  const OttLifecycleStage(this.id, this.label);
  final String id;
  final String label;

  static OttLifecycleStage fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => OttLifecycleStage.startup,
      );
}

/// v63: Per-platform monthly P&L separating Cash Flow from Accounting Profit,
/// content amortization, cash runway, and break-even subscriber forecasts.
class V70PlatformAccounting {
  V70PlatformAccounting({
    required this.platformId,
    this.monthLabel = '',
    this.subRevM = 0.0,
    this.adRevM = 0.0,
    this.transactionalRevM = 0.0,
    this.sponsorshipRevM = 0.0,
    this.liveEventRevM = 0.0,
    this.cashContentOutM = 0.0,
    this.amortizedContentM = 0.0,
    this.bandwidthM = 0.0,
    this.techM = 0.0,
    this.marketingM = 0.0,
    this.operationsM = 0.0,
    this.cashFlowM = 0.0,
    this.accountingProfitM = 0.0,
    this.runwayMonths = 99.0,
    this.breakEvenSubsM = 0.0,
    this.lifecycleStage = 'startup',
    this.unprofitableMonths = 0,
    this.effectiveFillRate = 0.52,
    this.avgAdCpmUsd = 14.0,
    List<double>? forecastCashflow12M,
  }) : forecastCashflow12M = List.of(forecastCashflow12M ?? const []);

  final int platformId;
  String monthLabel;
  double subRevM;
  double adRevM;
  double transactionalRevM;
  double sponsorshipRevM;
  double liveEventRevM;
  double cashContentOutM;
  double amortizedContentM;
  double bandwidthM;
  double techM;
  double marketingM;
  double operationsM;
  double cashFlowM;
  double accountingProfitM;
  double runwayMonths;
  double breakEvenSubsM;
  String lifecycleStage;
  int unprofitableMonths;
  double effectiveFillRate;
  double avgAdCpmUsd;
  List<double> forecastCashflow12M;

  double get totalRevenueM => SimMath.round2(
      subRevM + adRevM + transactionalRevM + sponsorshipRevM + liveEventRevM);

  double get totalOpexExContentM =>
      SimMath.round2(bandwidthM + techM + marketingM + operationsM);

  OttLifecycleStage get stageEnum => OttLifecycleStage.fromId(lifecycleStage);

  Map<String, dynamic> toJson() => {
        'pid': platformId,
        'ml': monthLabel,
        'sr': subRevM,
        'ar': adRevM,
        'tr': transactionalRevM,
        'sp': sponsorshipRevM,
        'lr': liveEventRevM,
        'cco': cashContentOutM,
        'am': amortizedContentM,
        'bw': bandwidthM,
        'te': techM,
        'mk': marketingM,
        'op': operationsM,
        'cf': cashFlowM,
        'ap': accountingProfitM,
        'rw': runwayMonths,
        'be': breakEvenSubsM,
        'ls': lifecycleStage,
        'um': unprofitableMonths,
        'fr': effectiveFillRate,
        'cpm': avgAdCpmUsd,
        'fc': forecastCashflow12M,
      };

  factory V70PlatformAccounting.fromJson(Map<String, dynamic> j) => V70PlatformAccounting(
        platformId: _v70i(j['pid']),
        monthLabel: _v70s(j['ml']),
        subRevM: _v70d(j['sr']),
        adRevM: _v70d(j['ar']),
        transactionalRevM: _v70d(j['tr']),
        sponsorshipRevM: _v70d(j['sp']),
        liveEventRevM: _v70d(j['lr']),
        cashContentOutM: _v70d(j['cco']),
        amortizedContentM: _v70d(j['am']),
        bandwidthM: _v70d(j['bw']),
        techM: _v70d(j['te']),
        marketingM: _v70d(j['mk']),
        operationsM: _v70d(j['op']),
        cashFlowM: _v70d(j['cf']),
        accountingProfitM: _v70d(j['ap']),
        runwayMonths: SimMath.clamp(_v70d(j['rw'], 99.0), 0, 999),
        breakEvenSubsM: _v70d(j['be']),
        lifecycleStage: _v70s(j['ls'], 'startup'),
        unprofitableMonths: _v70i(j['um']).clamp(0, 600),
        effectiveFillRate: SimMath.clamp(_v70d(j['fr'], 0.52), 0.1, 0.98),
        avgAdCpmUsd: SimMath.clamp(_v70d(j['cpm'], 14.0), 1.0, 90.0),
        forecastCashflow12M: j['fc'] is List
            ? (j['fc'] as List).map((e) => _v70d(e)).toList()
            : const [],
      );
}

/// v68: Real advertising sponsorship / brand partnership contract.
class AdSponsorshipContract {
  AdSponsorshipContract({
    required this.id,
    required this.platformId,
    required this.sponsorName,
    required this.category, // title_sponsor | sports | regional | brand_bundle
    required this.monthlyFeeM,
    required this.adLoadPenalty,
    required this.startDay,
    required this.endDay,
    this.active = true,
  });

  final int id;
  final int platformId;
  final String sponsorName;
  final String category;
  final double monthlyFeeM;
  final double adLoadPenalty; // 0..2.5 extra effective ad load minutes/hr
  final int startDay;
  final int endDay;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'pid': platformId,
        'sn': sponsorName,
        'cat': category,
        'fee': monthlyFeeM,
        'pen': adLoadPenalty,
        'sd': startDay,
        'ed': endDay,
        'a': active,
      };

  factory AdSponsorshipContract.fromJson(Map<String, dynamic> j) => AdSponsorshipContract(
        id: _v70i(j['id']),
        platformId: _v70i(j['pid']),
        sponsorName: _v70s(j['sn'], 'Sponsor'),
        category: _v70s(j['cat'], 'brand_bundle'),
        monthlyFeeM: SimMath.clamp(_v70d(j['fee']), 0.0, 200.0),
        adLoadPenalty: SimMath.clamp(_v70d(j['pen']), 0.0, 4.0),
        startDay: _v70i(j['sd']),
        endDay: _v70i(j['ed']),
        active: j['a'] != false,
      );
}

/// v66: Monthly competitive streaming wars leaderboard entry.
class V70LeaderboardEntry {
  V70LeaderboardEntry({
    required this.platformId,
    required this.name,
    required this.ownerCompanyId,
    required this.isPlayer,
    required this.rank,
    required this.paidSubsM,
    required this.monthlyRevM,
    required this.monthlyProfitM,
    required this.marketShare,
    required this.originalsCount,
    required this.lifecycleStage,
  });

  final int platformId;
  final String name;
  final String ownerCompanyId;
  final bool isPlayer;
  final int rank;
  final double paidSubsM;
  final double monthlyRevM;
  final double monthlyProfitM;
  final double marketShare;
  final int originalsCount;
  final String lifecycleStage;

  Map<String, dynamic> toJson() => {
        'pid': platformId,
        'n': name,
        'own': ownerCompanyId,
        'pl': isPlayer,
        'rk': rank,
        'sub': paidSubsM,
        'rev': monthlyRevM,
        'pr': monthlyProfitM,
        'ms': marketShare,
        'orig': originalsCount,
        'ls': lifecycleStage,
      };

  factory V70LeaderboardEntry.fromJson(Map<String, dynamic> j) => V70LeaderboardEntry(
        platformId: _v70i(j['pid']),
        name: _v70s(j['n']),
        ownerCompanyId: _v70s(j['own']),
        isPlayer: j['pl'] == true,
        rank: _v70i(j['rk'], 1),
        paidSubsM: _v70d(j['sub']),
        monthlyRevM: _v70d(j['rev']),
        monthlyProfitM: _v70d(j['pr']),
        marketShare: _v70d(j['ms']),
        originalsCount: _v70i(j['orig']),
        lifecycleStage: _v70s(j['ls'], 'startup'),
      );
}

/// v69: Transparent 3-alternative strategic comparison recorded by Assistant 3.0.
class V70AlternativeEval {
  V70AlternativeEval({
    required this.day,
    required this.platformId,
    required this.problem,
    required this.chosenLabel,
    required this.doNothingScore,
    required this.rationale,
    List<String>? options,
  }) : options = List.of(options ?? const []);

  final int day;
  final int platformId;
  final String problem;
  final String chosenLabel;
  final double doNothingScore;
  final String rationale;
  final List<String> options;

  Map<String, dynamic> toJson() => {
        'd': day,
        'pid': platformId,
        'pb': problem,
        'ch': chosenLabel,
        'dn': doNothingScore,
        'why': rationale,
        'opt': options,
      };

  factory V70AlternativeEval.fromJson(Map<String, dynamic> j) => V70AlternativeEval(
        day: _v70i(j['d']),
        platformId: _v70i(j['pid']),
        problem: _v70s(j['pb']),
        chosenLabel: _v70s(j['ch']),
        doNothingScore: _v70d(j['dn']),
        rationale: _v70s(j['why']),
        options: j['opt'] is List ? (j['opt'] as List).whereType<String>().toList() : const [],
      );
}

/// Root additive state persisted under `WorldState.v70` (`'v70'`).
class V70StreamingState {
  V70StreamingState({
    Map<String, V70PlatformAccounting>? accountingByPlatform,
    List<AdSponsorshipContract>? sponsorships,
    Map<String, Map<String, double>>? segmentMixByPlatform,
    List<V70LeaderboardEntry>? leaderboard,
    List<V70AlternativeEval>? alternativeEvals,
    Map<String, String>? activeDirectivesByPlatform,
    Map<String, double>? monthlyContentCashOutByPlatform,
    Map<String, double>? lastTransactionalRevByPlatform,
  })  : accountingByPlatform = Map.of(accountingByPlatform ?? const {}),
        sponsorships = List.of(sponsorships ?? const []),
        segmentMixByPlatform = Map.of(segmentMixByPlatform ?? const {}),
        leaderboard = List.of(leaderboard ?? const []),
        alternativeEvals = List.of(alternativeEvals ?? const []),
        activeDirectivesByPlatform = Map.of(activeDirectivesByPlatform ?? const {}),
        monthlyContentCashOutByPlatform = Map.of(monthlyContentCashOutByPlatform ?? const {}),
        lastTransactionalRevByPlatform = Map.of(lastTransactionalRevByPlatform ?? const {});

  Map<String, V70PlatformAccounting> accountingByPlatform;
  List<AdSponsorshipContract> sponsorships;
  Map<String, Map<String, double>> segmentMixByPlatform; // platformId -> {segmentId: share}
  List<V70LeaderboardEntry> leaderboard;
  List<V70AlternativeEval> alternativeEvals;
  Map<String, String> activeDirectivesByPlatform;
  Map<String, double> monthlyContentCashOutByPlatform;
  Map<String, double> lastTransactionalRevByPlatform;

  V70PlatformAccounting? accountingFor(int platformId) => accountingByPlatform['$platformId'];

  Map<String, dynamic> toJson() => {
        'acc': accountingByPlatform.map((k, v) => MapEntry(k, v.toJson())),
        'sp': sponsorships.map((s) => s.toJson()).toList(),
        'seg': segmentMixByPlatform,
        'lb': leaderboard.map((e) => e.toJson()).toList(),
        'alt': alternativeEvals.map((e) => e.toJson()).toList(),
        'dir': activeDirectivesByPlatform,
        'cco': monthlyContentCashOutByPlatform,
        'trv': lastTransactionalRevByPlatform,
      };

  factory V70StreamingState.fromJson(Map<String, dynamic> j) {
    final acc = <String, V70PlatformAccounting>{};
    if (j['acc'] is Map) {
      (j['acc'] as Map).forEach((k, v) {
        if (v is Map) {
          acc['$k'] = V70PlatformAccounting.fromJson(
              v.map((ik, iv) => MapEntry('$ik', iv)));
        }
      });
    }
    final seg = <String, Map<String, double>>{};
    if (j['seg'] is Map) {
      (j['seg'] as Map).forEach((k, v) {
        if (v is Map) {
          seg['$k'] = v.map((sk, sv) => MapEntry('$sk', _v70d(sv)));
        }
      });
    }
    final dir = <String, String>{};
    if (j['dir'] is Map) {
      (j['dir'] as Map).forEach((k, v) => dir['$k'] = _v70s(v));
    }
    final cco = <String, double>{};
    if (j['cco'] is Map) {
      (j['cco'] as Map).forEach((k, v) => cco['$k'] = _v70d(v));
    }
    final trv = <String, double>{};
    if (j['trv'] is Map) {
      (j['trv'] as Map).forEach((k, v) => trv['$k'] = _v70d(v));
    }
    return V70StreamingState(
      accountingByPlatform: acc,
      sponsorships: j['sp'] is List
          ? (j['sp'] as List)
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => AdSponsorshipContract.fromJson(
                  m.map((k, v) => MapEntry('$k', v))))
              .toList()
          : const [],
      segmentMixByPlatform: seg,
      leaderboard: j['lb'] is List
          ? (j['lb'] as List)
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => V70LeaderboardEntry.fromJson(
                  m.map((k, v) => MapEntry('$k', v))))
              .toList()
          : const [],
      alternativeEvals: j['alt'] is List
          ? (j['alt'] as List)
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => V70AlternativeEval.fromJson(
                  m.map((k, v) => MapEntry('$k', v))))
              .toList()
          : const [],
      activeDirectivesByPlatform: dir,
      monthlyContentCashOutByPlatform: cco,
      lastTransactionalRevByPlatform: trv,
    );
  }
}
