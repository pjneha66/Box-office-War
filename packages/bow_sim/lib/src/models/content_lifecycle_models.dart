/// Unified v51.1 Content Lifecycle & Rights-Aware Programming models.
///
/// Enforces the core rule: every OTT premiere must originate from a real
/// internal production, commissioned third-party production, licensed title,
/// purchased ownership, co-production, acquired catalog, or valid live/sports
/// broadcasting right — never from a standalone calendar shortcut.
library;

import '../core/math_utils.dart';

/// Exact 9 visual lifecycle stages surfaced across OTT & production views.
enum ContentLifecycleStage {
  inDevelopment('in_development', 'In development'),
  inProduction('in_production', 'In production'),
  awaitingDelivery('awaiting_delivery', 'Awaiting delivery'),
  rightsPending('rights_pending', 'Rights pending'),
  readyToPremiere('ready_to_premiere', 'Ready to premiere'),
  scheduled('scheduled', 'Scheduled'),
  streaming('streaming', 'Streaming'),
  expiringSoon('expiring_soon', 'Expiring soon'),
  expired('expired', 'Expired');

  const ContentLifecycleStage(this.id, this.label);
  final String id;
  final String label;

  static ContentLifecycleStage fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ContentLifecycleStage.inDevelopment,
      );
}

enum ProgrammingSourceType {
  movie('movie', 'Movie'),
  series('series', 'Series'),
  commission('commission', 'Commission'),
  licensed('licensed', 'Licensed Title'),
  liveEvent('live_event', 'Live / Sports Event');

  const ProgrammingSourceType(this.id, this.label);
  final String id;
  final String label;

  static ProgrammingSourceType fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ProgrammingSourceType.movie,
      );
}

enum DeliveryStatus {
  pending('pending', 'Pending'),
  inProduction('in_production', 'In Production'),
  awaitingDelivery('awaiting_delivery', 'Awaiting Delivery'),
  delivered('delivered', 'Delivered'),
  cancelled('cancelled', 'Cancelled');

  const DeliveryStatus(this.id, this.label);
  final String id;
  final String label;

  static DeliveryStatus fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => DeliveryStatus.pending,
      );
}

enum PremiereStatus {
  tentative('tentative', 'Tentative'),
  confirmed('confirmed', 'Confirmed'),
  postponed('postponed', 'Postponed'),
  cancelled('cancelled', 'Cancelled'),
  premiered('premiered', 'Premiered');

  const PremiereStatus(this.id, this.label);
  final String id;
  final String label;

  static PremiereStatus fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => PremiereStatus.tentative,
      );
}

class CommissionMilestone {
  CommissionMilestone({
    required this.index,
    required this.label,
    required this.pctOfBudget,
    required this.amountM,
    this.paid = false,
    this.paidDay = 0,
  });

  final int index;
  final String label;
  final double pctOfBudget;
  final double amountM;
  bool paid;
  int paidDay;

  Map<String, dynamic> toJson() => {
        'i': index,
        'l': label,
        'pct': pctOfBudget,
        'a': amountM,
        'p': paid,
        'pd': paidDay,
      };

  factory CommissionMilestone.fromJson(Map<String, dynamic> j) => CommissionMilestone(
        index: j['i'] is num ? (j['i'] as num).toInt() : 0,
        label: j['l'] is String ? j['l'] as String : 'Milestone',
        pctOfBudget: j['pct'] is num ? (j['pct'] as num).toDouble() : 0.0,
        amountM: j['a'] is num ? (j['a'] as num).toDouble() : 0.0,
        paid: j['p'] == true,
        paidDay: j['pd'] is num ? (j['pd'] as num).toInt() : 0,
      );
}

/// Real third-party commissioning contract: an indie production company
/// actually manufactures the linked `MovieEntity` or `SeriesEntity` via the
/// standard production engines, with milestone payouts, delays, and overruns.
class CommissionContract {
  CommissionContract({
    required this.id,
    required this.commissioningCompanyId,
    required this.commissioningPlatformId,
    required this.producerCompanyId,
    required this.contentKind, // 'movie' or 'series'
    required this.productionId, // real MovieEntity.id or SeriesEntity.id
    required this.title,
    required this.genreId,
    required this.language,
    required this.totalBudgetM,
    required this.deliveryDeadlineDay,
    this.creativeControl = 0.6,
    this.ownershipPct = 1.0,
    this.exclusive = true,
    List<String>? territories,
    List<CommissionMilestone>? milestones,
    this.performanceBonusM = 0.0,
    this.bonusQualityThreshold = 78.0,
    this.status = 'active', // active, delayed, delivered, cancelled
    this.createdDay = 1,
    this.deliveredDay = 0,
    this.contentTitleId = 0,
    this.licenseContractId = 0,
    this.overrunIncurredM = 0.0,
    this.bonusPaid = false,
    this.legacyCreditAppliedM = 0.0,
  })  : territories = List.of(territories ?? const ['ALL']),
        milestones = List.of(milestones ?? const []);

