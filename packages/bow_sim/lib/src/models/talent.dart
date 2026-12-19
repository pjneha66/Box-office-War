/// Persistent talent career model (actors, directors, writers, crew, showrunners).
library;

import '../core/math_utils.dart';
import 'enums.dart';

class FilmographyCredit {
  FilmographyCredit({
    required this.contentId,
    required this.title,
    required this.year,
    required this.role,
    required this.quality,
    required this.grossOrViewsM,
    required this.wonAward,
  });

  final int contentId;
  final String title;
  final int year;
  final String role;
  final double quality;
  final double grossOrViewsM;
  final bool wonAward;

  Map<String, dynamic> toJson() => {
        'id': contentId,
        't': title,
        'y': year,
        'r': role,
        'q': quality,
        'g': grossOrViewsM,
        'a': wonAward,
      };

  factory FilmographyCredit.fromJson(Map<String, dynamic> j) =>
      FilmographyCredit(
        contentId: j['id'] is num ? (j['id'] as num).toInt() : 0,
        title: j['t'] is String ? j['t'] as String : '',
        year: j['y'] is num ? (j['y'] as num).toInt() : 2025,
        role: j['r'] is String ? j['r'] as String : '',
        quality: j['q'] is num ? (j['q'] as num).toDouble() : 50,
        grossOrViewsM: j['g'] is num ? (j['g'] as num).toDouble() : 0,
        wonAward: j['a'] == true,
      );
}

class TalentMember {
  TalentMember({
    required this.id,
    required this.name,
    required this.role,
    required this.age,
    required this.skill,
    required this.popularity,
    required this.starPower,
    required this.reputation,
    required this.salaryM,
    this.homeMarketId = 'us_ca',
    this.language = 'English',
    this.genreCompatibility = const {},
    this.bookedUntilDay = 0,
    this.bookedProjectTitle = '',
    this.fatigue = 0.0,
    this.contractedCompanyId = '',
    this.contractProjectsLeft = 0,
    this.profitShareRate = 0.0,
    this.careerEarningsM = 0.0,
    this.awardsCount = 0,
    this.retired = false,
    this.retiredYear = 0,
    this.agencyId = 'crest_talent',
    this.trait = '',
    this.injuryDaysLeft = 0,
    this.careerStateLabel = '',
    this.identitySeed = 0,
    Map<String, double>? relationships,
    List<FilmographyCredit>? filmography,
  })  : relationships = Map.of(relationships ?? const {}),
        filmography = List.of(filmography ?? const []);

  final int id;
  String name;
  TalentRole role;
  int age;
  double skill; // 10..100
  double popularity; // 5..100
  double starPower; // 0.5..10.0 drawing power
  double reputation; // 10..100
  double salaryM; // baseline per-project fee in $M
  String homeMarketId;
  String language;
  Map<String, double> genreCompatibility; // genreId -> 0.7..1.35
  int bookedUntilDay;
  String bookedProjectTitle;
  double fatigue; // 0..100
  String contractedCompanyId;
  int contractProjectsLeft;
  double profitShareRate; // 0..0.15
  double careerEarningsM;
  int awardsCount;
  bool retired;
  int retiredYear;
  String agencyId;
  String trait;
  int injuryDaysLeft;
  String careerStateLabel;
  int identitySeed;
  final Map<String, double> relationships; // key: talentId or companyId -> -100..100
  final List<FilmographyCredit> filmography;

  bool isAvailableOn(int dayIndex) => !retired && bookedUntilDay < dayIndex;

  double fitForGenre(String genreId) =>
      SimMath.clamp(genreCompatibility[genreId] ?? 1.0, 0.7, 1.35);

