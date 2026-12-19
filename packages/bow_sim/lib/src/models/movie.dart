/// Movie production, marketing campaign, theatrical exhibition, and box-office
/// tracking models. Every creative choice, crew role, daily screen count, and
/// revenue split (Gross vs Studio Rental vs Profit) is tracked explicitly.
library;

import '../core/math_utils.dart';
import 'enums.dart';
import 'v52_models.dart';

class MarketingMetrics {
  MarketingMetrics({
    this.spendM = 0.0,
    this.reach = 0.0, // 0..1
    this.awareness = 0.0, // 0..1
    this.interest = 0.0, // 0..1
    this.sentiment = 0.55, // 0..1
    this.trailerPerformance = 0.0, // 0..100
    this.advanceBookingsM = 0.0, // $M pre-sold tickets
    Map<String, int>? actionCounts,
  }) : actionCounts = Map.of(actionCounts ?? const {});

  double spendM;
  double reach;
  double awareness;
  double interest;
  double sentiment;
  double trailerPerformance;
  double advanceBookingsM;
  final Map<String, int> actionCounts;

  Map<String, dynamic> toJson() => {
        'spend': spendM,
        'reach': reach,
        'aware': awareness,
        'int': interest,
        'sent': sentiment,
        'trl': trailerPerformance,
        'adv': advanceBookingsM,
        'acts': actionCounts,
      };

  factory MarketingMetrics.fromJson(Map<String, dynamic> j) {
    final actsRaw = j['acts'] is Map ? j['acts'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return MarketingMetrics(
      spendM: j['spend'] is num ? (j['spend'] as num).toDouble() : 0,
      reach: SimMath.clamp(j['reach'] is num ? (j['reach'] as num).toDouble() : 0, 0, 1),
      awareness: SimMath.clamp(j['aware'] is num ? (j['aware'] as num).toDouble() : 0, 0, 1),
      interest: SimMath.clamp(j['int'] is num ? (j['int'] as num).toDouble() : 0, 0, 1),
      sentiment: SimMath.clamp(j['sent'] is num ? (j['sent'] as num).toDouble() : 0.55, 0, 1),
      trailerPerformance: SimMath.clamp(j['trl'] is num ? (j['trl'] as num).toDouble() : 0, 0, 100),
      advanceBookingsM: j['adv'] is num ? (j['adv'] as num).toDouble() : 0,
      actionCounts: actsRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toInt() : 0)),
    );
  }
}

class PostProductionState {
  PostProductionState({
    this.editingEffort = 0.7,
    this.musicEffort = 0.7,
    this.soundDesignEffort = 0.7,
    this.colorGradingEffort = 0.7,
    this.vfxEffort = 0.6,
    this.dubbingLanguages = const ['English'],
    this.subtitleCount = 3,
    this.testScreened = false,
    this.testScore = 0.0,
    this.directorsCutReady = false,
    this.alternateCutSelected = 'theatrical', // theatrical, directors, extended
    this.finalDelivered = false,
  });

  double editingEffort; // 0..1.3
  double musicEffort;
  double soundDesignEffort;
  double colorGradingEffort;
  double vfxEffort;
  List<String> dubbingLanguages;
  int subtitleCount;
  bool testScreened;
  double testScore;
  bool directorsCutReady;
  String alternateCutSelected;
  bool finalDelivered;

  Map<String, dynamic> toJson() => {
        'ed': editingEffort,
        'mu': musicEffort,
        'sd': soundDesignEffort,
        'cg': colorGradingEffort,
        'vfx': vfxEffort,
        'dub': dubbingLanguages,
        'sub': subtitleCount,
        'ts': testScreened,
        'tsc': testScore,
        'dc': directorsCutReady,
        'cut': alternateCutSelected,
        'fin': finalDelivered,
      };

