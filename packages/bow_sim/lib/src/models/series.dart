/// Detailed television & web series production model with individual season
/// and episode records, writers' rooms, release strategies, drop-off curves,
/// completion rates, renewals, cancellations, revivals, and spin-offs.
library;

import '../core/math_utils.dart';
import 'enums.dart';

class EpisodeRecord {
  EpisodeRecord({
    required this.episodeNumber,
    required this.title,
    required this.budgetM,
    required this.quality,
    required this.directorId,
    this.airDay = 0,
    this.delivered = false,
    this.released = false,
    this.viewsM = 0.0,
    this.watchHoursM = 0.0,
    this.completionRate = 0.0,
    this.audienceRating = 0.0,
    this.hasCliffhanger = false,
  });

  final int episodeNumber;
  String title;
  double budgetM;
  double quality;
  int directorId;
  int airDay;
  bool delivered;
  bool released;
  double viewsM;
  double watchHoursM;
  double completionRate;
  double audienceRating;
  bool hasCliffhanger;

  Map<String, dynamic> toJson() => {
        'n': episodeNumber,
        't': title,
        'b': budgetM,
        'q': quality,
        'd': directorId,
        'air': airDay,
        'dlv': delivered,
        'rel': released,
        'v': viewsM,
        'wh': watchHoursM,
        'c': completionRate,
        'r': audienceRating,
        'cl': hasCliffhanger,
      };

  factory EpisodeRecord.fromJson(Map<String, dynamic> j) => EpisodeRecord(
        episodeNumber: j['n'] is num ? (j['n'] as num).toInt() : 1,
        title: j['t'] is String ? j['t'] as String : 'Episode',
        budgetM: j['b'] is num ? (j['b'] as num).toDouble() : 1.0,
        quality: j['q'] is num ? (j['q'] as num).toDouble() : 60,
        directorId: j['d'] is num ? (j['d'] as num).toInt() : 0,
        airDay: j['air'] is num ? (j['air'] as num).toInt() : 0,
        delivered: j['dlv'] == true || j['rel'] == true,
        released: j['rel'] == true,
        viewsM: j['v'] is num ? (j['v'] as num).toDouble() : 0,
        watchHoursM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0,
        completionRate: SimMath.clamp(j['c'] is num ? (j['c'] as num).toDouble() : 0, 0, 1),
        audienceRating: SimMath.clamp(j['r'] is num ? (j['r'] as num).toDouble() : 0, 0, 100),
        hasCliffhanger: j['cl'] == true,
      );
}

class SeasonRecord {
  SeasonRecord({
    required this.seasonNumber,
    required this.episodeCount,
    required this.totalBudgetM,
    required this.writersRoomSkill,
    required this.showrunnerId,
    required this.releaseStrategy,
    this.phase = ProductionPhase.development,
    this.productionDaysLeft = 42,
    this.premiereDay = 0,
    this.quality = 60.0,
    this.hasSeasonCliffhanger = false,
    this.characterArcQuality = 0.65,
    this.spentM = 0.0,
    this.revenueM = 0.0,
    this.seasonRetention = 0.72,
    this.renewalDemand = 0.50,
    this.completionRate = 0.62,
    this.totalViewsM = 0.0,
    this.totalWatchHoursM = 0.0,
    this.subsDrivenM = 0.0,
    List<EpisodeRecord>? episodes,
  }) : episodes = List.of(episodes ?? const []);

  final int seasonNumber;
  int episodeCount;
  double totalBudgetM;
  double writersRoomSkill; // 20..100
  int showrunnerId;
  SeriesReleaseStrategy releaseStrategy;
  ProductionPhase phase;
  int productionDaysLeft;
  int premiereDay;
  double quality;
  bool hasSeasonCliffhanger;
  double characterArcQuality;
  double spentM;
  double revenueM;
  double seasonRetention; // % viewers retained from Ep1 to Finale
  double renewalDemand; // 0..1 viewer demand for next season
  double completionRate;
  double totalViewsM;
  double totalWatchHoursM;
  double subsDrivenM;
  final List<EpisodeRecord> episodes;

  bool get allEpisodesAired =>
      episodes.isNotEmpty && episodes.every((e) => e.released);

  Map<String, dynamic> toJson() => {
        'sn': seasonNumber,
        'ec': episodeCount,
        'bud': totalBudgetM,
        'wr': writersRoomSkill,
        'sr': showrunnerId,
        'rs': releaseStrategy.id,
        'ph': phase.id,
        'dl': productionDaysLeft,
        'pd': premiereDay,
        'q': quality,
        'cl': hasSeasonCliffhanger,
        'arc': characterArcQuality,
        'sp': spentM,
        'rev': revenueM,
        'ret': seasonRetention,
        'rd': renewalDemand,
        'comp': completionRate,
        'tv': totalViewsM,
        'wh': totalWatchHoursM,
        'sub': subsDrivenM,
        'eps': episodes.map((e) => e.toJson()).toList(),
      };