  final int id;
  final String commissioningCompanyId;
  final int commissioningPlatformId;
  final String producerCompanyId;
  final String contentKind;
  final int productionId;
  String title;
  final String genreId;
  final String language;
  final double totalBudgetM;
  int deliveryDeadlineDay;
  final double creativeControl; // 0..1
  final double ownershipPct; // 0..1
  final bool exclusive;
  final List<String> territories;
  final List<CommissionMilestone> milestones;
  final double performanceBonusM;
  final double bonusQualityThreshold;
  String status;
  final int createdDay;
  int deliveredDay;
  int contentTitleId;
  int licenseContractId;
  double overrunIncurredM;
  bool bonusPaid;
  double legacyCreditAppliedM;

  bool get isDelivered => status == 'delivered' && deliveredDay > 0;
  bool get isCancelled => status == 'cancelled';
  double get paidSoFarM => SimMath.round2(
      milestones.where((m) => m.paid).fold(0.0, (s, m) => s + m.amountM));

  Map<String, dynamic> toJson() => {
        'id': id,
        'cc': commissioningCompanyId,
        'cp': commissioningPlatformId,
        'pc': producerCompanyId,
        'k': contentKind,
        'pid': productionId,
        't': title,
        'g': genreId,
        'lang': language,
        'bud': totalBudgetM,
        'dl': deliveryDeadlineDay,
        'ctrl': creativeControl,
        'own': ownershipPct,
        'ex': exclusive,
        'terr': territories,
        'ms': milestones.map((m) => m.toJson()).toList(),
        'bon': performanceBonusM,
        'bqt': bonusQualityThreshold,
        'st': status,
        'cd': createdDay,
        'dd': deliveredDay,
        'tid': contentTitleId,
        'lid': licenseContractId,
        'ovr': overrunIncurredM,
        'bp': bonusPaid,
        'lcr': legacyCreditAppliedM,
      };

  factory CommissionContract.fromJson(Map<String, dynamic> j) {
    final msRaw = j['ms'] is List ? j['ms'] as List<dynamic> : const <dynamic>[];
    return CommissionContract(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      commissioningCompanyId: j['cc'] is String ? j['cc'] as String : '',
      commissioningPlatformId: j['cp'] is num ? (j['cp'] as num).toInt() : 0,
      producerCompanyId: j['pc'] is String ? j['pc'] as String : '',
      contentKind: j['k'] is String ? j['k'] as String : 'movie',
      productionId: j['pid'] is num ? (j['pid'] as num).toInt() : 0,
      title: j['t'] is String ? j['t'] as String : 'Commissioned Project',
      genreId: j['g'] is String ? j['g'] as String : 'drama',
      language: j['lang'] is String ? j['lang'] as String : 'English',
      totalBudgetM: j['bud'] is num ? (j['bud'] as num).toDouble() : 0,
      deliveryDeadlineDay: j['dl'] is num ? (j['dl'] as num).toInt() : 90,
      creativeControl: SimMath.clamp(j['ctrl'] is num ? (j['ctrl'] as num).toDouble() : 0.6, 0, 1),
      ownershipPct: SimMath.clamp(j['own'] is num ? (j['own'] as num).toDouble() : 1.0, 0, 1),
      exclusive: j['ex'] != false,
      territories: j['terr'] is List ? (j['terr'] as List).whereType<String>().toList() : const ['ALL'],
      milestones: msRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => CommissionMilestone.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      performanceBonusM: j['bon'] is num ? (j['bon'] as num).toDouble() : 0,
      bonusQualityThreshold: j['bqt'] is num ? (j['bqt'] as num).toDouble() : 78,
      status: j['st'] is String ? j['st'] as String : 'active',
      createdDay: j['cd'] is num ? (j['cd'] as num).toInt() : 1,
      deliveredDay: j['dd'] is num ? (j['dd'] as num).toInt() : 0,
      contentTitleId: j['tid'] is num ? (j['tid'] as num).toInt() : 0,
      licenseContractId: j['lid'] is num ? (j['lid'] as num).toInt() : 0,
      overrunIncurredM: j['ovr'] is num ? (j['ovr'] as num).toDouble() : 0,
      bonusPaid: j['bp'] == true,
      legacyCreditAppliedM: j['lcr'] is num ? (j['lcr'] as num).toDouble() : 0,
    );
  }
}

