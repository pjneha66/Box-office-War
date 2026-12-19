/// Additive v51 gameplay models: Rights Negotiations, OTT 12-Month Programming
/// Calendar, All-Time Industry Records, Career Progression Tiers, Executive
/// Memos, Release Clash Analysis, and Pre-Investment Project Forecasts.
///
/// All models are strictly optional/defaulted on deserialization so every v50
/// save loads cleanly into v51 without migration errors.
library;

import '../core/math_utils.dart';
import 'enums.dart';

class RightsNegotiation {
  RightsNegotiation({
    required this.id,
    required this.titleId,
    required this.initiatorCompanyId,
    required this.counterpartyCompanyId,
    required this.counterpartyPlatformId,
    required this.playerIsBuyer,
    required this.scope,
    required this.territories,
    required this.durationDays,
    required this.offeredPriceM,
    required this.counterPriceM,
    required this.revSharePct,
    required this.minimumGuaranteeM,
    required this.renewalOption,
    required this.bundleCount,
    required this.firstLookDeal,
    required this.round,
    required this.createdDay,
    required this.deadlineDay,
    this.status = 'open', // open, countered, accepted, rejected, expired
    this.lastMessage = '',
    this.rivalCompetingOfferM = 0.0,
    this.rivalBidderName = '',
  });

  final int id;
  final int titleId;
  final String initiatorCompanyId;
  final String counterpartyCompanyId;
  final int counterpartyPlatformId;
  final bool playerIsBuyer;
  RightsScope scope;
  List<String> territories;
  int durationDays;
  double offeredPriceM;
  double counterPriceM;
  double revSharePct;
  double minimumGuaranteeM;
  bool renewalOption;
  int bundleCount; // 1 = single title, 2+ = multi-title package
  bool firstLookDeal;
  int round;
  final int createdDay;
  int deadlineDay;
  String status;
  String lastMessage;
  double rivalCompetingOfferM;
  String rivalBidderName;

  bool get isOpen => status == 'open' || status == 'countered';

  Map<String, dynamic> toJson() => {
        'id': id,
        'tid': titleId,
        'init': initiatorCompanyId,
        'cp': counterpartyCompanyId,
        'plat': counterpartyPlatformId,
        'pb': playerIsBuyer,
        'sc': scope.id,
        'terr': territories,
        'dur': durationDays,
        'off': offeredPriceM,
        'cnt': counterPriceM,
        'rs': revSharePct,
        'mg': minimumGuaranteeM,
        'ren': renewalOption,
        'bnd': bundleCount,
        'fl': firstLookDeal,
        'rd': round,
        'cd': createdDay,
        'dl': deadlineDay,
        'st': status,
        'msg': lastMessage,
        'rivO': rivalCompetingOfferM,
        'rivN': rivalBidderName,
      };

  factory RightsNegotiation.fromJson(Map<String, dynamic> j) => RightsNegotiation(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        titleId: j['tid'] is num ? (j['tid'] as num).toInt() : 0,
        initiatorCompanyId: j['init'] is String ? j['init'] as String : '',
        counterpartyCompanyId: j['cp'] is String ? j['cp'] as String : '',
        counterpartyPlatformId: j['plat'] is num ? (j['plat'] as num).toInt() : 0,
        playerIsBuyer: j['pb'] != false,
        scope: RightsScope.fromId(j['sc'] is String ? j['sc'] as String : 'non_excl'),
        territories: j['terr'] is List ? (j['terr'] as List).whereType<String>().toList() : const ['ALL'],
        durationDays: j['dur'] is num ? (j['dur'] as num).toInt() : 365,
        offeredPriceM: j['off'] is num ? (j['off'] as num).toDouble() : 0,
        counterPriceM: j['cnt'] is num ? (j['cnt'] as num).toDouble() : 0,
        revSharePct: j['rs'] is num ? (j['rs'] as num).toDouble() : 0,
        minimumGuaranteeM: j['mg'] is num ? (j['mg'] as num).toDouble() : 0,
        renewalOption: j['ren'] == true,
        bundleCount: j['bnd'] is num ? (j['bnd'] as num).toInt() : 1,
        firstLookDeal: j['fl'] == true,
        round: j['rd'] is num ? (j['rd'] as num).toInt() : 1,
        createdDay: j['cd'] is num ? (j['cd'] as num).toInt() : 1,
        deadlineDay: j['dl'] is num ? (j['dl'] as num).toInt() : 15,
        status: j['st'] is String ? j['st'] as String : 'open',
        lastMessage: j['msg'] is String ? j['msg'] as String : '',
        rivalCompetingOfferM: j['rivO'] is num ? (j['rivO'] as num).toDouble() : 0,
        rivalBidderName: j['rivN'] is String ? j['rivN'] as String : '',
      );
}

