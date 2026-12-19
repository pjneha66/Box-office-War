/// Content ownership, OTT catalog titles, licensing contracts, exclusivity
/// conflict enforcement, and competitive rights auction models.
library;

import '../core/math_utils.dart';
import 'enums.dart';

class ContentTitle {
  ContentTitle({
    required this.id,
    required this.title,
    required this.contentType,
    required this.ownerCompanyId,
    required this.productionCompanyId,
    required this.releaseDay,
    required this.genreId,
    required this.language,
    required this.availableTerritories,
    required this.quality,
    required this.audienceDemand, // 0..100
    required this.catalogValueM,
    this.isOriginal = false,
    this.isCoProduction = false,
    this.sourceMovieId = 0,
    this.sourceSeriesId = 0,
    this.runtimeHours = 2.0,
    this.totalViewsM = 0.0,
    this.totalWatchHoursM = 0.0,
    this.completionRate = 0.65,
    this.dailyViewsM = 0.0,
    this.weeklyViewsM = 0.0,
    this.monthlyViewsM = 0.0,
    this.yearlyViewsM = 0.0,
    this.trendingScore = 0.0,
    this.everPremierePeakM = 0.0,
    // v51.1 watch-time, delivery & attribution metrics
    this.isDelivered = true,
    this.premiereExecuted = false,
    this.premiereDayActual = 0,
    this.uniqueViewersM = 0.0,
    this.firstDayViewersM = 0.0,
    this.firstWeekViewersM = 0.0,
    this.repeatViewsM = 0.0,
    this.episodeDropOffPct = 0.0,
    this.estimatedSubsAcquiredM = 0.0,
    this.estimatedSubsRetainedM = 0.0,
    this.estimatedAdContributionM = 0.0,
    this.estimatedSubRevAttributionM = 0.0,
    this.productionOrAcqCostM = 0.0,
    this.marketingSpendM = 0.0,
    this.marketingWasteM = 0.0,
    this.amortizedCostM = 0.0,
    this.licensingIncomeM = 0.0,
    this.sourceCommissionId = 0,
    this.sourceBroadcastEventId = 0,
    Map<String, double>? regionalPopularity,
  }) : regionalPopularity = Map.of(regionalPopularity ?? const {});