/// Valid live event or sports broadcasting rights contract.
class BroadcastEventRight {
  BroadcastEventRight({
    required this.id,
    required this.platformId,
    required this.ownerCompanyId,
    required this.title,
    required this.eventKind, // sports, concert, standup, awards
    required this.genreId,
    required this.contractStartDay,
    required this.eventDay,
    required this.expiryDay,
    required this.rightsFeeM,
    required this.ppvPriceUsd,
    this.exclusive = true,
    List<String>? territories,
    this.contentTitleId = 0,
    this.licenseContractId = 0,
    this.aired = false,
    this.ppvRevenueM = 0.0,
    this.viewersM = 0.0,
    this.watchHoursM = 0.0,
  }) : territories = List.of(territories ?? const ['ALL']);

  final int id;
  final int platformId;
  final String ownerCompanyId;
  final String title;
  final String eventKind;
  final String genreId;
  final int contractStartDay;
  final int eventDay;
  final int expiryDay;
  final double rightsFeeM;
  final double ppvPriceUsd;
  final bool exclusive;
  final List<String> territories;
  int contentTitleId;
  int licenseContractId;
  bool aired;
  double ppvRevenueM;
  double viewersM;
  double watchHoursM;

  Map<String, dynamic> toJson() => {
        'id': id,
        'p': platformId,
        'own': ownerCompanyId,
        't': title,
        'k': eventKind,
        'g': genreId,
        'sd': contractStartDay,
        'ed': eventDay,
        'ex': expiryDay,
        'fee': rightsFeeM,
        'ppv': ppvPriceUsd,
        'excl': exclusive,
        'terr': territories,
        'tid': contentTitleId,
        'lid': licenseContractId,
        'air': aired,
        'rev': ppvRevenueM,
        'v': viewersM,
        'wh': watchHoursM,
      };

  factory BroadcastEventRight.fromJson(Map<String, dynamic> j) => BroadcastEventRight(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        platformId: j['p'] is num ? (j['p'] as num).toInt() : 0,
        ownerCompanyId: j['own'] is String ? j['own'] as String : '',
        title: j['t'] is String ? j['t'] as String : 'Broadcast Event',
        eventKind: j['k'] is String ? j['k'] as String : 'sports',
        genreId: j['g'] is String ? j['g'] as String : 'action',
        contractStartDay: j['sd'] is num ? (j['sd'] as num).toInt() : 1,
        eventDay: j['ed'] is num ? (j['ed'] as num).toInt() : 1,
        expiryDay: j['ex'] is num ? (j['ex'] as num).toInt() : 30,
        rightsFeeM: j['fee'] is num ? (j['fee'] as num).toDouble() : 0,
        ppvPriceUsd: j['ppv'] is num ? (j['ppv'] as num).toDouble() : 14.99,
        exclusive: j['excl'] != false,
        territories: j['terr'] is List ? (j['terr'] as List).whereType<String>().toList() : const ['ALL'],
        contentTitleId: j['tid'] is num ? (j['tid'] as num).toInt() : 0,
        licenseContractId: j['lid'] is num ? (j['lid'] as num).toInt() : 0,
        aired: j['air'] == true,
        ppvRevenueM: j['rev'] is num ? (j['rev'] as num).toDouble() : 0,
        viewersM: j['v'] is num ? (j['v'] as num).toDouble() : 0,
        watchHoursM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0,
      );
}

/// First-look agreement between a streaming platform and a production studio.
class FirstLookDeal {
  FirstLookDeal({
    required this.id,
    required this.studioCompanyId,
    required this.platformId,
    required this.annualRetainerM,
    required this.expiryDay,
    this.active = true,
  });