  factory PostProductionState.fromJson(Map<String, dynamic> j) =>
      PostProductionState(
        editingEffort: j['ed'] is num ? (j['ed'] as num).toDouble() : 0.7,
        musicEffort: j['mu'] is num ? (j['mu'] as num).toDouble() : 0.7,
        soundDesignEffort: j['sd'] is num ? (j['sd'] as num).toDouble() : 0.7,
        colorGradingEffort: j['cg'] is num ? (j['cg'] as num).toDouble() : 0.7,
        vfxEffort: j['vfx'] is num ? (j['vfx'] as num).toDouble() : 0.6,
        dubbingLanguages: j['dub'] is List
            ? (j['dub'] as List).whereType<String>().toList()
            : const ['English'],
        subtitleCount: j['sub'] is num ? (j['sub'] as num).toInt() : 3,
        testScreened: j['ts'] == true,
        testScore: j['tsc'] is num ? (j['tsc'] as num).toDouble() : 0,
        directorsCutReady: j['dc'] == true,
        alternateCutSelected: j['cut'] is String ? j['cut'] as String : 'theatrical',
        finalDelivered: j['fin'] == true,
      );
}

class MarketBoxOfficeRun {
  MarketBoxOfficeRun({
    required this.marketId,
    required this.screens,
    required this.plfScreens,
    required this.ticketPrice,
    required this.studioShare,
    this.daysOut = 0,
    this.openingDayGrossM = 0.0,
    this.openingWeekendGrossM = 0.0,
    this.lastWeekendGrossM = 0.0,
    this.currentWeekendAccumM = 0.0,
    this.totalGrossM = 0.0,
    this.studioRevenueM = 0.0,
    this.exhibitionIncomeM = 0.0,
    this.avgOccupancy = 0.0,
    this.lastDayGrossM = 0.0,
    this.lastDayDropPct = 0.0,
    this.presoldOff = false,
    this.active = true,
    this.lastCohortMult = 1.0,
    this.lastCohortRefreshDay = -1,
    this.lastWatchTheaterPct = 0.45,
    this.lastWaitStreamingPct = 0.25,
    this.lastBuyPvodPct = 0.08,
  });

  final String marketId;
  int screens;
  int plfScreens;
  double ticketPrice;
  double studioShare; // 0..0.75
  int daysOut;
  double openingDayGrossM;
  double openingWeekendGrossM;
  double lastWeekendGrossM;
  double currentWeekendAccumM;
  double totalGrossM;
  double studioRevenueM;
  double exhibitionIncomeM;
  double avgOccupancy;
  double lastDayGrossM;
  double lastDayDropPct;
  bool presoldOff; // true if buyer kept theatrical rentals via MG/presale
  bool active;
  double lastCohortMult;
  int lastCohortRefreshDay;
  double lastWatchTheaterPct;
  double lastWaitStreamingPct;
  double lastBuyPvodPct;

  double get perScreenAvgUsd =>
      screens > 0 ? SimMath.round2(lastDayGrossM * 1000000.0 / screens) : 0.0;

  Map<String, dynamic> toJson() => {
        'm': marketId,
        'sc': screens,
        'plf': plfScreens,
        'px': ticketPrice,
        'sh': studioShare,
        'd': daysOut,
        'od': openingDayGrossM,
        'ow': openingWeekendGrossM,
        'lw': lastWeekendGrossM,
        'cw': currentWeekendAccumM,
        'tot': totalGrossM,
        'sr': studioRevenueM,
        'ex': exhibitionIncomeM,
        'occ': avgOccupancy,
        'lg': lastDayGrossM,
        'drop': lastDayDropPct,
        'pre': presoldOff,
        'act': active,
        'lcm': lastCohortMult,
        'lcd': lastCohortRefreshDay,
        'lwt': lastWatchTheaterPct,
        'lws': lastWaitStreamingPct,
        'lwp': lastBuyPvodPct,
      };