  factory SeasonRecord.fromJson(Map<String, dynamic> j) {
    final epsRaw = j['eps'] is List ? j['eps'] as List<dynamic> : const <dynamic>[];
    return SeasonRecord(
      seasonNumber: j['sn'] is num ? (j['sn'] as num).toInt() : 1,
      episodeCount: j['ec'] is num ? (j['ec'] as num).toInt() : 8,
      totalBudgetM: j['bud'] is num ? (j['bud'] as num).toDouble() : 20,
      writersRoomSkill: j['wr'] is num ? (j['wr'] as num).toDouble() : 60,
      showrunnerId: j['sr'] is num ? (j['sr'] as num).toInt() : 0,
      releaseStrategy: SeriesReleaseStrategy.fromId(j['rs'] is String ? j['rs'] as String : 'weekly'),
      phase: ProductionPhase.fromId(j['ph'] is String ? j['ph'] as String : 'development'),
      productionDaysLeft: j['dl'] is num ? (j['dl'] as num).toInt() : 42,
      premiereDay: j['pd'] is num ? (j['pd'] as num).toInt() : 0,
      quality: j['q'] is num ? (j['q'] as num).toDouble() : 60,
      hasSeasonCliffhanger: j['cl'] == true,
      characterArcQuality: j['arc'] is num ? (j['arc'] as num).toDouble() : 0.65,
      spentM: j['sp'] is num ? (j['sp'] as num).toDouble() : 0,
      revenueM: j['rev'] is num ? (j['rev'] as num).toDouble() : 0,
      seasonRetention: SimMath.clamp(j['ret'] is num ? (j['ret'] as num).toDouble() : 0.72, 0, 1),
      renewalDemand: SimMath.clamp(j['rd'] is num ? (j['rd'] as num).toDouble() : 0.5, 0, 1),
      completionRate: SimMath.clamp(j['comp'] is num ? (j['comp'] as num).toDouble() : 0.62, 0, 1),
      totalViewsM: j['tv'] is num ? (j['tv'] as num).toDouble() : 0,
      totalWatchHoursM: j['wh'] is num ? (j['wh'] as num).toDouble() : 0,
      subsDrivenM: j['sub'] is num ? (j['sub'] as num).toDouble() : 0,
      episodes: epsRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => EpisodeRecord.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
    );
  }
}

class SeriesEntity {
  SeriesEntity({
    required this.id,
    required this.ownerCompanyId,
    required this.title,
    required this.genreId,
    required this.format,
    this.language = 'English',
    this.targetPlatformId = 0, // 0 = unlicensed / open to sell
    this.status = 'active', // active, ended, cancelled, revived
    this.franchiseId = 0,
    this.parentMovieId = 0,
    this.buzz = 0.5,
    this.lifetimeViewsM = 0.0,
    this.lifetimeWatchHoursM = 0.0,
    this.lifetimeRevenueM = 0.0,
    this.lifetimeCostM = 0.0,
    this.awardsWinsCount = 0,
    List<int>? recurringCastIds,
    List<SeasonRecord>? seasons,
  })  : recurringCastIds = List.of(recurringCastIds ?? const []),
        seasons = List.of(seasons ?? const []);

  final int id;
  String ownerCompanyId;
  String title;
  String genreId;
  SeriesFormat format;
  String language;
  int targetPlatformId;
  String status;
  int franchiseId;
  int parentMovieId;
  double buzz; // 0..3
  double lifetimeViewsM;
  double lifetimeWatchHoursM;
  double lifetimeRevenueM;
  double lifetimeCostM;
  int awardsWinsCount;
  final List<int> recurringCastIds;
  final List<SeasonRecord> seasons;

  SeasonRecord? get currentSeason => seasons.isEmpty ? null : seasons.last;
  double get avgQuality => seasons.isEmpty
      ? 60.0
      : seasons.fold(0.0, (s, sn) => s + sn.quality) / seasons.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'own': ownerCompanyId,
        't': title,
        'g': genreId,
        'fmt': format.id,
        'lang': language,
        'plat': targetPlatformId,
        'st': status,
        'fr': franchiseId,
        'pm': parentMovieId,
        'bz': buzz,
        'lv': lifetimeViewsM,
        'lwh': lifetimeWatchHoursM,
        'lr': lifetimeRevenueM,
        'lc': lifetimeCostM,
        'aw': awardsWinsCount,
        'cast': recurringCastIds,
        'sn': seasons.map((s) => s.toJson()).toList(),
      };

  factory SeriesEntity.fromJson(Map<String, dynamic> j) {
    final snRaw = j['sn'] is List ? j['sn'] as List<dynamic> : const <dynamic>[];
    return SeriesEntity(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
      title: j['t'] is String ? j['t'] as String : 'Untitled Series',
      genreId: j['g'] is String ? j['g'] as String : 'drama',
      format: SeriesFormat.fromId(j['fmt'] is String ? j['fmt'] as String : 'multi_season'),
      language: j['lang'] is String ? j['lang'] as String : 'English',
      targetPlatformId: j['plat'] is num ? (j['plat'] as num).toInt() : 0,
      status: j['st'] is String ? j['st'] as String : 'active',
      franchiseId: j['fr'] is num ? (j['fr'] as num).toInt() : 0,
      parentMovieId: j['pm'] is num ? (j['pm'] as num).toInt() : 0,
      buzz: j['bz'] is num ? (j['bz'] as num).toDouble() : 0.5,
      lifetimeViewsM: j['lv'] is num ? (j['lv'] as num).toDouble() : 0,
      lifetimeWatchHoursM: j['lwh'] is num ? (j['lwh'] as num).toDouble() : 0,
      lifetimeRevenueM: j['lr'] is num ? (j['lr'] as num).toDouble() : 0,
      lifetimeCostM: j['lc'] is num ? (j['lc'] as num).toDouble() : 0,
      awardsWinsCount: j['aw'] is num ? (j['aw'] as num).toInt() : 0,
      recurringCastIds: j['cast'] is List
          ? (j['cast'] as List).whereType<num>().map((e) => e.toInt()).toList()
          : const [],
      seasons: snRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => SeasonRecord.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
    );
  }
}