  final int id;
  final String studioCompanyId;
  final int platformId;
  final double annualRetainerM;
  final int expiryDay;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'st': studioCompanyId,
        'p': platformId,
        'r': annualRetainerM,
        'exp': expiryDay,
        'act': active,
      };

  factory FirstLookDeal.fromJson(Map<String, dynamic> j) => FirstLookDeal(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        studioCompanyId: j['st'] is String ? j['st'] as String : '',
        platformId: j['p'] is num ? (j['p'] as num).toInt() : 0,
        annualRetainerM: j['r'] is num ? (j['r'] as num).toDouble() : 2.0,
        expiryDay: j['exp'] is num ? (j['exp'] as num).toInt() : 365,
        active: j['act'] != false,
      );
}

/// Result of the 9-point Premiere Validation gate.
class PremiereValidationResult {
  const PremiereValidationResult({
    required this.ok,
    required this.blockers,
    required this.recommendedAction, // proceed, postpone, cancel
  });

  final bool ok;
  final List<String> blockers;
  final String recommendedAction;

  String get reasonSummary => blockers.join(' · ');
}

/// Output of the genuine audience-driven premiere impact calculation.
class PremiereImpactResult {
  const PremiereImpactResult({
    required this.estimatedNewSubsM,
    required this.anticipationScore,
    required this.competitionPenalty,
    required this.isBreakout,
    required this.isFlop,
    required this.explanation,
  });

  final double estimatedNewSubsM;
  final double anticipationScore;
  final double competitionPenalty;
  final bool isBreakout;
  final bool isFlop;
  final String explanation;
}

/// Breakdown of platform content freshness (ignoring unfinished projects!).
class FreshnessBreakdown {
  const FreshnessBreakdown({
    required this.score,
    required this.daysSinceLastPremiere,
    required this.newMovies45d,
    required this.newEpisodes30d,
    required this.expiringHits30d,
    required this.genreDiversityCount,
    required this.fatiguePenalty,
    required this.summary,
  });

  final double score; // 0.12..1.0
  final int daysSinceLastPremiere;
  final int newMovies45d;
  final int newEpisodes30d;
  final int expiringHits30d;
  final int genreDiversityCount;
  final double fatiguePenalty;
  final String summary;
}

/// Individual released title performance report separating ACTUAL accounting
/// items from ESTIMATED (non-additive) subscription attribution.
class TitlePerformanceReport {
  const TitlePerformanceReport({
    required this.titleId,
    required this.title,
    required this.contentTypeLabel,
    // Actual accounting
    required this.productionOrAcqCostM,
    required this.marketingSpendM,
    required this.marketingWasteM,
    required this.licensingIncomeM,
    required this.amortizedCostM,
    required this.directAdContributionM,
    // Engagement
    required this.uniqueViewersM,
    required this.firstDayViewersM,
    required this.firstWeekViewersM,
    required this.totalWatchHoursM,
    required this.completionRate,
    required this.repeatViewsM,
    required this.episodeDropOffPct,
    required this.regionalPopularity,
    // Non-additive attribution estimates
    required this.estimatedSubsAcquiredM,
    required this.estimatedSubsRetainedM,
    required this.estimatedSubRevenueAttributionM,
    required this.estimatedRoiPct,
    required this.attributionDisclaimer,
    // Renewal advice (series)
    required this.renewalRecommendation, // '', 'renew', 'watch', 'cancel', 'spinoff'
    required this.renewalReason,
  });

  final int titleId;
  final String title;
  final String contentTypeLabel;
  final double productionOrAcqCostM;
  final double marketingSpendM;
  final double marketingWasteM;
  final double licensingIncomeM;
  final double amortizedCostM;
  final double directAdContributionM;
  final double uniqueViewersM;
  final double firstDayViewersM;
  final double firstWeekViewersM;
  final double totalWatchHoursM;
  final double completionRate;
  final double repeatViewsM;
  final double episodeDropOffPct;
  final Map<String, double> regionalPopularity;
  final double estimatedSubsAcquiredM;
  final double estimatedSubsRetainedM;
  final double estimatedSubRevenueAttributionM;
  final double estimatedRoiPct;
  final String attributionDisclaimer;
  final String renewalRecommendation;
  final String renewalReason;
}

/// Snapshot of a platform's 12-month rights-aware Programming Calendar.
class CalendarHolidayOpportunity {
  const CalendarHolidayOpportunity({
    required this.dayIndex,
    required this.label,
    required this.demandBoost,
  });

  final int dayIndex;
  final String label;
  final double demandBoost;
}