  factory MarketBoxOfficeRun.fromJson(Map<String, dynamic> j) =>
      MarketBoxOfficeRun(
        marketId: j['m'] is String ? j['m'] as String : 'us_ca',
        screens: SimMath.clampInt(j['sc'] is num ? (j['sc'] as num).toInt() : 0, 0, 120000),
        plfScreens: SimMath.clampInt(j['plf'] is num ? (j['plf'] as num).toInt() : 0, 0, 10000),
        ticketPrice: j['px'] is num ? (j['px'] as num).toDouble() : 10.0,
        studioShare: SimMath.clamp(j['sh'] is num ? (j['sh'] as num).toDouble() : 0.5, 0.0, 0.8),
        daysOut: j['d'] is num ? (j['d'] as num).toInt() : 0,
        openingDayGrossM: j['od'] is num ? (j['od'] as num).toDouble() : 0,
        openingWeekendGrossM: j['ow'] is num ? (j['ow'] as num).toDouble() : 0,
        lastWeekendGrossM: j['lw'] is num ? (j['lw'] as num).toDouble() : 0,
        currentWeekendAccumM: j['cw'] is num ? (j['cw'] as num).toDouble() : 0,
        totalGrossM: j['tot'] is num ? (j['tot'] as num).toDouble() : 0,
        studioRevenueM: j['sr'] is num ? (j['sr'] as num).toDouble() : 0,
        exhibitionIncomeM: j['ex'] is num ? (j['ex'] as num).toDouble() : 0,
        avgOccupancy: SimMath.clamp(j['occ'] is num ? (j['occ'] as num).toDouble() : 0, 0, 1),
        lastDayGrossM: j['lg'] is num ? (j['lg'] as num).toDouble() : 0,
        lastDayDropPct: j['drop'] is num ? (j['drop'] as num).toDouble() : 0,
        presoldOff: j['pre'] == true,
        active: j['act'] != false,
        lastCohortMult: SimMath.clamp(j['lcm'] is num ? (j['lcm'] as num).toDouble() : 1.0, 0.45, 1.55),
        lastCohortRefreshDay: j['lcd'] is num ? (j['lcd'] as num).toInt() : -1,
        lastWatchTheaterPct: SimMath.clamp(j['lwt'] is num ? (j['lwt'] as num).toDouble() : 0.45, 0.0, 1.0),
        lastWaitStreamingPct: SimMath.clamp(j['lws'] is num ? (j['lws'] as num).toDouble() : 0.25, 0.0, 1.0),
        lastBuyPvodPct: SimMath.clamp(j['lwp'] is num ? (j['lwp'] as num).toDouble() : 0.08, 0.0, 1.0),
      );
}

class CriticReview {
  const CriticReview({
    required this.criticName,
    required this.outlet,
    required this.score,
    required this.verdict,
  });

  final String criticName;
  final String outlet;
  final int score; // 0..100
  final String verdict;

  bool get fresh => score >= 60;

  Map<String, dynamic> toJson() => {'n': criticName, 'o': outlet, 's': score, 'v': verdict};

  factory CriticReview.fromJson(Map<String, dynamic> j) => CriticReview(
        criticName: j['n'] is String ? j['n'] as String : '',
        outlet: j['o'] is String ? j['o'] as String : '',
        score: SimMath.clampInt(j['s'] is num ? (j['s'] as num).toInt() : 50, 0, 100),
        verdict: j['v'] is String ? j['v'] as String : '',
      );
}

class DailyGrossPoint {
  const DailyGrossPoint({
    required this.dayIndex,
    required this.grossM,
    required this.screens,
    required this.occupancy,
  });

  final int dayIndex;
  final double grossM;
  final int screens;
  final double occupancy;

  Map<String, dynamic> toJson() => {'d': dayIndex, 'g': grossM, 's': screens, 'o': occupancy};

  factory DailyGrossPoint.fromJson(Map<String, dynamic> j) => DailyGrossPoint(
        dayIndex: j['d'] is num ? (j['d'] as num).toInt() : 0,
        grossM: j['g'] is num ? (j['g'] as num).toDouble() : 0,
        screens: j['s'] is num ? (j['s'] as num).toInt() : 0,
        occupancy: j['o'] is num ? (j['o'] as num).toDouble() : 0,
      );
}

