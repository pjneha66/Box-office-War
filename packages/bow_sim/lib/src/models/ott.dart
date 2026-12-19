/// First-class OTT Streaming Platform models.
/// Covers subscription tiers (FAST/AVOD/Mobile/Basic/Standard/Premium/Family/
/// Annual/Bundle/PPV/TVOD), finite regional subscriber cohorts, retention,
/// household sharing, ad impressions, CAC/LTV, and causal explanations.
library;

import '../core/math_utils.dart';
import 'enums.dart';
import 'v52_models.dart';

class SubscriptionPlan {
  SubscriptionPlan({
    required this.type,
    required this.active,
    required this.monthlyPriceUsd,
    required this.adLoadMinutesPerHour,
    required this.maxQuality,
    required this.maxStreams,
    this.subscribersM = 0.0,
  });

  final SubscriptionPlanType type;
  bool active;
  double monthlyPriceUsd; // 0 for FAST
  double adLoadMinutesPerHour; // 0 for ad-free
  StreamingQuality maxQuality;
  int maxStreams;
  double subscribersM;

  double get effectiveMonthlyPrice =>
      type.isFree ? 0.0 : SimMath.clamp(monthlyPriceUsd, 0.5, 199.0);

  Map<String, dynamic> toJson() => {
        't': type.id,
        'a': active,
        'p': monthlyPriceUsd,
        'ad': adLoadMinutesPerHour,
        'q': maxQuality.id,
        's': maxStreams,
        'sub': subscribersM,
      };

  factory SubscriptionPlan.fromJson(Map<String, dynamic> j) => SubscriptionPlan(
        type: SubscriptionPlanType.fromId(j['t'] is String ? j['t'] as String : 'standard'),
        active: j['a'] != false,
        monthlyPriceUsd: j['p'] is num ? (j['p'] as num).toDouble() : 9.99,
        adLoadMinutesPerHour: j['ad'] is num ? (j['ad'] as num).toDouble() : 0.0,
        maxQuality: StreamingQuality.fromId(j['q'] is String ? j['q'] as String : 'hd'),
        maxStreams: SimMath.clampInt(j['s'] is num ? (j['s'] as num).toInt() : 2, 1, 8),
        subscribersM: SimMath.clamp(j['sub'] is num ? (j['sub'] as num).toDouble() : 0.0, 0.0, 1500.0),
      );
}

class OttTerritoryState {
  OttTerritoryState({
    required this.marketId,
    this.launched = false,
    this.priceIndex = 1.0, // local price multiplier vs base USD
    this.localizationScore = 0.5, // 0..1 dubbed/subbed/local titles
    this.marketingBudgetMonthlyM = 0.0,
    this.paidSubscribersM = 0.0,
    this.freeUsersM = 0.0,
    this.monthlyGrossAddsM = 0.0,
    this.monthlyReturningM = 0.0,
    this.monthlyChurnM = 0.0,
    this.monthlyUpgradesM = 0.0,
    this.monthlyDowngradesM = 0.0,
    this.marketShare = 0.0,
    this.monthlyWatchHoursM = 0.0,
    this.monthlyAdRevenueM = 0.0,
    this.monthlySubRevenueM = 0.0,
  });

  final String marketId;
  bool launched;
  double priceIndex;
  double localizationScore;
  double marketingBudgetMonthlyM;
  double paidSubscribersM;
  double freeUsersM;
  double monthlyGrossAddsM;
  double monthlyReturningM;
  double monthlyChurnM;
  double monthlyUpgradesM;
  double monthlyDowngradesM;
  double marketShare; // 0..1 of addressable households in market
  double monthlyWatchHoursM;
  double monthlyAdRevenueM;
  double monthlySubRevenueM;

  double get totalUsersM => SimMath.round4(paidSubscribersM + freeUsersM);
  double get monthlyNetAddsM =>
      SimMath.round4(monthlyGrossAddsM + monthlyReturningM - monthlyChurnM);

  Map<String, dynamic> toJson() => {
        'm': marketId,
        'l': launched,
        'pi': priceIndex,
        'loc': localizationScore,
        'mkt': marketingBudgetMonthlyM,
        'ps': paidSubscribersM,
        'fu': freeUsersM,
        'ga': monthlyGrossAddsM,
        'ret': monthlyReturningM,
        'ch': monthlyChurnM,
        'up': monthlyUpgradesM,
        'dn': monthlyDowngradesM,
        'sh': marketShare,
        'wh': monthlyWatchHoursM,
        'adr': monthlyAdRevenueM,
        'subr': monthlySubRevenueM,
      };