class ProgrammingSlot {
  ProgrammingSlot({
    required this.id,
    required this.platformId,
    required this.title,
    required this.slotType, // original_movie, weekly_series, binge_series, holiday_special, acquisition, documentary, regional, sports_live, franchise_launch
    required this.scheduledDay,
    required this.genreId,
    required this.costM,
    this.linkedTitleId = 0,
    this.expectedLiftM = 0.0,
    this.language = 'English',
    this.marketFocus = 'ALL',
    this.launched = false,
  });

  final int id;
  final int platformId;
  final String title;
  final String slotType;
  final int scheduledDay;
  final String genreId;
  final double costM;
  final int linkedTitleId;
  final double expectedLiftM;
  final String language;
  final String marketFocus;
  bool launched;

  String get slotLabel => switch (slotType) {
        'original_movie' => 'Original Movie',
        'weekly_series' => 'Weekly Series',
        'binge_series' => 'Binge Drop',
        'holiday_special' => 'Holiday Special',
        'acquisition' => 'Exclusive Acq.',
        'documentary' => 'Docuseries',
        'regional' => 'Regional Drop',
        'sports_live' => 'Sports / Live',
        'franchise_launch' => 'Franchise Launch',
        _ => 'Premiere',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'p': platformId,
        't': title,
        'st': slotType,
        'd': scheduledDay,
        'g': genreId,
        'c': costM,
        'lt': linkedTitleId,
        'el': expectedLiftM,
        'lang': language,
        'mf': marketFocus,
        'ln': launched,
      };

  factory ProgrammingSlot.fromJson(Map<String, dynamic> j) => ProgrammingSlot(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        platformId: j['p'] is num ? (j['p'] as num).toInt() : 0,
        title: j['t'] is String ? j['t'] as String : 'Scheduled Drop',
        slotType: j['st'] is String ? j['st'] as String : 'original_movie',
        scheduledDay: j['d'] is num ? (j['d'] as num).toInt() : 1,
        genreId: j['g'] is String ? j['g'] as String : 'drama',
        costM: j['c'] is num ? (j['c'] as num).toDouble() : 0,
        linkedTitleId: j['lt'] is num ? (j['lt'] as num).toInt() : 0,
        expectedLiftM: j['el'] is num ? (j['el'] as num).toDouble() : 0,
        language: j['lang'] is String ? j['lang'] as String : 'English',
        marketFocus: j['mf'] is String ? j['mf'] as String : 'ALL',
        launched: j['ln'] == true,
      );
}

class IndustryRecords {
  IndustryRecords({
    this.biggestOpeningDayM = 0.0,
    this.biggestOpeningDayTitle = '',
    this.biggestOpeningDayOwner = '',
    this.biggestOpeningWeekendM = 0.0,
    this.biggestOpeningWeekendTitle = '',
    this.biggestOpeningWeekendOwner = '',
    this.highestWorldwideM = 0.0,
    this.highestWorldwideTitle = '',
    this.highestWorldwideOwner = '',
    this.biggestOttPremiereViewsM = 0.0,
    this.biggestOttPremiereTitle = '',
    this.biggestOttPremierePlatform = '',
  });

  double biggestOpeningDayM;
  String biggestOpeningDayTitle;
  String biggestOpeningDayOwner;
  double biggestOpeningWeekendM;
  String biggestOpeningWeekendTitle;
  String biggestOpeningWeekendOwner;
  double highestWorldwideM;
  String highestWorldwideTitle;
  String highestWorldwideOwner;
  double biggestOttPremiereViewsM;
  String biggestOttPremiereTitle;
  String biggestOttPremierePlatform;

  Map<String, dynamic> toJson() => {
        'od': biggestOpeningDayM,
        'odT': biggestOpeningDayTitle,
        'odO': biggestOpeningDayOwner,
        'ow': biggestOpeningWeekendM,
        'owT': biggestOpeningWeekendTitle,
        'owO': biggestOpeningWeekendOwner,
        'ww': highestWorldwideM,
        'wwT': highestWorldwideTitle,
        'wwO': highestWorldwideOwner,
        'op': biggestOttPremiereViewsM,
        'opT': biggestOttPremiereTitle,
        'opP': biggestOttPremierePlatform,
      };