class MovieEntity {
  MovieEntity({
    required this.id,
    required this.ownerCompanyId,
    required this.title,
    required this.genreId,
    this.subgenre = '',
    this.themeId = '',
    this.logline = '',
    this.language = 'English',
    this.homeMarketId = 'us_ca',
    this.ageRating = 'PG-13',
    this.targetAudience = 'four_quadrant', // four_quadrant, young_adult, family, adult_prestige, regional
    this.storyStructure = 'three_act', // three_act, ensemble, nonlinear, anthology
    this.originSource = OriginSourceType.originalStory,
    required this.scale,
    this.phase = ProductionPhase.development,
    this.scriptQuality = 60.0,
    this.budgetM = 20.0,
    this.budgetBaselineM = 20.0,
    this.devCostM = 2.0,
    this.spentM = 0.0,
    this.preWeeks = 4,
    this.shootWeeks = 8,
    this.postWeeks = 8,
    this.phaseDaysElapsed = 0,
    this.locationId = 'la_backlot',
    this.cameraFormatId = 'digital_4k',
    this.productionMethod = 'practical_hybrid', // practical, cgi_heavy, virtual_stage, practical_hybrid
    this.insured = false,
    this.taxIncentiveAccruedM = 0.0,
    this.delaysDays = 0,
    this.overrunM = 0.0,
    this.reshootDone = false,
    this.creativeConflictPenalty = 0.0,
    this.franchiseId = 0,
    this.parentContentId = 0,
    Map<String, int>? crewIds,
    List<int>? leadCastIds,
    List<int>? supportingCastIds,
    this.releaseStrategy = ReleaseStrategy.theatricalExclusive,
    this.theatricalWindowDays = 45,
    this.plannedReleaseDay = 0,
    this.actualReleaseDay = 0,
    this.releaseYear = 0,
    this.targetMarkets = const ['us_ca', 'uk', 'europe', 'india', 'latam'],
    this.presalesReceivedM = 0.0,
    this.minimumGuaranteeM = 0.0,
    this.coProdShare = 0.0,
    this.plfEnabled = false,
    this.qualityOverall = 0.0,
    this.criticScore = 0.0,
    this.audienceScore = 0.0,
    this.wordOfMouth = 0.5, // 0..1
    this.inTheaters = false,
    this.theatricalClosedDay = 0,
    this.pvodWindowStartDay = 0,
    this.pvodRevenueM = 0.0,
    this.pay1Paid = false,
    this.pay2Paid = false,
    this.physicalReleased = false,
    this.physicalRevenueM = 0.0,
    this.syndicationRevenueM = 0.0,
    this.directOttPlatformId = 0,
    this.directOttRevenueM = 0.0,
    this.directOttSubsAddedM = 0.0,
    this.studioRentalsTotalM = 0.0,
    this.ancillaryRevenueTotalM = 0.0,
    this.distributorEarningsM = 0.0,
    this.exhibitionIncomeM = 0.0,
    this.domesticGrossM = 0.0,
    this.intlGrossM = 0.0,
    this.openingDayGrossM = 0.0,
    this.openingWeekendGrossM = 0.0,
    this.lastWeekendDropPct = 0.0,
    this.awardsCampaignActive = false,
    this.awardsWinsCount = 0,
    this.festivalPremieredId = '',
    this.profitParticipationPaidM = 0.0,
    this.artworkSeed = 0,
    Map<int, double>? profitShareByTalentId,
    List<int>? contractIds,
    MarketingMetrics? marketing,
    PostProductionState? postProduction,
    Map<String, MarketBoxOfficeRun>? marketRuns,
    List<DailyGrossPoint>? dailyHistory,
    List<CriticReview>? reviews,
    List<TrailerPerformance>? trailerHistory,
  })  : crewIds = Map.of(crewIds ?? const {}),
        leadCastIds = List.of(leadCastIds ?? const []),
        supportingCastIds = List.of(supportingCastIds ?? const []),
        marketing = marketing ?? MarketingMetrics(),
        postProduction = postProduction ?? PostProductionState(),
        marketRuns = Map.of(marketRuns ?? const {}),
        dailyHistory = List.of(dailyHistory ?? const []),
        reviews = List.of(reviews ?? const []),
        trailerHistory = List.of(trailerHistory ?? const []),
        profitShareByTalentId = Map.of(profitShareByTalentId ?? const {}),
        contractIds = List.of(contractIds ?? const []);