  final int id;
  String title;
  ContentType contentType;
  String ownerCompanyId;
  String productionCompanyId;
  int releaseDay;
  String genreId;
  String language;
  List<String> availableTerritories; // market IDs or ['ALL']
  double quality;
  double audienceDemand;
  double catalogValueM;
  bool isOriginal;
  bool isCoProduction;
  int sourceMovieId;
  int sourceSeriesId;
  double runtimeHours;
  double totalViewsM;
  double totalWatchHoursM;
  double completionRate;
  double dailyViewsM;
  double weeklyViewsM;
  double monthlyViewsM;
  double yearlyViewsM;
  double trendingScore;
  double everPremierePeakM;
  bool isDelivered;
  bool premiereExecuted;
  int premiereDayActual;
  double uniqueViewersM;
  double firstDayViewersM;
  double firstWeekViewersM;
  double repeatViewsM;
  double episodeDropOffPct;
  double estimatedSubsAcquiredM;
  double estimatedSubsRetainedM;
  double estimatedAdContributionM;
  double estimatedSubRevAttributionM;
  double productionOrAcqCostM;
  double marketingSpendM;
  double marketingWasteM;
  double amortizedCostM;
  double licensingIncomeM;
  int sourceCommissionId;
  int sourceBroadcastEventId;
  final Map<String, double> regionalPopularity;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        'ct': contentType.id,
        'own': ownerCompanyId,
        'prod': productionCompanyId,
        'rd': releaseDay,
        'g': genreId,
        'lang': language,
        'terr': availableTerritories,
        'q': quality,
        'dem': audienceDemand,
        'val': catalogValueM,
        'orig': isOriginal,
        'cop': isCoProduction,
        'mid': sourceMovieId,
        'sid': sourceSeriesId,
        'rt': runtimeHours,
        'tv': totalViewsM,
        'twh': totalWatchHoursM,
        'comp': completionRate,
        'dv': dailyViewsM,
        'wv': weeklyViewsM,
        'mv': monthlyViewsM,
        'yv': yearlyViewsM,
        'tr': trendingScore,
        'pk': everPremierePeakM,
        'dlv': isDelivered,
        'pex': premiereExecuted,
        'pda': premiereDayActual,
        'uv': uniqueViewersM,
        'd1v': firstDayViewersM,
        'w1v': firstWeekViewersM,
        'rpv': repeatViewsM,
        'edr': episodeDropOffPct,
        'esa': estimatedSubsAcquiredM,
        'esr': estimatedSubsRetainedM,
        'ead': estimatedAdContributionM,
        'esra': estimatedSubRevAttributionM,
        'pac': productionOrAcqCostM,
        'msp': marketingSpendM,
        'mws': marketingWasteM,
        'amc': amortizedCostM,
        'licI': licensingIncomeM,
        'scid': sourceCommissionId,
        'sbid': sourceBroadcastEventId,
        'rpop': regionalPopularity,
      };

  factory ContentTitle.fromJson(Map<String, dynamic> j) {
    final rpRaw = j['rpop'] is Map ? j['rpop'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return ContentTitle(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      title: j['t'] is String ? j['t'] as String : 'Untitled',
      contentType: ContentType.fromId(j['ct'] is String ? j['ct'] as String : 'movie'),
      ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
      productionCompanyId: j['prod'] is String ? j['prod'] as String : 'player',
      releaseDay: j['rd'] is num ? (j['rd'] as num).toInt() : 1,
      genreId: j['g'] is String ? j['g'] as String : 'drama',
      language: j['lang'] is String ? j['lang'] as String : 'English',
      availableTerritories: j['terr'] is List
          ? (j['terr'] as List).whereType<String>().toList()
          : const ['ALL'],
      quality: SimMath.clamp(j['q'] is num ? (j['q'] as num).toDouble() : 60, 0, 100),
      audienceDemand: SimMath.clamp(j['dem'] is num ? (j['dem'] as num).toDouble() : 40, 0, 100),
      catalogValueM: SimMath.clamp(j['val'] is num ? (j['val'] as num).toDouble() : 2.0, 0, 2000),
      isOriginal: j['orig'] == true,
      isCoProduction: j['cop'] == true,
      sourceMovieId: j['mid'] is num ? (j['mid'] as num).toInt() : 0,
      sourceSeriesId: j['sid'] is num ? (j['sid'] as num).toInt() : 0,
      runtimeHours: j['rt'] is num ? (j['rt'] as num).toDouble() : 2.0,
      totalViewsM: j['tv'] is num ? (j['tv'] as num).toDouble() : 0,
      totalWatchHoursM: j['twh'] is num ? (j['twh'] as num).toDouble() : 0,
      completionRate: SimMath.clamp(j['comp'] is num ? (j['comp'] as num).toDouble() : 0.65, 0, 1),
      dailyViewsM: j['dv'] is num ? (j['dv'] as num).toDouble() : 0,
      weeklyViewsM: j['wv'] is num ? (j['wv'] as num).toDouble() : 0,
      monthlyViewsM: j['mv'] is num ? (j['mv'] as num).toDouble() : 0,
      yearlyViewsM: j['yv'] is num ? (j['yv'] as num).toDouble() : 0,
      trendingScore: j['tr'] is num ? (j['tr'] as num).toDouble() : 0,
      everPremierePeakM: j['pk'] is num ? (j['pk'] as num).toDouble() : 0,
      isDelivered: j['dlv'] != false,
      premiereExecuted: j['pex'] == true,
      premiereDayActual: j['pda'] is num ? (j['pda'] as num).toInt() : 0,
      uniqueViewersM: j['uv'] is num ? (j['uv'] as num).toDouble() : 0,
      firstDayViewersM: j['d1v'] is num ? (j['d1v'] as num).toDouble() : 0,
      firstWeekViewersM: j['w1v'] is num ? (j['w1v'] as num).toDouble() : 0,
      repeatViewsM: j['rpv'] is num ? (j['rpv'] as num).toDouble() : 0,
      episodeDropOffPct: j['edr'] is num ? (j['edr'] as num).toDouble() : 0,
      estimatedSubsAcquiredM: j['esa'] is num ? (j['esa'] as num).toDouble() : 0,
      estimatedSubsRetainedM: j['esr'] is num ? (j['esr'] as num).toDouble() : 0,
      estimatedAdContributionM: j['ead'] is num ? (j['ead'] as num).toDouble() : 0,
      estimatedSubRevAttributionM: j['esra'] is num ? (j['esra'] as num).toDouble() : 0,
      productionOrAcqCostM: j['pac'] is num ? (j['pac'] as num).toDouble() : 0,
      marketingSpendM: j['msp'] is num ? (j['msp'] as num).toDouble() : 0,
      marketingWasteM: j['mws'] is num ? (j['mws'] as num).toDouble() : 0,
      amortizedCostM: j['amc'] is num ? (j['amc'] as num).toDouble() : 0,
      licensingIncomeM: j['licI'] is num ? (j['licI'] as num).toDouble() : 0,
      sourceCommissionId: j['scid'] is num ? (j['scid'] as num).toInt() : 0,
      sourceBroadcastEventId: j['sbid'] is num ? (j['sbid'] as num).toInt() : 0,
      regionalPopularity: rpRaw.map((k, v) => MapEntry(k.toString(), v is num && v.isFinite ? v.toDouble() : 0.0)),
    );
  }
}