  factory OttTerritoryState.fromJson(Map<String, dynamic> j) => OttTerritoryState(
        marketId: j['m'] is String ? j['m'] as String : 'us_ca',
        launched: j['l'] == true,
        priceIndex: SimMath.clamp(j['pi'] is num ? (j['pi'] as num).toDouble() : 1.0, 0.12, 2.5),
        localizationScore: SimMath.clamp(j['loc'] is num ? (j['loc'] as num).toDouble() : 0.5, 0.0, 1.0),
        marketingBudgetMonthlyM: j['mkt'] is num ? (j['mkt'] as num).toDouble() : 0.0,
        paidSubscribersM: SimMath.clamp(j['ps'] is num ? (j['ps'] as num).toDouble() : 0.0, 0.0, 1000.0),
        freeUsersM: SimMath.clamp(j['fu'] is num ? (j['fu'] as num).toDouble() : 0.0, 0.0, 1000.0),
        monthlyGrossAddsM: j['ga'] is num ? (j['ga'] as num).toDouble() : 0.0,
        monthlyReturningM: j['ret'] is num ? (j['ret'] as num).toDouble() : 0.0,
        monthlyChurnM: j['ch'] is num ? (j['ch'] as num).toDouble() : 0.0,
        monthlyUpgradesM: j['up'] is num ? (j['up'] as num).toDouble() : 0.0,
        monthlyDowngradesM: j['dn'] is num ? (j['dn'] as num).toDouble() : 0.0,
        marketShare: SimMath.clamp(j['sh'] is num ? (j['sh'] as num).toDouble() : 0.0, 0.0, 1.0),
        monthlyWatchHoursM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0.0,
        monthlyAdRevenueM: j['adr'] is num ? (j['adr'] as num).toDouble() : 0.0,
        monthlySubRevenueM: j['subr'] is num ? (j['subr'] as num).toDouble() : 0.0,
      );
}

class OttMonthlySnapshot {
  OttMonthlySnapshot({
    required this.monthLabel,
    required this.endDay,
    required this.totalSubscribersM,
    required this.paidSubscribersM,
    required this.mauM,
    required this.dauM,
    required this.grossAddsM,
    required this.netAddsM,
    required this.churnRateMonthly,
    required this.arpuUsd,
    required this.cacUsd,
    required this.ltvUsd,
    required this.watchHoursM,
    required this.completionRate,
    required this.adImpressionsM,
    required this.adRevenueM,
    required this.subRevenueM,
    required this.operatingProfitM,
    required this.cashBurnM,
    required this.globalMarketShare,
    required this.contentRoi,
    required this.reasons,
  });

  final String monthLabel;
  final int endDay;
  final double totalSubscribersM;
  final double paidSubscribersM;
  final double mauM;
  final double dauM;
  final double grossAddsM;
  final double netAddsM;
  final double churnRateMonthly; // 0..1
  final double arpuUsd;
  final double cacUsd;
  final double ltvUsd;
  final double watchHoursM;
  final double completionRate; // 0..1
  final double adImpressionsM;
  final double adRevenueM;
  final double subRevenueM;
  final double operatingProfitM;
  final double cashBurnM;
  final double globalMarketShare;
  final double contentRoi;
  final List<String> reasons; // Explicit explanations of metric changes!

  Map<String, dynamic> toJson() => {
        'lbl': monthLabel,
        'd': endDay,
        'tot': totalSubscribersM,
        'paid': paidSubscribersM,
        'mau': mauM,
        'dau': dauM,
        'ga': grossAddsM,
        'na': netAddsM,
        'ch': churnRateMonthly,
        'arpu': arpuUsd,
        'cac': cacUsd,
        'ltv': ltvUsd,
        'wh': watchHoursM,
        'comp': completionRate,
        'imp': adImpressionsM,
        'adr': adRevenueM,
        'subr': subRevenueM,
        'op': operatingProfitM,
        'burn': cashBurnM,
        'sh': globalMarketShare,
        'roi': contentRoi,
        'rsn': reasons,
      };