  final int id;
  String ownerCompanyId;
  String title;
  String genreId;
  String subgenre;
  String themeId;
  String logline;
  String language;
  String homeMarketId;
  String ageRating;
  String targetAudience;
  String storyStructure;
  OriginSourceType originSource;
  MovieScale scale;
  ProductionPhase phase;

  double scriptQuality;
  double budgetM;
  double budgetBaselineM;
  double devCostM;
  double spentM;
  int preWeeks;
  int shootWeeks;
  int postWeeks;
  int phaseDaysElapsed;
  String locationId;
  String cameraFormatId;
  String productionMethod;
  bool insured;
  double taxIncentiveAccruedM;
  int delaysDays;
  double overrunM;
  bool reshootDone;
  double creativeConflictPenalty;
  int franchiseId;
  int parentContentId;

  /// Key = role id ('director','writer','producer','cinematographer','editor',
  /// 'composer','production_designer','vfx_supervisor','stunt_team'), value = talentId.
  final Map<String, int> crewIds;
  final List<int> leadCastIds;
  final List<int> supportingCastIds;

  ReleaseStrategy releaseStrategy;
  int theatricalWindowDays; // e.g., 0, 17, 30, 45, 60, 90
  int plannedReleaseDay;
  int actualReleaseDay;
  int releaseYear;
  List<String> targetMarkets;
  double presalesReceivedM;
  double minimumGuaranteeM;
  double coProdShare; // fraction of net rentals kept by co-producer
  bool plfEnabled;

  double qualityOverall;
  double criticScore;
  double audienceScore;
  double wordOfMouth;

  bool inTheaters;
  int theatricalClosedDay;
  int pvodWindowStartDay;
  double pvodRevenueM;
  bool pay1Paid;
  bool pay2Paid;
  bool physicalReleased;
  double physicalRevenueM;
  double syndicationRevenueM;
  int directOttPlatformId;
  double directOttRevenueM;
  double directOttSubsAddedM;

  // Accounting distinction: Gross BO != Studio Revenue != Profit!
  double studioRentalsTotalM;
  double ancillaryRevenueTotalM;
  double distributorEarningsM;
  double exhibitionIncomeM;
  double domesticGrossM;
  double intlGrossM;
  double openingDayGrossM;
  double openingWeekendGrossM;
  double lastWeekendDropPct;
  double profitParticipationPaidM;
  int artworkSeed;
  final Map<int, double> profitShareByTalentId;
  final List<int> contractIds;

  bool awardsCampaignActive;
  int awardsWinsCount;
  String festivalPremieredId;

  final MarketingMetrics marketing;
  final PostProductionState postProduction;
  final Map<String, MarketBoxOfficeRun> marketRuns;
  final List<DailyGrossPoint> dailyHistory;
  final List<CriticReview> reviews;
  final List<TrailerPerformance> trailerHistory;

  double get worldwideGrossM => SimMath.round2(domesticGrossM + intlGrossM);
  /// Capitalized production cost basis EXCLUDING already-expensed marketing.
  double get productionCostBasisM => SimMath.round2((devCostM + spentM - taxIncentiveAccruedM).clamp(0.0, 5000.0));
  double get totalCostM => SimMath.round2(devCostM + spentM + marketing.spendM - taxIncentiveAccruedM);
  double get totalStudioIncomeM {
    final rentalsPlusMg = studioRentalsTotalM > minimumGuaranteeM
        ? studioRentalsTotalM
        : minimumGuaranteeM;
    return SimMath.round2(
      rentalsPlusMg + presalesReceivedM + ancillaryRevenueTotalM + directOttRevenueM,
    );
  }
  double get netProfitM => SimMath.round2(totalStudioIncomeM - totalCostM - profitParticipationPaidM);

  int get totalActiveScreens =>
      marketRuns.values.where((r) => r.active).fold(0, (s, r) => s + r.screens);

