/// State-linked news items, actionable decisions, cinema chains, festivals,
/// awards records, macro economy state, and chart snapshots.
library;

import '../core/math_utils.dart';
import 'enums.dart';

class NewsItem {
  const NewsItem({
    required this.id,
    required this.dayIndex,
    required this.category,
    required this.headline,
    required this.detail,
    required this.sourceEntityType, // movie, series, ott, company, talent, award, market
    required this.sourceEntityId,
    this.priority = 'normal', // low, normal, important
  });

  final int id;
  final int dayIndex;
  final NewsCategory category;
  final String headline;
  final String detail;
  final String sourceEntityType;
  final String sourceEntityId;
  final String priority;

  Map<String, dynamic> toJson() => {
        'id': id,
        'd': dayIndex,
        'cat': category.id,
        'h': headline,
        'det': detail,
        'et': sourceEntityType,
        'eid': sourceEntityId,
        'p': priority,
      };

  factory NewsItem.fromJson(Map<String, dynamic> j) => NewsItem(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        dayIndex: j['d'] is num ? (j['d'] as num).toInt() : 1,
        category: NewsCategory.fromId(j['cat'] is String ? j['cat'] as String : 'upcoming_release'),
        headline: j['h'] is String ? j['h'] as String : '',
        detail: j['det'] is String ? j['det'] as String : '',
        sourceEntityType: j['et'] is String ? j['et'] as String : 'market',
        sourceEntityId: j['eid'] is String ? j['eid'] as String : '',
        priority: j['p'] is String ? j['p'] as String : 'normal',
      );
}

class DecisionOption {
  const DecisionOption({
    required this.id,
    required this.label,
    required this.description,
    required this.cashDeltaM,
    required this.repDelta,
    required this.qualityDelta,
    required this.delayDays,
  });

  final String id;
  final String label;
  final String description;
  final double cashDeltaM;
  final double repDelta;
  final double qualityDelta;
  final int delayDays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'lbl': label,
        'desc': description,
        'cash': cashDeltaM,
        'rep': repDelta,
        'q': qualityDelta,
        'del': delayDays,
      };

  factory DecisionOption.fromJson(Map<String, dynamic> j) => DecisionOption(
        id: j['id'] is String ? j['id'] as String : 'ignore',
        label: j['lbl'] is String ? j['lbl'] as String : 'Proceed',
        description: j['desc'] is String ? j['desc'] as String : '',
        cashDeltaM: j['cash'] is num ? (j['cash'] as num).toDouble() : 0,
        repDelta: j['rep'] is num ? (j['rep'] as num).toDouble() : 0,
        qualityDelta: j['q'] is num ? (j['q'] as num).toDouble() : 0,
        delayDays: j['del'] is num ? (j['del'] as num).toInt() : 0,
      );
}

class PendingDecision {
  PendingDecision({
    required this.id,
    required this.category,
    required this.title,
    required this.prompt,
    required this.createdDay,
    required this.expiresDay,
    required this.relatedEntityType,
    required this.relatedEntityId,
    required this.options,
    this.resolved = false,
  });

  final int id;
  final NewsCategory category;
  final String title;
  final String prompt;
  final int createdDay;
  final int expiresDay;
  final String relatedEntityType;
  final int relatedEntityId;
  final List<DecisionOption> options;
  bool resolved;

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': category.id,
        't': title,
        'pr': prompt,
        'cd': createdDay,
        'ex': expiresDay,
        'et': relatedEntityType,
        'eid': relatedEntityId,
        'opts': options.map((o) => o.toJson()).toList(),
        'done': resolved,
      };

  factory PendingDecision.fromJson(Map<String, dynamic> j) {
    final optsRaw = j['opts'] is List ? j['opts'] as List<dynamic> : const <dynamic>[];
    return PendingDecision(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      category: NewsCategory.fromId(j['cat'] is String ? j['cat'] as String : 'production_delay'),
      title: j['t'] is String ? j['t'] as String : 'Decision required',
      prompt: j['pr'] is String ? j['pr'] as String : '',
      createdDay: j['cd'] is num ? (j['cd'] as num).toInt() : 1,
      expiresDay: j['ex'] is num ? (j['ex'] as num).toInt() : 28,
      relatedEntityType: j['et'] is String ? j['et'] as String : '',
      relatedEntityId: j['eid'] is num ? (j['eid'] as num).toInt() : 0,
      options: optsRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => DecisionOption.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
      resolved: j['done'] == true,
    );
  }
}