  factory OttMonthlySnapshot.fromJson(Map<String, dynamic> j) => OttMonthlySnapshot(
        monthLabel: j['lbl'] is String ? j['lbl'] as String : '',
        endDay: j['d'] is num ? (j['d'] as num).toInt() : 0,
        totalSubscribersM: j['tot'] is num ? (j['tot'] as num).toDouble() : 0,
        paidSubscribersM: j['paid'] is num ? (j['paid'] as num).toDouble() : 0,
        mauM: j['mau'] is num ? (j['mau'] as num).toDouble() : 0,
        dauM: j['dau'] is num ? (j['dau'] as num).toDouble() : 0,
        grossAddsM: j['ga'] is num ? (j['ga'] as num).toDouble() : 0,
        netAddsM: j['na'] is num ? (j['na'] as num).toDouble() : 0,
        churnRateMonthly: j['ch'] is num ? (j['ch'] as num).toDouble() : 0,
        arpuUsd: j['arpu'] is num ? (j['arpu'] as num).toDouble() : 0,
        cacUsd: j['cac'] is num ? (j['cac'] as num).toDouble() : 0,
        ltvUsd: j['ltv'] is num ? (j['ltv'] as num).toDouble() : 0,
        watchHoursM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0,
        completionRate: j['comp'] is num ? (j['comp'] as num).toDouble() : 0,
        adImpressionsM: j['imp'] is num ? (j['imp'] as num).toDouble() : 0,
        adRevenueM: j['adr'] is num ? (j['adr'] as num).toDouble() : 0,
        subRevenueM: j['subr'] is num ? (j['subr'] as num).toDouble() : 0,
        operatingProfitM: j['op'] is num ? (j['op'] as num).toDouble() : 0,
        cashBurnM: j['burn'] is num ? (j['burn'] as num).toDouble() : 0,
        globalMarketShare: j['sh'] is num ? (j['sh'] as num).toDouble() : 0,
        contentRoi: j['roi'] is num ? (j['roi'] as num).toDouble() : 0,
        reasons: j['rsn'] is List ? (j['rsn'] as List).whereType<String>().toList() : const [],
      );
}

class OttPlatform {
  OttPlatform({
    required this.id,
    required this.ownerCompanyId,
    required this.name,
    required this.brandIdentity, // prestige, family, mass_market, anime_youth, sports, horror_cult, regional
    this.active = true,
    this.launchedDay = 1,
    this.maxQuality = StreamingQuality.hd,
    this.techLevel = 1, // 1..10 recommendation, compression, UX
    this.reliability = 0.96, // 0.5..0.999 uptime & buffering quality
    this.householdSharingRate = 0.22, // 0..0.55 unpaid shared households
    this.sharingCrackdownActive = false,
    this.crackdownGraceDays = 0,
    this.monthlyMarketingBudgetM = 2.0,
    this.monthlyTechInvestmentM = 0.8,
    this.satisfaction = 0.68, // 0..1
    this.supportedDevices = const ['Mobile', 'Web', 'Smart TV'],
    this.supportedLanguages = const ['English'],
    this.currentMauM = 0.0,
    this.currentDauM = 0.0,
    this.currentChurnRateMonthly = 0.055,
    this.currentArpuUsd = 8.0,
    this.currentCacUsd = 18.0,
    this.currentLtvUsd = 145.0,
    this.currentWatchHoursMonthlyM = 0.0,
    this.currentCompletionRate = 0.62,
    this.currentAdImpressionsMonthlyM = 0.0,
    this.currentAdRevenueMonthlyM = 0.0,
    this.currentSubRevenueMonthlyM = 0.0,
    this.currentOperatingProfitMonthlyM = 0.0,
    this.currentCashBurnMonthlyM = 0.0,
    this.currentContentRoi = 1.0,
    this.globalMarketShare = 0.0,
    this.pendingSubscribersBoostM = 0.0, // audience-evaluated premiere adds ONLY
    this.catalogFreshness = 0.65,
    this.lastDailyWatchHoursM = 0.0,
    this.dailyWatchHoursCapacityM = 0.0,
    this.lastMajorPremiereDay = 0,
    List<SubscriptionPlan>? plans,
    Map<String, OttTerritoryState>? territories,
    List<OttMonthlySnapshot>? monthlyHistory,
    List<String>? latestExplanations,
    OttSubscriberCohorts? subscriberCohorts,
  })  : plans = List.of(plans ?? const []),
        territories = Map.of(territories ?? const {}),
        monthlyHistory = List.of(monthlyHistory ?? const []),
        latestExplanations = List.of(latestExplanations ?? const []),
        subscriberCohorts = subscriberCohorts ?? OttSubscriberCohorts();