  /// Effective fee accounting for scale, fatigue/demand, and multi-picture discount.
  double quoteFee({
    required double scaleMultiplier,
    String? companyId,
  }) {
    final base = salaryM * scaleMultiplier;
    final discount = (companyId != null &&
            companyId.isNotEmpty &&
            contractedCompanyId == companyId &&
            contractProjectsLeft > 0)
        ? 0.65
        : 1.0;
    return SimMath.round2(SimMath.clamp(base * discount, 0.15, 65.0));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.id,
        'age': age,
        'skill': skill,
        'pop': popularity,
        'power': starPower,
        'rep': reputation,
        'sal': salaryM,
        'mkt': homeMarketId,
        'lang': language,
        'gFit': genreCompatibility,
        'booked': bookedUntilDay,
        'bookedTitle': bookedProjectTitle,
        'fat': fatigue,
        'cComp': contractedCompanyId,
        'cLeft': contractProjectsLeft,
        'profRate': profitShareRate,
        'earn': careerEarningsM,
        'awards': awardsCount,
        'ret': retired,
        'retY': retiredYear,
        'ag': agencyId,
        'trait': trait,
        'inj': injuryDaysLeft,
        'cst': careerStateLabel,
        'idS': identitySeed,
        'rel': relationships,
        'credits': filmography.map((c) => c.toJson()).toList(),
      };

  factory TalentMember.fromJson(Map<String, dynamic> j) {
    final gFitRaw = j['gFit'] is Map ? j['gFit'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final relRaw = j['rel'] is Map ? j['rel'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final creditsRaw = j['credits'] is List ? j['credits'] as List<dynamic> : const <dynamic>[];
    return TalentMember(
      id: j['id'] is num ? (j['id'] as num).toInt() : 0,
      name: j['name'] is String ? j['name'] as String : 'Unknown',
      role: TalentRole.fromId(j['role'] is String ? j['role'] as String : 'lead_actor'),
      age: j['age'] is num ? (j['age'] as num).toInt() : 32,
      skill: SimMath.clamp(j['skill'] is num ? (j['skill'] as num).toDouble() : 60, 10, 100),
      popularity: SimMath.clamp(j['pop'] is num ? (j['pop'] as num).toDouble() : 45, 5, 100),
      starPower: SimMath.clamp(j['power'] is num ? (j['power'] as num).toDouble() : 2.5, 0.2, 10),
      reputation: SimMath.clamp(j['rep'] is num ? (j['rep'] as num).toDouble() : 50, 10, 100),
      salaryM: SimMath.clamp(j['sal'] is num ? (j['sal'] as num).toDouble() : 2.0, 0.1, 80),
      homeMarketId: j['mkt'] is String ? j['mkt'] as String : 'us_ca',
      language: j['lang'] is String ? j['lang'] as String : 'English',
      genreCompatibility: gFitRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toDouble() : 1.0)),
      bookedUntilDay: j['booked'] is num ? (j['booked'] as num).toInt() : 0,
      bookedProjectTitle: j['bookedTitle'] is String ? j['bookedTitle'] as String : '',
      fatigue: SimMath.clamp(j['fat'] is num ? (j['fat'] as num).toDouble() : 0, 0, 100),
      contractedCompanyId: j['cComp'] is String ? j['cComp'] as String : '',
      contractProjectsLeft: j['cLeft'] is num ? (j['cLeft'] as num).toInt() : 0,
      profitShareRate: SimMath.clamp(j['profRate'] is num ? (j['profRate'] as num).toDouble() : 0, 0, 0.20),
      careerEarningsM: j['earn'] is num ? (j['earn'] as num).toDouble() : 0,
      awardsCount: j['awards'] is num ? (j['awards'] as num).toInt() : 0,
      retired: j['ret'] == true,
      retiredYear: j['retY'] is num ? (j['retY'] as num).toInt() : 0,
      agencyId: j['ag'] is String ? j['ag'] as String : 'crest_talent',
      trait: j['trait'] is String ? j['trait'] as String : '',
      injuryDaysLeft: j['inj'] is num ? (j['inj'] as num).toInt() : 0,
      careerStateLabel: j['cst'] is String ? j['cst'] as String : '',
      identitySeed: j['idS'] is num ? (j['idS'] as num).toInt() : 0,
      relationships: relRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toDouble() : 0)),
      filmography: creditsRaw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => FilmographyCredit.fromJson(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList(),
    );
  }
}