  double get currentAvgOccupancy {
    final active = marketRuns.values.where((r) => r.active && r.screens > 0).toList();
    if (active.isEmpty) return 0.0;
    return active.fold(0.0, (s, r) => s + r.avgOccupancy) / active.length;
  }

  List<int> get allAttachedTalentIds => [
        ...crewIds.values.where((id) => id > 0),
        ...leadCastIds,
        ...supportingCastIds,
      ].toSet().toList();

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        't': title,
        'g': genreId,
        'sg': subgenre,
        'th': themeId,
        'log': logline,
        'lang': language,
        'hm': homeMarketId,
        'rat': ageRating,
        'audT': targetAudience,
        'str': storyStructure,
        'src': originSource.id,
        'sc': scale.id,
        'ph': phase.id,
        'sq': scriptQuality,
        'bud': budgetM,
        'bud0': budgetBaselineM,
        'dev': devCostM,
        'sp': spentM,
        'preW': preWeeks,
        'shW': shootWeeks,
        'poW': postWeeks,
        'phD': phaseDaysElapsed,
        'loc': locationId,
        'cam': cameraFormatId,
        'pm': productionMethod,
        'ins': insured,
        'tax': taxIncentiveAccruedM,
        'del': delaysDays,
        'ovr': overrunM,
        'res': reshootDone,
        'cc': creativeConflictPenalty,
        'fr': franchiseId,
        'par': parentContentId,
        'crew': crewIds,
        'lead': leadCastIds,
        'supp': supportingCastIds,
        'rs': releaseStrategy.id,
        'win': theatricalWindowDays,
        'pDay': plannedReleaseDay,
        'aDay': actualReleaseDay,
        'rY': releaseYear,
        'tm': targetMarkets,
        'pre': presalesReceivedM,
        'mg': minimumGuaranteeM,
        'cop': coProdShare,
        'plf': plfEnabled,
        'q': qualityOverall,
        'cr': criticScore,
        'au': audienceScore,
        'wom': wordOfMouth,
        'inT': inTheaters,
        'tClose': theatricalClosedDay,
        'pvodS': pvodWindowStartDay,
        'pvodR': pvodRevenueM,
        'p1': pay1Paid,
        'p2': pay2Paid,
        'phys': physicalReleased,
        'physR': physicalRevenueM,
        'synR': syndicationRevenueM,
        'dOttId': directOttPlatformId,
        'dOttR': directOttRevenueM,
        'dOttS': directOttSubsAddedM,
        'sr': studioRentalsTotalM,
        'anc': ancillaryRevenueTotalM,
        'distE': distributorEarningsM,
        'exh': exhibitionIncomeM,
        'dom': domesticGrossM,
        'intl': intlGrossM,
        'od': openingDayGrossM,
        'ow': openingWeekendGrossM,
        'lwd': lastWeekendDropPct,
        'pp': profitParticipationPaidM,
        'awS': artworkSeed,
        'psMap': profitShareByTalentId.map((k, v) => MapEntry('$k', v)),
        'tCids': contractIds,
        'awC': awardsCampaignActive,
        'awW': awardsWinsCount,
        'fest': festivalPremieredId,
        'mkt': marketing.toJson(),
        'post': postProduction.toJson(),
        'runs': marketRuns.map((k, v) => MapEntry(k, v.toJson())),
        'dh': dailyHistory.map((e) => e.toJson()).toList(),
        'rev': reviews.map((e) => e.toJson()).toList(),
        'trlH': trailerHistory.map((e) => e.toJson()).toList(),
      };

  factory MovieEntity.fromJson(Map<String, dynamic> j) {
    final crewRaw = j['crew'] is Map ? j['crew'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final runsRaw = j['runs'] is Map ? j['runs'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final dhRaw = j['dh'] is List ? j['dh'] as List<dynamic> : const <dynamic>[];
    final revRaw = j['rev'] is List ? j['rev'] as List<dynamic> : const <dynamic>[];
    final trlRaw = j['trlH'] is List ? j['trlH'] as List<dynamic> : const <dynamic>[];
    return MovieEntity(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
      title: j['t'] is String ? j['t'] as String : 'Untitled',
      genreId: j['g'] is String ? j['g'] as String : 'drama',
      subgenre: j['sg'] is String ? j['sg'] as String : '',
      themeId: j['th'] is String ? j['th'] as String : '',
      logline: j['log'] is String ? j['log'] as String : '',
      language: j['lang'] is String ? j['lang'] as String : 'English',
      homeMarketId: j['hm'] is String ? j['hm'] as String : 'us_ca',
      ageRating: j['rat'] is String ? j['rat'] as String : 'PG-13',
      targetAudience: j['audT'] is String ? j['audT'] as String : 'four_quadrant',
      storyStructure: j['str'] is String ? j['str'] as String : 'three_act',
      originSource: OriginSourceType.fromId(j['src'] is String ? j['src'] as String : 'original'),
      scale: MovieScale.fromId(j['sc'] is String ? j['sc'] as String : 'mid'),
      phase: ProductionPhase.fromId(j['ph'] is String ? j['ph'] as String : 'development'),
      scriptQuality: j['sq'] is num ? (j['sq'] as num).toDouble() : 60,
      budgetM: j['bud'] is num ? (j['bud'] as num).toDouble() : 20,
      budgetBaselineM: j['bud0'] is num ? (j['bud0'] as num).toDouble() : 20,
      devCostM: j['dev'] is num ? (j['dev'] as num).toDouble() : 0,
      spentM: j['sp'] is num ? (j['sp'] as num).toDouble() : 0,
      preWeeks: j['preW'] is num ? (j['preW'] as num).toInt() : 4,
      shootWeeks: j['shW'] is num ? (j['shW'] as num).toInt() : 8,
      postWeeks: j['poW'] is num ? (j['poW'] as num).toInt() : 8,
      phaseDaysElapsed: j['phD'] is num ? (j['phD'] as num).toInt() : 0,
      locationId: j['loc'] is String ? j['loc'] as String : 'la_backlot',
      cameraFormatId: j['cam'] is String ? j['cam'] as String : 'digital_4k',
      productionMethod: j['pm'] is String ? j['pm'] as String : 'practical_hybrid',
      insured: j['ins'] == true,
      taxIncentiveAccruedM: j['tax'] is num ? (j['tax'] as num).toDouble() : 0,
      delaysDays: j['del'] is num ? (j['del'] as num).toInt() : 0,
      overrunM: j['ovr'] is num ? (j['ovr'] as num).toDouble() : 0,
      reshootDone: j['res'] == true,
      creativeConflictPenalty: j['cc'] is num ? (j['cc'] as num).toDouble() : 0,
      franchiseId: j['fr'] is num ? (j['fr'] as num).toInt() : 0,
      parentContentId: j['par'] is num ? (j['par'] as num).toInt() : 0,
      crewIds: crewRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toInt() : 0)),
      leadCastIds: j['lead'] is List ? (j['lead'] as List).whereType<num>().map((e) => e.toInt()).toList() : const [],
      supportingCastIds: j['supp'] is List ? (j['supp'] as List).whereType<num>().map((e) => e.toInt()).toList() : const [],
      releaseStrategy: ReleaseStrategy.fromId(j['rs'] is String ? j['rs'] as String : 'theatrical_exclusive'),
      theatricalWindowDays: j['win'] is num ? (j['win'] as num).toInt() : 45,
      plannedReleaseDay: j['pDay'] is num ? (j['pDay'] as num).toInt() : 0,
      actualReleaseDay: j['aDay'] is num ? (j['aDay'] as num).toInt() : 0,
      releaseYear: j['rY'] is num ? (j['rY'] as num).toInt() : 0,
      targetMarkets: j['tm'] is List ? (j['tm'] as List).whereType<String>().toList() : const ['us_ca'],
      presalesReceivedM: j['pre'] is num ? (j['pre'] as num).toDouble() : 0,
      minimumGuaranteeM: j['mg'] is num ? (j['mg'] as num).toDouble() : 0,
      coProdShare: j['cop'] is num ? (j['cop'] as num).toDouble() : 0,
      plfEnabled: j['plf'] == true,
      qualityOverall: j['q'] is num ? (j['q'] as num).toDouble() : 0,
      criticScore: j['cr'] is num ? (j['cr'] as num).toDouble() : 0,
      audienceScore: j['au'] is num ? (j['au'] as num).toDouble() : 0,
      wordOfMouth: SimMath.clamp(j['wom'] is num ? (j['wom'] as num).toDouble() : 0.5, 0, 1),
      inTheaters: j['inT'] == true,
      theatricalClosedDay: j['tClose'] is num ? (j['tClose'] as num).toInt() : 0,
      pvodWindowStartDay: j['pvodS'] is num ? (j['pvodS'] as num).toInt() : 0,
      pvodRevenueM: j['pvodR'] is num ? (j['pvodR'] as num).toDouble() : 0,
      pay1Paid: j['p1'] == true,
      pay2Paid: j['p2'] == true,
      physicalReleased: j['phys'] == true,
      physicalRevenueM: j['physR'] is num ? (j['physR'] as num).toDouble() : 0,
      syndicationRevenueM: j['synR'] is num ? (j['synR'] as num).toDouble() : 0,
      directOttPlatformId: j['dOttId'] is num ? (j['dOttId'] as num).toInt() : 0,
      directOttRevenueM: j['dOttR'] is num ? (j['dOttR'] as num).toDouble() : 0,
      directOttSubsAddedM: j['dOttS'] is num ? (j['dOttS'] as num).toDouble() : 0,
      studioRentalsTotalM: j['sr'] is num ? (j['sr'] as num).toDouble() : 0,
      ancillaryRevenueTotalM: j['anc'] is num ? (j['anc'] as num).toDouble() : 0,
      distributorEarningsM: j['distE'] is num ? (j['distE'] as num).toDouble() : 0,
      exhibitionIncomeM: j['exh'] is num ? (j['exh'] as num).toDouble() : 0,
      domesticGrossM: j['dom'] is num ? (j['dom'] as num).toDouble() : 0,
      intlGrossM: j['intl'] is num ? (j['intl'] as num).toDouble() : 0,
      openingDayGrossM: j['od'] is num ? (j['od'] as num).toDouble() : 0,
      openingWeekendGrossM: j['ow'] is num ? (j['ow'] as num).toDouble() : 0,
      lastWeekendDropPct: j['lwd'] is num ? (j['lwd'] as num).toDouble() : 0,
      profitParticipationPaidM: j['pp'] is num ? (j['pp'] as num).toDouble() : 0,
      artworkSeed: j['awS'] is num ? (j['awS'] as num).toInt() : 0,
      profitShareByTalentId: j['psMap'] is Map
          ? ((j['psMap'] as Map<dynamic, dynamic>).map((k, v) => MapEntry(
                int.tryParse(k.toString()) ?? 0,
                v is num ? SimMath.clamp(v.toDouble(), 0.0, 0.25) : 0.0,
              ))
            ..remove(0))
          : const {},
      contractIds: j['tCids'] is List
          ? (j['tCids'] as List).whereType<num>().map((e) => e.toInt()).toList()
          : const [],
      awardsCampaignActive: j['awC'] == true,
      awardsWinsCount: j['awW'] is num ? (j['awW'] as num).toInt() : 0,
      festivalPremieredId: j['fest'] is String ? j['fest'] as String : '',
      marketing: j['mkt'] is Map
          ? MarketingMetrics.fromJson((j['mkt'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : MarketingMetrics(),
      postProduction: j['post'] is Map
          ? PostProductionState.fromJson((j['post'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : PostProductionState(),
      marketRuns: runsRaw.map((k, v) => MapEntry(
            k.toString(),
            MarketBoxOfficeRun.fromJson((v as Map<dynamic, dynamic>)
                .map((rk, rv) => MapEntry(rk.toString(), rv))),
          )),
      dailyHistory: dhRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => DailyGrossPoint.fromJson(
              m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      reviews: revRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => CriticReview.fromJson(
              m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      trailerHistory: trlRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => TrailerPerformance.fromJson(
              m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
    );
  }
}
