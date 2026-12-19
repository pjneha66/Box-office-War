/// Franchises & Cinematic Universes with canon tracking, fanbase growth,
/// continuity, oversaturation fatigue, dormancy recovery, and shared rights.
library;

import '../core/math_utils.dart';

class FranchiseEntity {
  FranchiseEntity({
    required this.id,
    required this.name,
    required this.ownerCompanyId,
    required this.primaryGenreId,
    this.isSharedUniverse = false,
    this.fanbaseScore = 40.0, // 0..100
    this.continuityScore = 80.0, // 0..100
    this.fatigue = 0.0, // 0..1.5 (oversaturation hurts!)
    this.commercialValueM = 20.0,
    this.lastReleaseDay = 0,
    this.entriesCount = 0,
    this.totalGrossM = 0.0,
    this.visualSeed = 0,
    this.rebootStyleIndex = 0,
    Map<String, double>? ownershipShares,
    List<int>? canonContentIds,
  })  : ownershipShares = Map.of(ownershipShares ?? {ownerCompanyId: 1.0}),
        canonContentIds = List.of(canonContentIds ?? const []);

  final int id;
  String name;
  String ownerCompanyId;
  String primaryGenreId;
  bool isSharedUniverse;
  double fanbaseScore;
  double continuityScore;
  double fatigue;
  double commercialValueM;
  int lastReleaseDay;
  int entriesCount;
  double totalGrossM;
  int visualSeed;
  int rebootStyleIndex;
  final Map<String, double> ownershipShares; // companyId -> 0..1
  final List<int> canonContentIds;

  /// Effective commercial multiplier from fanbase vs oversaturation fatigue.
  double get boxOfficeMultiplier => SimMath.clamp(
      0.85 + (fanbaseScore / 100.0) * 0.55 - fatigue * 0.28 + (continuityScore - 70.0) * 0.002,
      0.62,
      1.65);

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'own': ownerCompanyId,
        'g': primaryGenreId,
        'uni': isSharedUniverse,
        'fan': fanbaseScore,
        'cont': continuityScore,
        'fat': fatigue,
        'val': commercialValueM,
        'last': lastReleaseDay,
        'ec': entriesCount,
        'tot': totalGrossM,
        'vs': visualSeed,
        'rsi': rebootStyleIndex,
        'shares': ownershipShares,
        'canon': canonContentIds,
      };

  factory FranchiseEntity.fromJson(Map<String, dynamic> j) {
    final sharesRaw = j['shares'] is Map ? j['shares'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return FranchiseEntity(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      name: j['n'] is String ? j['n'] as String : 'Franchise',
      ownerCompanyId: j['own'] is String ? j['own'] as String : 'player',
      primaryGenreId: j['g'] is String ? j['g'] as String : 'action',
      isSharedUniverse: j['uni'] == true,
      fanbaseScore: SimMath.clamp(j['fan'] is num ? (j['fan'] as num).toDouble() : 40, 0, 100),
      continuityScore: SimMath.clamp(j['cont'] is num ? (j['cont'] as num).toDouble() : 80, 0, 100),
      fatigue: SimMath.clamp(j['fat'] is num ? (j['fat'] as num).toDouble() : 0, 0, 1.5),
      commercialValueM: j['val'] is num ? (j['val'] as num).toDouble() : 20,
      lastReleaseDay: j['last'] is num ? (j['last'] as num).toInt() : 0,
      entriesCount: j['ec'] is num ? (j['ec'] as num).toInt() : 0,
      totalGrossM: j['tot'] is num ? (j['tot'] as num).toDouble() : 0,
      visualSeed: j['vs'] is num ? (j['vs'] as num).toInt() : 0,
      rebootStyleIndex: j['rsi'] is num ? (j['rsi'] as num).toInt() : 0,
      ownershipShares: sharesRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toDouble() : 0.0)),
      canonContentIds: j['canon'] is List
          ? (j['canon'] as List).whereType<num>().map((e) => e.toInt()).toList()
          : const [],
    );
  }
}