class CinemaChainEntity {
  CinemaChainEntity({
    required this.id,
    required this.name,
    required this.marketId,
    required this.screens,
    required this.plfScreens,
    required this.studioShare,
    required this.valuationM,
    this.ownerCompanyId = '',
    this.relationship = 60.0, // 0..100
  });

  final String id;
  final String name;
  final String marketId;
  int screens;
  int plfScreens;
  double studioShare;
  double valuationM;
  String ownerCompanyId;
  double relationship;

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'm': marketId,
        'sc': screens,
        'plf': plfScreens,
        'sh': studioShare,
        'val': valuationM,
        'own': ownerCompanyId,
        'rel': relationship,
      };

  factory CinemaChainEntity.fromJson(Map<String, dynamic> j) => CinemaChainEntity(
        id: j['id'] is String ? j['id'] as String : '',
        name: j['n'] is String ? j['n'] as String : '',
        marketId: j['m'] is String ? j['m'] as String : 'us_ca',
        screens: j['sc'] is num ? (j['sc'] as num).toInt() : 1000,
        plfScreens: j['plf'] is num ? (j['plf'] as num).toInt() : 50,
        studioShare: SimMath.clamp(j['sh'] is num ? (j['sh'] as num).toDouble() : 0.5, 0.2, 0.7),
        valuationM: j['val'] is num ? (j['val'] as num).toDouble() : 200,
        ownerCompanyId: j['own'] is String ? j['own'] as String : '',
        relationship: SimMath.clamp(j['rel'] is num ? (j['rel'] as num).toDouble() : 60, 0, 100),
      );
}

class FestivalSubmission {
  FestivalSubmission({
    required this.id,
    required this.festivalId,
    required this.movieId,
    required this.companyId,
    required this.resolutionDay,
    this.resolved = false,
    this.won = false,
    this.prizeM = 0.0,
  });

  final int id;
  final String festivalId;
  final int movieId;
  final String companyId;
  final int resolutionDay;
  bool resolved;
  bool won;
  double prizeM;

  Map<String, dynamic> toJson() => {
        'id': id,
        'f': festivalId,
        'm': movieId,
        'c': companyId,
        'rd': resolutionDay,
        'done': resolved,
        'won': won,
        'pz': prizeM,
      };

  factory FestivalSubmission.fromJson(Map<String, dynamic> j) => FestivalSubmission(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        festivalId: j['f'] is String ? j['f'] as String : '',
        movieId: j['m'] is num ? (j['m'] as num).toInt() : 0,
        companyId: j['c'] is String ? j['c'] as String : '',
        resolutionDay: j['rd'] is num ? (j['rd'] as num).toInt() : 1,
        resolved: j['done'] == true,
        won: j['won'] == true,
        prizeM: j['pz'] is num ? (j['pz'] as num).toDouble() : 0,
      );
}

class AwardRecord {
  const AwardRecord({
    required this.year,
    required this.showId,
    required this.showName,
    required this.category,
    required this.winnerCompanyId,
    required this.winnerTitle,
    required this.contentId,
    required this.isSeries,
  });

  final int year;
  final String showId;
  final String showName;
  final String category;
  final String winnerCompanyId;
  final String winnerTitle;
  final int contentId;
  final bool isSeries;

  Map<String, dynamic> toJson() => {
        'y': year,
        'sid': showId,
        'sn': showName,
        'cat': category,
        'wc': winnerCompanyId,
        'wt': winnerTitle,
        'cid': contentId,
        'ser': isSeries,
      };