class LicenseContract {
  LicenseContract({
    required this.id,
    required this.titleId,
    required this.licensorCompanyId,
    required this.licenseePlatformId,
    required this.licenseeCompanyId,
    required this.scope,
    required this.territories, // ['ALL'] or list of market IDs
    required this.startDay,
    required this.expiryDay, // 0 = permanent ownership
    required this.feeUpfrontM,
    this.minimumGuaranteeM = 0.0,
    this.revSharePct = 0.0, // 0..0.5
    this.autoRenew = false,
    this.active = true,
    this.renewalCount = 0,
  });

  final int id;
  final int titleId;
  final String licensorCompanyId;
  final int licenseePlatformId;
  final String licenseeCompanyId;
  final RightsScope scope;
  final List<String> territories;
  final int startDay;
  int expiryDay;
  final double feeUpfrontM;
  final double minimumGuaranteeM;
  final double revSharePct;
  bool autoRenew;
  bool active;
  int renewalCount;

  bool get isExclusive => scope.isExclusive;

  bool coversMarket(String marketId) =>
      territories.contains('ALL') || territories.contains(marketId);

  bool overlapsTime(int otherStart, int otherExpiry) {
    final myEnd = expiryDay <= 0 ? 100000000 : expiryDay;
    final oEnd = otherExpiry <= 0 ? 100000000 : otherExpiry;
    return startDay < oEnd && otherStart < myEnd;
  }

  bool overlapsTerritories(List<String> otherTerritories) {
    if (territories.contains('ALL') || otherTerritories.contains('ALL')) {
      return true;
    }
    return territories.any(otherTerritories.contains);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tid': titleId,
        'lic': licensorCompanyId,
        'plat': licenseePlatformId,
        'lcomp': licenseeCompanyId,
        'sc': scope.id,
        'terr': territories,
        'sd': startDay,
        'ed': expiryDay,
        'fee': feeUpfrontM,
        'mg': minimumGuaranteeM,
        'rs': revSharePct,
        'ar': autoRenew,
        'act': active,
        'rc': renewalCount,
      };

  factory LicenseContract.fromJson(Map<String, dynamic> j) => LicenseContract(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        titleId: j['tid'] is num ? (j['tid'] as num).toInt() : 0,
        licensorCompanyId: j['lic'] is String ? j['lic'] as String : '',
        licenseePlatformId: j['plat'] is num ? (j['plat'] as num).toInt() : 0,
        licenseeCompanyId: j['lcomp'] is String ? j['lcomp'] as String : '',
        scope: RightsScope.fromId(j['sc'] is String ? j['sc'] as String : 'non_excl'),
        territories: j['terr'] is List
            ? (j['terr'] as List).whereType<String>().toList()
            : const ['ALL'],
        startDay: j['sd'] is num ? (j['sd'] as num).toInt() : 1,
        expiryDay: j['ed'] is num ? (j['ed'] as num).toInt() : 365,
        feeUpfrontM: j['fee'] is num ? (j['fee'] as num).toDouble() : 0,
        minimumGuaranteeM: j['mg'] is num ? (j['mg'] as num).toDouble() : 0,
        revSharePct: j['rs'] is num ? (j['rs'] as num).toDouble() : 0,
        autoRenew: j['ar'] == true,
        active: j['act'] != false,
        renewalCount: j['rc'] is num ? (j['rc'] as num).toInt() : 0,
      );
}