  final int id;
  String ownerCompanyId;
  String name;
  String brandIdentity;
  bool active;
  int launchedDay;
  StreamingQuality maxQuality;
  int techLevel;
  double reliability;
  double householdSharingRate;
  bool sharingCrackdownActive;
  int crackdownGraceDays;
  double monthlyMarketingBudgetM;
  double monthlyTechInvestmentM;
  double satisfaction;
  List<String> supportedDevices;
  List<String> supportedLanguages;

  // Live tracked KPIs (derived strictly from simulated markets & titles!)
  double currentMauM;
  double currentDauM;
  double currentChurnRateMonthly;
  double currentArpuUsd;
  double currentCacUsd;
  double currentLtvUsd;
  double currentWatchHoursMonthlyM;
  double currentCompletionRate;
  double currentAdImpressionsMonthlyM;
  double currentAdRevenueMonthlyM;
  double currentSubRevenueMonthlyM;
  double currentOperatingProfitMonthlyM;
  double currentCashBurnMonthlyM;
  double currentContentRoi;
  double globalMarketShare;
  double pendingSubscribersBoostM;
  double catalogFreshness;
  double lastDailyWatchHoursM;
  double dailyWatchHoursCapacityM;
  int lastMajorPremiereDay;

  final List<SubscriptionPlan> plans;
  final Map<String, OttTerritoryState> territories;
  final List<OttMonthlySnapshot> monthlyHistory;
  final List<String> latestExplanations;
  final OttSubscriberCohorts subscriberCohorts;

  double get totalPaidSubscribersM => SimMath.round4(
      territories.values.fold(0.0, (s, t) => s + t.paidSubscribersM));

  double get totalFreeUsersM =>
      SimMath.round4(territories.values.fold(0.0, (s, t) => s + t.freeUsersM));

  double get totalSubscribersM =>
      SimMath.round4(totalPaidSubscribersM + totalFreeUsersM);

  double get weightedAvgPaidPriceUsd {
    final activePaid = plans.where((p) => p.active && !p.type.isFree && !p.type.isTransactional).toList();
    if (activePaid.isEmpty) return 0.0;
    final subSum = activePaid.fold(0.0, (s, p) => s + p.subscribersM);
    if (subSum <= 0.001) {
      return activePaid.fold(0.0, (s, p) => s + p.effectiveMonthlyPrice) /
          activePaid.length;
    }
    return activePaid.fold(
            0.0, (s, p) => s + p.effectiveMonthlyPrice * p.subscribersM) /
        subSum;
  }