  factory AwardRecord.fromJson(Map<String, dynamic> j) => AwardRecord(
        year: j['y'] is num ? (j['y'] as num).toInt() : 2025,
        showId: j['sid'] is String ? j['sid'] as String : '',
        showName: j['sn'] is String ? j['sn'] as String : '',
        category: j['cat'] is String ? j['cat'] as String : '',
        winnerCompanyId: j['wc'] is String ? j['wc'] as String : '',
        winnerTitle: j['wt'] is String ? j['wt'] as String : '',
        contentId: j['cid'] is num ? (j['cid'] as num).toInt() : 0,
        isSeries: j['ser'] == true,
      );
}

class MacroEconomyState {
  MacroEconomyState({
    this.gdpGrowth = 0.025, // -0.05 .. +0.06
    this.inflationIndex = 1.0,
    this.baseInterestRate = 0.055,
    this.disruptionSeverity = 0.0, // 0..0.45 (weather / strike / recession)
    this.activeDisruptionLabel = '',
    this.disruptionDaysLeft = 0,
    this.globalPiracy = 20.0,
    this.strikeActive = false,
    Map<String, double>? genreTrends,
    Map<String, double>? marketGrowthBonus,
  })  : genreTrends = Map.of(genreTrends ?? const {}),
        marketGrowthBonus = Map.of(marketGrowthBonus ?? const {});

  double gdpGrowth;
  double inflationIndex;
  double baseInterestRate;
  double disruptionSeverity;
  String activeDisruptionLabel;
  int disruptionDaysLeft;
  double globalPiracy;
  bool strikeActive;
  final Map<String, double> genreTrends; // genreId -> 0.72..1.35
  final Map<String, double> marketGrowthBonus;

  double get demandMultiplier =>
      SimMath.clamp(1.0 + gdpGrowth * 2.2 - disruptionSeverity, 0.55, 1.25);

  Map<String, dynamic> toJson() => {
        'gdp': gdpGrowth,
        'inf': inflationIndex,
        'ir': baseInterestRate,
        'dis': disruptionSeverity,
        'dlbl': activeDisruptionLabel,
        'dd': disruptionDaysLeft,
        'pir': globalPiracy,
        'str': strikeActive,
        'gt': genreTrends,
        'mgb': marketGrowthBonus,
      };

  factory MacroEconomyState.fromJson(Map<String, dynamic> j) {
    final gtRaw = j['gt'] is Map ? j['gt'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final mgRaw = j['mgb'] is Map ? j['mgb'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return MacroEconomyState(
      gdpGrowth: SimMath.clamp(j['gdp'] is num ? (j['gdp'] as num).toDouble() : 0.025, -0.06, 0.07),
      inflationIndex: SimMath.clamp(j['inf'] is num ? (j['inf'] as num).toDouble() : 1.0, 0.8, 3.5),
      baseInterestRate: SimMath.clamp(j['ir'] is num ? (j['ir'] as num).toDouble() : 0.055, 0.01, 0.16),
      disruptionSeverity: SimMath.clamp(j['dis'] is num ? (j['dis'] as num).toDouble() : 0.0, 0.0, 0.5),
      activeDisruptionLabel: j['dlbl'] is String ? j['dlbl'] as String : '',
      disruptionDaysLeft: j['dd'] is num ? (j['dd'] as num).toInt() : 0,
      globalPiracy: SimMath.clamp(j['pir'] is num ? (j['pir'] as num).toDouble() : 20.0, 5.0, 60.0),
      strikeActive: j['str'] == true,
      genreTrends: gtRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toDouble() : 1.0)),
      marketGrowthBonus: mgRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toDouble() : 0.0)),
    );
  }
}

class ChartEntry {
  const ChartEntry({
    required this.rank,
    required this.titleId,
    required this.title,
    required this.ownerName,
    required this.metricValue,
    required this.secondaryValue,
    required this.isPlayer,
    required this.contentType,
  });

  final int rank;
  final int titleId;
  final String title;
  final String ownerName;
  final double metricValue; // gross $M or views M or completion %
  final double secondaryValue;
  final bool isPlayer;
  final String contentType;
}