class AuctionBid {
  const AuctionBid({
    required this.bidderCompanyId,
    required this.bidderPlatformId,
    required this.bidderName,
    required this.offerM,
    required this.revSharePct,
  });

  final String bidderCompanyId;
  final int bidderPlatformId;
  final String bidderName;
  final double offerM;
  final double revSharePct;

  Map<String, dynamic> toJson() => {
        'c': bidderCompanyId,
        'p': bidderPlatformId,
        'n': bidderName,
        'o': offerM,
        'r': revSharePct,
      };

  factory AuctionBid.fromJson(Map<String, dynamic> j) => AuctionBid(
        bidderCompanyId: j['c'] is String ? j['c'] as String : '',
        bidderPlatformId: j['p'] is num ? (j['p'] as num).toInt() : 0,
        bidderName: j['n'] is String ? j['n'] as String : '',
        offerM: j['o'] is num ? (j['o'] as num).toDouble() : 0,
        revSharePct: j['r'] is num ? (j['r'] as num).toDouble() : 0,
      );
}

class RightsAuction {
  RightsAuction({
    required this.id,
    required this.titleId,
    required this.sellerCompanyId,
    required this.scope,
    required this.territories,
    required this.durationDays,
    required this.reservePriceM,
    required this.createdDay,
    required this.closesDay,
    this.resolved = false,
    List<AuctionBid>? bids,
  }) : bids = List.of(bids ?? const []);

  final int id;
  final int titleId;
  final String sellerCompanyId;
  final RightsScope scope;
  final List<String> territories;
  final int durationDays;
  final double reservePriceM;
  final int createdDay;
  final int closesDay;
  bool resolved;
  final List<AuctionBid> bids;

  AuctionBid? get highestBid {
    if (bids.isEmpty) return null;
    final copy = [...bids]..sort((a, b) => b.offerM.compareTo(a.offerM));
    return copy.first;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tid': titleId,
        'sel': sellerCompanyId,
        'sc': scope.id,
        'terr': territories,
        'dur': durationDays,
        'res': reservePriceM,
        'cd': createdDay,
        'cl': closesDay,
        'done': resolved,
        'bids': bids.map((b) => b.toJson()).toList(),
      };

  factory RightsAuction.fromJson(Map<String, dynamic> j) {
    final bidsRaw = j['bids'] is List ? j['bids'] as List<dynamic> : const <dynamic>[];
    return RightsAuction(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      titleId: j['tid'] is num ? (j['tid'] as num).toInt() : 0,
      sellerCompanyId: j['sel'] is String ? j['sel'] as String : '',
      scope: RightsScope.fromId(j['sc'] is String ? j['sc'] as String : 'first_window'),
      territories: j['terr'] is List ? (j['terr'] as List).whereType<String>().toList() : const ['ALL'],
      durationDays: j['dur'] is num ? (j['dur'] as num).toInt() : 365,
      reservePriceM: j['res'] is num ? (j['res'] as num).toDouble() : 1.0,
      createdDay: j['cd'] is num ? (j['cd'] as num).toInt() : 1,
      closesDay: j['cl'] is num ? (j['cl'] as num).toInt() : 14,
      resolved: j['done'] == true,
      bids: bidsRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => AuctionBid.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
    );
  }
}

class OutputDeal {
  OutputDeal({
    required this.id,
    required this.studioCompanyId,
    required this.platformId,
    required this.titlesRemaining,
    required this.fixedMult,
    required this.expiryDay,
    this.active = true,
  });

  final int id;
  String studioCompanyId;
  final int platformId;
  int titlesRemaining;
  final double fixedMult; // multiplier on fair Pay-1 price
  final int expiryDay;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'st': studioCompanyId,
        'p': platformId,
        'rem': titlesRemaining,
        'm': fixedMult,
        'exp': expiryDay,
        'act': active,
      };

  factory OutputDeal.fromJson(Map<String, dynamic> j) => OutputDeal(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        studioCompanyId: j['st'] is String ? j['st'] as String : '',
        platformId: j['p'] is num ? (j['p'] as num).toInt() : 0,
        titlesRemaining: j['rem'] is num ? (j['rem'] as num).toInt() : 0,
        fixedMult: j['m'] is num ? (j['m'] as num).toDouble() : 1.15,
        expiryDay: j['exp'] is num ? (j['exp'] as num).toInt() : 730,
        active: j['act'] != false,
      );
}