  factory IndustryRecords.fromJson(Map<String, dynamic> j) => IndustryRecords(
        biggestOpeningDayM: j['od'] is num ? (j['od'] as num).toDouble() : 0,
        biggestOpeningDayTitle: j['odT'] is String ? j['odT'] as String : '',
        biggestOpeningDayOwner: j['odO'] is String ? j['odO'] as String : '',
        biggestOpeningWeekendM: j['ow'] is num ? (j['ow'] as num).toDouble() : 0,
        biggestOpeningWeekendTitle: j['owT'] is String ? j['owT'] as String : '',
        biggestOpeningWeekendOwner: j['owO'] is String ? j['owO'] as String : '',
        highestWorldwideM: j['ww'] is num ? (j['ww'] as num).toDouble() : 0,
        highestWorldwideTitle: j['wwT'] is String ? j['wwT'] as String : '',
        highestWorldwideOwner: j['wwO'] is String ? j['wwO'] as String : '',
        biggestOttPremiereViewsM: j['op'] is num ? (j['op'] as num).toDouble() : 0,
        biggestOttPremiereTitle: j['opT'] is String ? j['opT'] as String : '',
        biggestOttPremierePlatform: j['opP'] is String ? j['opP'] as String : '',
      );
}

class CareerTierInfo {
  const CareerTierInfo({
    required this.trackLabel, // Movie Producer / OTT Operator / Combined Group
    required this.tierIndex, // 0..3
    required this.tierName,
    required this.nextTierName,
    required this.progress, // 0..1
    required this.requirementSummary,
    required this.perksUnlocked,
  });

  final String trackLabel;
  final int tierIndex;
  final String tierName;
  final String nextTierName;
  final double progress;
  final String requirementSummary;
  final String perksUnlocked;
}

class ExecutiveMemo {
  const ExecutiveMemo({
    required this.senderRole, // CFO, CMO, Head of Content, Strategy
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.targetTab,
    this.urgency = 'normal', // low, normal, high
  });

  final String senderRole;
  final String title;
  final String body;
  final String actionLabel;
  final int targetTab;
  final String urgency;
}

class ReleaseClashEntry {
  const ReleaseClashEntry({
    required this.movieId,
    required this.title,
    required this.studioName,
    required this.releaseDay,
    required this.dayGap,
    required this.genreId,
    required this.scaleLabel,
    required this.overlapMarkets,
    required this.severity, // low, medium, high
  });

  final int movieId;
  final String title;
  final String studioName;
  final int releaseDay;
  final int dayGap;
  final String genreId;
  final String scaleLabel;
  final List<String> overlapMarkets;
  final String severity;
}

class ProjectForecast {
  const ProjectForecast({
    required this.availableCashM,
    required this.existingCommitmentsM,
    required this.upfrontCashNeededM,
    required this.totalProjectCostM,
    required this.qualityLow,
    required this.qualityMid,
    required this.qualityHigh,
    required this.revenueLowM,
    required this.revenueMidM,
    required this.revenueHighM,
    required this.worstCaseProfitM,
    required this.breakevenWorldwideM,
    required this.financingNeededM,
    required this.opportunityCostNote,
    required this.risks,
    required this.tradeoffs,
    required this.quadrantShares, // four_quadrant, under25, over25, family, prestige
  });

  final double availableCashM;
  final double existingCommitmentsM;
  final double upfrontCashNeededM;
  final double totalProjectCostM;
  final double qualityLow;
  final double qualityMid;
  final double qualityHigh;
  final double revenueLowM;
  final double revenueMidM;
  final double revenueHighM;
  final double worstCaseProfitM;
  final double breakevenWorldwideM;
  final double financingNeededM;
  final String opportunityCostNote;
  final List<String> risks;
  final List<String> tradeoffs;
  final Map<String, double> quadrantShares;

  double get netMidProfitM => SimMath.round2(revenueMidM - totalProjectCostM);
}

class ReleaseVerdict {
  const ReleaseVerdict({
    required this.label, // DISASTER, UNDERPERFORMER, PROFITABLE, HIT, BLOCKBUSTER
    required this.roiPct,
    required this.summary,
    required this.reasons,
  });

  final String label;
  final double roiPct;
  final String summary;
  final List<String> reasons;
}