  List<String> get launchedMarketIds =>
      territories.values.where((t) => t.launched).map((t) => t.marketId).toList();

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        'n': name,
        'br': brandIdentity,
        'act': active,
        'ld': launchedDay,
        'mq': maxQuality.id,
        'tl': techLevel,
        'rel': reliability,
        'hs': householdSharingRate,
        'crk': sharingCrackdownActive,
        'crkD': crackdownGraceDays,
        'mkt': monthlyMarketingBudgetM,
        'tech': monthlyTechInvestmentM,
        'sat': satisfaction,
        'dev': supportedDevices,
        'lang': supportedLanguages,
        'mau': currentMauM,
        'dau': currentDauM,
        'ch': currentChurnRateMonthly,
        'arpu': currentArpuUsd,
        'cac': currentCacUsd,
        'ltv': currentLtvUsd,
        'wh': currentWatchHoursMonthlyM,
        'comp': currentCompletionRate,
        'imp': currentAdImpressionsMonthlyM,
        'adr': currentAdRevenueMonthlyM,
        'subr': currentSubRevenueMonthlyM,
        'op': currentOperatingProfitMonthlyM,
        'burn': currentCashBurnMonthlyM,
        'roi': currentContentRoi,
        'sh': globalMarketShare,
        'boost': pendingSubscribersBoostM,
        'fresh': catalogFreshness,
        'dwh': lastDailyWatchHoursM,
        'dwhCap': dailyWatchHoursCapacityM,
        'lmp': lastMajorPremiereDay,
        'plans': plans.map((p) => p.toJson()).toList(),
        'terr': territories.map((k, v) => MapEntry(k, v.toJson())),
        'hist': monthlyHistory.map((h) => h.toJson()).toList(),
        'exp': latestExplanations,
        'coh': subscriberCohorts.toJson(),
      };

  factory OttPlatform.fromJson(Map<String, dynamic> j) {
    final plansRaw = j['plans'] is List ? j['plans'] as List<dynamic> : const <dynamic>[];
    final terrRaw = j['terr'] is Map ? j['terr'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final histRaw = j['hist'] is List ? j['hist'] as List<dynamic> : const <dynamic>[];
    return OttPlatform(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
      name: j['n'] is String ? j['n'] as String : 'StreamCo',
      brandIdentity: j['br'] is String ? j['br'] as String : 'mass_market',
      active: j['act'] != false,
      launchedDay: j['ld'] is num ? (j['ld'] as num).toInt() : 1,
      maxQuality: StreamingQuality.fromId(j['mq'] is String ? j['mq'] as String : 'hd'),
      techLevel: SimMath.clampInt(j['tl'] is num ? (j['tl'] as num).toInt() : 1, 1, 10),
      reliability: SimMath.clamp(j['rel'] is num ? (j['rel'] as num).toDouble() : 0.96, 0.5, 0.999),
      householdSharingRate: SimMath.clamp(j['hs'] is num ? (j['hs'] as num).toDouble() : 0.22, 0.0, 0.6),
      sharingCrackdownActive: j['crk'] == true,
      crackdownGraceDays: j['crkD'] is num ? (j['crkD'] as num).toInt() : 0,
      monthlyMarketingBudgetM: j['mkt'] is num ? (j['mkt'] as num).toDouble() : 2.0,
      monthlyTechInvestmentM: j['tech'] is num ? (j['tech'] as num).toDouble() : 0.8,
      satisfaction: SimMath.clamp(j['sat'] is num ? (j['sat'] as num).toDouble() : 0.68, 0.0, 1.0),
      supportedDevices: j['dev'] is List ? (j['dev'] as List).whereType<String>().toList() : const ['Mobile', 'Web', 'Smart TV'],
      supportedLanguages: j['lang'] is List ? (j['lang'] as List).whereType<String>().toList() : const ['English'],
      currentMauM: j['mau'] is num ? (j['mau'] as num).toDouble() : 0,
      currentDauM: j['dau'] is num ? (j['dau'] as num).toDouble() : 0,
      currentChurnRateMonthly: j['ch'] is num ? (j['ch'] as num).toDouble() : 0.055,
      currentArpuUsd: j['arpu'] is num ? (j['arpu'] as num).toDouble() : 8.0,
      currentCacUsd: j['cac'] is num ? (j['cac'] as num).toDouble() : 18.0,
      currentLtvUsd: j['ltv'] is num ? (j['ltv'] as num).toDouble() : 145.0,
      currentWatchHoursMonthlyM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0,
      currentCompletionRate: j['comp'] is num ? (j['comp'] as num).toDouble() : 0.62,
      currentAdImpressionsMonthlyM: j['imp'] is num ? (j['imp'] as num).toDouble() : 0,
      currentAdRevenueMonthlyM: j['adr'] is num ? (j['adr'] as num).toDouble() : 0,
      currentSubRevenueMonthlyM: j['subr'] is num ? (j['subr'] as num).toDouble() : 0,
      currentOperatingProfitMonthlyM: j['op'] is num ? (j['op'] as num).toDouble() : 0,
      currentCashBurnMonthlyM: j['burn'] is num ? (j['burn'] as num).toDouble() : 0,
      currentContentRoi: j['roi'] is num ? (j['roi'] as num).toDouble() : 1.0,
      globalMarketShare: j['sh'] is num ? (j['sh'] as num).toDouble() : 0,
      pendingSubscribersBoostM: j['boost'] is num ? (j['boost'] as num).toDouble() : 0,
      catalogFreshness: SimMath.clamp(j['fresh'] is num ? (j['fresh'] as num).toDouble() : 0.65, 0.0, 1.0),
      lastDailyWatchHoursM: j['dwh'] is num ? (j['dwh'] as num).toDouble() : 0.0,
      dailyWatchHoursCapacityM: j['dwhCap'] is num ? (j['dwhCap'] as num).toDouble() : 0.0,
      lastMajorPremiereDay: j['lmp'] is num ? (j['lmp'] as num).toInt() : 0,
      plans: plansRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => SubscriptionPlan.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      territories: terrRaw.map((k, v) => MapEntry(
            k.toString(),
            OttTerritoryState.fromJson((v as Map<dynamic, dynamic>)
                .map((rk, rv) => MapEntry(rk.toString(), rv))),
          )),
      monthlyHistory: histRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => OttMonthlySnapshot.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      latestExplanations: j['exp'] is List ? (j['exp'] as List).whereType<String>().toList() : const [],
      subscriberCohorts: j['coh'] is Map
          ? OttSubscriberCohorts.fromJson((j['coh'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : OttSubscriberCohorts(),
    );
  }
}
