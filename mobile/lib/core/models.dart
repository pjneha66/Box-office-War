/// Save model for Box Office War. Every field is JSON-safe so a career can
/// move between autosave, manual slots and exported files without migrations.
library;

import 'dart:convert';
import 'data.dart';

double _d(dynamic v, [double fallback = 0]) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? fallback : fallback);
int _i(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);
String _s(dynamic v, [String fallback = '']) => v is String ? v : fallback;
bool _b(dynamic v, [bool fallback = false]) => v is bool ? v : fallback;
List<dynamic> _l(dynamic v) => v is List ? v : const [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.map((k, val) => MapEntry(k.toString(), val)) : <String, dynamic>{};
double _r1(double n) => (n * 10).round() / 10;

class Talent {
  Talent({
    required this.id,
    required this.name,
    required this.role,
    required this.skill,
    required this.power,
    required this.fee,
    this.genreFit = '',
    this.ability = '',
    this.abilityBlurb = '',
    this.abilityKnown = false,
    this.scandal = 0,
    this.pics = 0,
    this.bookedUntil = 0,
    this.booked = '',
    this.age = 30,
    this.contractFilms = 0,
    Map<String, double>? chem,
  }) : chem = Map.of(chem ?? const {});

  int id;
  String name, role, genreFit, ability, abilityBlurb, booked;
  double skill, power, fee, scandal;
  int pics, bookedUntil, age, contractFilms;
  bool abilityKnown;
  Map<String, double> chem;

  bool isFreeAt(int week) => bookedUntil < week;
  String get glyph => GameData.roleGlyph[role] ?? '🎭';

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'role': role, 'skill': skill, 'power': power, 'fee': fee, 'genreFit': genreFit,
        'ability': ability, 'abilityBlurb': abilityBlurb, 'abilityKnown': abilityKnown, 'scandal': scandal, 'pics': pics,
        'bookedUntil': bookedUntil, 'booked': booked, 'age': age, 'contractFilms': contractFilms, 'chem': chem,
      };

  factory Talent.fromJson(Map<String, dynamic> j) => Talent(
        id: _i(j['id']),
        name: _s(j['name']),
        role: _s(j['role'], 'actor'),
        skill: _d(j['skill'], 60),
        power: _d(j['power'], 2),
        fee: _d(j['fee'], 4),
        genreFit: _s(j['genreFit']),
        ability: _s(j['ability']),
        abilityBlurb: _s(j['abilityBlurb']),
        abilityKnown: _b(j['abilityKnown']),
        scandal: _d(j['scandal']),
        pics: _i(j['pics']),
        bookedUntil: _i(j['bookedUntil']),
        booked: _s(j['booked']),
        age: _i(j['age'], 30),
        contractFilms: _i(j['contractFilms']),
        chem: _m(j['chem']).map((k, v) => MapEntry(k, _d(v))),
      );
}

class Idea {
  Idea({
    required this.id,
    required this.title,
    required this.genre,
    required this.scale,
    required this.script,
    required this.rights,
    required this.blurb,
    this.theme = '',
    this.hot = false,
    this.owned = false,
    this.awareness = 0,
  });

  int id;
  String title, genre, scale, blurb, theme;
  double script, rights, awareness;
  bool hot, owned;

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'genre': genre, 'scale': scale, 'script': script, 'rights': rights, 'blurb': blurb,
        'theme': theme, 'hot': hot, 'owned': owned, 'awareness': awareness,
      };

  factory Idea.fromJson(Map<String, dynamic> j) => Idea(
        id: _i(j['id']),
        title: _s(j['title']),
        genre: _s(j['genre'], 'drama'),
        scale: _s(j['scale'], 'mid'),
        script: _d(j['script'], 60),
        rights: _d(j['rights'], 4),
        blurb: _s(j['blurb']),
        theme: _s(j['theme']),
        hot: _b(j['hot']),
        owned: _b(j['owned']),
        awareness: _d(j['awareness']),
      );
}

class Project {
  Project({
    required this.id,
    required this.title,
    required this.genre,
    required this.scale,
    required this.script,
    required this.blurb,
    required this.budget,
    required this.devCost,
    required this.preLen,
    required this.shootLen,
    required this.postLen,
    this.phase = 'pre',
    this.phaseWeek = 0,
    this.spent = 0,
    this.marketing = 0,
    this.marketingPaid = 0,
    this.awareness = 0,
    this.budget0 = 0,
    this.releaseWeek = 0,
    this.directorId = 0,
    this.writerId = 0,
    this.producerId = 0,
    List<int>? castIds,
    this.rating = 'PG-13',
    this.pattern = 'wide',
    this.rollout = 'day',
    this.window = 45,
    this.imax = false,
    this.premium = false,
    this.soundtrack = false,
    this.foreignLang = false,
    this.aiCast = false,
    this.aiScript = false,
    this.location = 'home',
    this.theme = '',
    this.plan = 'theatrical',
    this.franchiseName = '',
    this.sequelOf = 0,
    this.buzzBonus = 0,
    this.reshootBonus = 0,
    this.insured = false,
    this.tested = false,
    this.testScore = 0,
    this.coProdShare = 0,
    this.presales = 0,
    this.scriptPolish = false,
    this.releasePaid = false,
    this.awardsCampaign = false,
    this.festivalId = '',
    this.qualityOverall = 0,
    this.critic = 0,
    this.audience = 0,
  }) : castIds = List.of(castIds ?? const []);

  int id, phaseWeek, releaseWeek, directorId, writerId, producerId, sequelOf;
  String title, genre, scale, blurb, phase, rating, pattern, rollout, location, theme, plan, franchiseName, festivalId;
  double script, budget, budget0, devCost, spent, marketing, marketingPaid, awareness, buzzBonus, reshootBonus, testScore, coProdShare, presales;
  double qualityOverall, critic, audience;
  int preLen, shootLen, postLen, window;
  List<int> castIds;
  bool imax, premium, soundtrack, foreignLang, aiCast, aiScript, insured, tested, scriptPolish, releasePaid, awardsCampaign;
  int get totalWeeks => preLen + shootLen + postLen;
  bool get inProduction => phase == 'pre' || phase == 'shoot' || phase == 'post' || phase == 'reshoot';
  bool get isReady => phase == 'ready';
  double get totalCost => devCost + spent + marketing;

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'genre': genre, 'scale': scale, 'script': script, 'blurb': blurb, 'budget': budget, 'budget0': budget0, 'awareness': awareness,
        'devCost': devCost, 'preLen': preLen, 'shootLen': shootLen, 'postLen': postLen, 'phase': phase, 'phaseWeek': phaseWeek,
        'spent': spent, 'marketing': marketing, 'marketingPaid': marketingPaid, 'releaseWeek': releaseWeek,
        'directorId': directorId, 'writerId': writerId, 'producerId': producerId, 'castIds': castIds, 'rating': rating,
        'pattern': pattern, 'rollout': rollout, 'window': window, 'imax': imax, 'premium': premium, 'soundtrack': soundtrack,
        'foreignLang': foreignLang, 'aiCast': aiCast, 'aiScript': aiScript, 'location': location, 'theme': theme, 'plan': plan,
        'franchiseName': franchiseName, 'sequelOf': sequelOf, 'buzzBonus': buzzBonus, 'reshootBonus': reshootBonus,
        'insured': insured, 'tested': tested, 'testScore': testScore, 'coProdShare': coProdShare, 'presales': presales,
        'scriptPolish': scriptPolish, 'releasePaid': releasePaid, 'awardsCampaign': awardsCampaign, 'festivalId': festivalId,
        'qualityOverall': qualityOverall, 'critic': critic, 'audience': audience,
      };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: _i(j['id']),
        title: _s(j['title']),
        genre: _s(j['genre'], 'drama'),
        scale: _s(j['scale'], 'mid'),
        script: _d(j['script'], 60),
        blurb: _s(j['blurb']),
        budget: _d(j['budget'], 30),
        budget0: _d(j['budget0'], _d(j['budget'], 30)),
        awareness: _d(j['awareness']),
        devCost: _d(j['devCost'], 5),
        preLen: _i(j['preLen'], 4),
        shootLen: _i(j['shootLen'], 7),
        postLen: _i(j['postLen'], 6),
        phase: _s(j['phase'], 'pre'),
        phaseWeek: _i(j['phaseWeek']),
        spent: _d(j['spent']),
        marketing: _d(j['marketing']),
        marketingPaid: _d(j['marketingPaid']),
        releaseWeek: _i(j['releaseWeek']),
        directorId: _i(j['directorId']),
        writerId: _i(j['writerId']),
        producerId: _i(j['producerId']),
        castIds: _l(j['castIds']).map((e) => _i(e)).toList(),
        rating: _s(j['rating'], 'PG-13'),
        pattern: _s(j['pattern'], 'wide'),
        rollout: _s(j['rollout'], 'day'),
        window: _i(j['window'], 45),
        imax: _b(j['imax']),
        premium: _b(j['premium']),
        soundtrack: _b(j['soundtrack']),
        foreignLang: _b(j['foreignLang']),
        aiCast: _b(j['aiCast']),
        aiScript: _b(j['aiScript']),
        location: _s(j['location'], 'home'),
        theme: _s(j['theme']),
        plan: _s(j['plan'], 'theatrical'),
        franchiseName: _s(j['franchiseName']),
        sequelOf: _i(j['sequelOf']),
        buzzBonus: _d(j['buzzBonus']),
        reshootBonus: _d(j['reshootBonus']),
        insured: _b(j['insured']),
        tested: _b(j['tested']),
        testScore: _d(j['testScore']),
        coProdShare: _d(j['coProdShare']),
        presales: _d(j['presales']),
        scriptPolish: _b(j['scriptPolish']),
        releasePaid: _b(j['releasePaid']),
        awardsCampaign: _b(j['awardsCampaign']),
        festivalId: _s(j['festivalId']),
        qualityOverall: _d(j['qualityOverall']),
        critic: _d(j['critic']),
        audience: _d(j['audience']),
      );
}

class Review {
  const Review(this.name, this.outlet, this.score, this.quote);
  final String name, outlet, quote;
  final int score;
  bool get fresh => score >= 60;

  Map<String, dynamic> toJson() => {'n': name, 'o': outlet, 's': score, 'q': quote};
  factory Review.fromJson(Map<String, dynamic> j) => Review(_s(j['n']), _s(j['o']), _i(j['s']), _s(j['q']));
}

class WeekGross {
  const WeekGross(this.week, this.gross, this.rivals);
  final int week, rivals;
  final double gross;
  Map<String, dynamic> toJson() => {'w': week, 'g': gross, 'r': rivals};
  factory WeekGross.fromJson(Map<String, dynamic> j) => WeekGross(_i(j['w']), _d(j['g']), _i(j['r']));
}

class Film {
  Film({
    required this.id,
    required this.title,
    required this.genre,
    required this.scale,
    required this.releaseWeek,
    required this.year,
    required this.budget,
    required this.marketing,
    required this.totalCost,
    required this.quality,
    required this.critic,
    required this.audience,
    required this.opening,
    required this.expectedOpening,
    required this.decay,
    required this.legs,
    required this.franchiseName,
    this.streamingOriginal = false,
    this.inTheaters = true,
    this.soldTo = '',
    this.weeksOut = 1,
    this.dom = 0,
    this.intl = 0,
    this.ww = 0,
    this.studioRev = 0,
    this.profit = 0,
    this.piracyPenalty = 0,
    this.campaignLegs = 0,
    this.awardsCampaign = false,
    this.presales = 0,
    this.coProdShare = 0,
    Map<String, int>? levers,
    List<WeekGross>? weekly,
    List<Review>? reviews,
  })  : levers = Map.of(levers ?? const {}),
        weekly = List.of(weekly ?? const []),
        reviews = List.of(reviews ?? const []);

  int id, releaseWeek, year, weeksOut;
  String title, genre, scale, franchiseName, soldTo;
  double budget, marketing, totalCost, quality, critic, audience, opening, expectedOpening, decay, legs;
  double dom, intl, ww, studioRev, profit, piracyPenalty, campaignLegs, presales, coProdShare;
  bool streamingOriginal, inTheaters, awardsCampaign;
  Map<String, int> levers;
  List<WeekGross> weekly;
  List<Review> reviews;

  double get roi => totalCost <= 0 ? 0 : profit / totalCost;
  bool get hit => profit > totalCost * 0.35;
  double get freshness {
    if (reviews.isEmpty) return 0;
    return reviews.where((r) => r.fresh).length / reviews.length * 100;
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'genre': genre, 'scale': scale, 'releaseWeek': releaseWeek, 'year': year,
        'budget': budget, 'marketing': marketing, 'totalCost': totalCost, 'quality': quality, 'critic': critic,
        'audience': audience, 'opening': opening, 'expectedOpening': expectedOpening, 'decay': decay, 'legs': legs,
        'franchiseName': franchiseName, 'streamingOriginal': streamingOriginal, 'inTheaters': inTheaters, 'soldTo': soldTo,
        'weeksOut': weeksOut, 'dom': dom, 'intl': intl, 'ww': ww, 'studioRev': studioRev, 'profit': profit,
        'piracyPenalty': piracyPenalty, 'campaignLegs': campaignLegs, 'awardsCampaign': awardsCampaign, 'presales': presales, 'coProdShare': coProdShare, 'levers': levers,
        'weekly': weekly.map((w) => w.toJson()).toList(), 'reviews': reviews.map((r) => r.toJson()).toList(),
      };

  factory Film.fromJson(Map<String, dynamic> j) => Film(
        id: _i(j['id']),
        title: _s(j['title']),
        genre: _s(j['genre'], 'drama'),
        scale: _s(j['scale'], 'mid'),
        releaseWeek: _i(j['releaseWeek']),
        year: _i(j['year'], 1),
        budget: _d(j['budget']),
        marketing: _d(j['marketing']),
        totalCost: _d(j['totalCost']),
        quality: _d(j['quality'], 50),
        critic: _d(j['critic'], 50),
        audience: _d(j['audience'], 50),
        opening: _d(j['opening']),
        expectedOpening: _d(j['expectedOpening']),
        decay: _d(j['decay'], 0.5),
        legs: _d(j['legs'], 2),
        franchiseName: _s(j['franchiseName']),
        streamingOriginal: _b(j['streamingOriginal']),
        inTheaters: _b(j['inTheaters']),
        soldTo: _s(j['soldTo']),
        weeksOut: _i(j['weeksOut'], 1),
        dom: _d(j['dom']),
        intl: _d(j['intl']),
        ww: _d(j['ww']),
        studioRev: _d(j['studioRev']),
        profit: _d(j['profit']),
        piracyPenalty: _d(j['piracyPenalty']),
        campaignLegs: _d(j['campaignLegs']),
        awardsCampaign: _b(j['awardsCampaign']),
        presales: _d(j['presales']),
        coProdShare: _d(j['coProdShare']),
        levers: _m(j['levers']).map((k, v) => MapEntry(k, _i(v))),
        weekly: _l(j['weekly']).map((e) => WeekGross.fromJson(_m(e))).toList(),
        reviews: _l(j['reviews']).map((e) => Review.fromJson(_m(e))).toList(),
      );
}

class SeriesShow {
  SeriesShow({
    required this.id,
    required this.title,
    required this.genre,
    required this.formatId,
    required this.platformId,
    required this.episodes,
    required this.episodeCost,
    required this.quality,
    this.phase = 'dev',
    this.weeksLeft = 3,
    this.airWeeks = 0,
    this.seasons = 0,
    this.season = 1,
    this.totalViewers = 0,
    this.buzz = 0,
    this.revenue = 0,
    this.dealValue = 0,
  });

  int id, episodes, weeksLeft, airWeeks, seasons, season;
  String title, genre, formatId, platformId, phase;
  double episodeCost, quality, totalViewers, buzz, revenue, dealValue;
  double get seasonCost => episodeCost * episodes;

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'genre': genre, 'formatId': formatId, 'platformId': platformId, 'episodes': episodes,
        'episodeCost': episodeCost, 'quality': quality, 'phase': phase, 'weeksLeft': weeksLeft, 'airWeeks': airWeeks,
        'seasons': seasons, 'season': season, 'totalViewers': totalViewers, 'buzz': buzz, 'revenue': revenue, 'dealValue': dealValue,
      };

  factory SeriesShow.fromJson(Map<String, dynamic> j) => SeriesShow(
        id: _i(j['id']),
        title: _s(j['title']),
        genre: _s(j['genre'], 'drama'),
        formatId: _s(j['formatId'], 'standard'),
        platformId: _s(j['platformId'], 'streamflix'),
        episodes: _i(j['episodes'], 8),
        episodeCost: _d(j['episodeCost'], 3),
        quality: _d(j['quality'], 55),
        phase: _s(j['phase'], 'dev'),
        weeksLeft: _i(j['weeksLeft'], 3),
        airWeeks: _i(j['airWeeks']),
        seasons: _i(j['seasons']),
        season: _i(j['season'], 1),
        totalViewers: _d(j['totalViewers']),
        buzz: _d(j['buzz']),
        revenue: _d(j['revenue']),
        dealValue: _d(j['dealValue']),
      );
}

class GameProject {
  GameProject({
    required this.id,
    required this.title,
    required this.genre,
    required this.platformId,
    required this.devHouse,
    required this.totalWeeks,
    required this.weeksLeft,
    required this.budget,
    required this.quality,
    this.phase = 'dev',
    this.spent = 0,
    this.score = 0,
    this.revenue = 0,
    this.weeklySales = 0,
    this.weeksOut = 0,
    this.units = 0,
  });

  int id, totalWeeks, weeksLeft, weeksOut, units;
  String title, genre, platformId, devHouse, phase;
  double budget, quality, spent, score, revenue, weeklySales;

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'genre': genre, 'platformId': platformId, 'devHouse': devHouse, 'totalWeeks': totalWeeks,
        'weeksLeft': weeksLeft, 'budget': budget, 'quality': quality, 'phase': phase, 'spent': spent, 'score': score,
        'revenue': revenue, 'weeklySales': weeklySales, 'weeksOut': weeksOut, 'units': units,
      };

  factory GameProject.fromJson(Map<String, dynamic> j) => GameProject(
        id: _i(j['id']),
        title: _s(j['title']),
        genre: _s(j['genre'], 'action'),
        platformId: _s(j['platformId'], 'pc'),
        devHouse: _s(j['devHouse'], 'inhouse'),
        totalWeeks: _i(j['totalWeeks'], 12),
        weeksLeft: _i(j['weeksLeft'], 12),
        budget: _d(j['budget'], 10),
        quality: _d(j['quality'], 60),
        phase: _s(j['phase'], 'dev'),
        spent: _d(j['spent']),
        score: _d(j['score']),
        revenue: _d(j['revenue']),
        weeklySales: _d(j['weeklySales']),
        weeksOut: _i(j['weeksOut']),
        units: _i(j['units']),
      );
}

class RivalRelease {
  RivalRelease({required this.title, required this.genre, required this.scale, required this.week, required this.opening, required this.weeksOut, required this.alive});
  String title, genre, scale;
  int week, weeksOut;
  double opening;
  bool alive;
  double get grossNow => weeksOut <= 0 ? 0 : opening * _pow(0.55, weeksOut - 1);
  double _pow(double x, int e) {
    var r = 1.0;
    for (var i = 0; i < e; i++) {
      r *= x;
    }
    return r;
  }

  Map<String, dynamic> toJson() => {'title': title, 'genre': genre, 'scale': scale, 'week': week, 'opening': opening, 'weeksOut': weeksOut, 'alive': alive};
  factory RivalRelease.fromJson(Map<String, dynamic> j) => RivalRelease(
        title: _s(j['title']), genre: _s(j['genre'], 'action'), scale: _s(j['scale'], 'mid'), week: _i(j['week']),
        opening: _d(j['opening']), weeksOut: _i(j['weeksOut']), alive: _b(j['alive'], true),
      );
}

class RivalStudio {
  RivalStudio({required this.name, required this.glyph, required this.style, required this.blurb, required this.aggression, this.ytd = 0, this.lastOpening = 0, List<RivalRelease>? slate}) : slate = List.of(slate ?? const []);
  String name, glyph, style, blurb;
  double aggression, ytd, lastOpening;
  List<RivalRelease> slate;

  Map<String, dynamic> toJson() => {'name': name, 'glyph': glyph, 'style': style, 'blurb': blurb, 'aggression': aggression, 'ytd': ytd, 'lastOpening': lastOpening, 'slate': slate.map((s) => s.toJson()).toList()};
  factory RivalStudio.fromJson(Map<String, dynamic> j) => RivalStudio(
        name: _s(j['name']), glyph: _s(j['glyph'], '🎬'), style: _s(j['style'], 'balanced'), blurb: _s(j['blurb']),
        aggression: _d(j['aggression'], 0.7), ytd: _d(j['ytd']), lastOpening: _d(j['lastOpening']),
        slate: _l(j['slate']).map((e) => RivalRelease.fromJson(_m(e))).toList(),
      );
}

class Franchise {
  Franchise({required this.name, required this.genre, this.entries = 0, this.fatigue = 0, this.bestGross = 0});
  String name, genre;
  int entries;
  double fatigue, bestGross;
  double get heat => (1.35 - fatigue * 0.3).clamp(0.65, 1.35);

  Map<String, dynamic> toJson() => {'name': name, 'genre': genre, 'entries': entries, 'fatigue': fatigue, 'bestGross': bestGross};
  factory Franchise.fromJson(Map<String, dynamic> j) => Franchise(name: _s(j['name']), genre: _s(j['genre'], 'action'), entries: _i(j['entries']), fatigue: _d(j['fatigue']), bestGross: _d(j['bestGross']));
}

class NewsItem {
  const NewsItem(this.week, this.text, this.kind);
  final int week;
  final String text, kind;
  Map<String, dynamic> toJson() => {'w': week, 't': text, 'k': kind};
  factory NewsItem.fromJson(Map<String, dynamic> j) => NewsItem(_i(j['w']), _s(j['t']), _s(j['k']));
}

class LedgerSnap {
  const LedgerSnap(this.week, this.cats, this.net);
  final int week;
  final Map<String, double> cats;
  final double net;
  Map<String, dynamic> toJson() => {'w': week, 'c': cats, 'n': net};
  factory LedgerSnap.fromJson(Map<String, dynamic> j) => LedgerSnap(_i(j['w']), _m(j['c']).map((k, v) => MapEntry(k, _d(v))), _d(j['n']));
}

class CrisisState {
  CrisisState({required this.templateId, required this.week, this.projectId = 0});
  String templateId;
  int week, projectId;
  Map<String, dynamic> toJson() => {'id': templateId, 'w': week, 'p': projectId};
  factory CrisisState.fromJson(Map<String, dynamic> j) => CrisisState(templateId: _s(j['id']), week: _i(j['w']), projectId: _i(j['p']));
}

class FestivalEntry {
  FestivalEntry({required this.id, required this.festivalId, required this.title, required this.genre, required this.quality, required this.week, this.filmId = 0, this.won = false, this.resolved = false, this.prize = 0});
  int id, week, filmId;
  String festivalId, title, genre;
  double quality, prize;
  bool won, resolved;
  Map<String, dynamic> toJson() => {'id': id, 'f': festivalId, 't': title, 'g': genre, 'q': quality, 'w': week, 'film': filmId, 'won': won, 'done': resolved, 'prize': prize};
  factory FestivalEntry.fromJson(Map<String, dynamic> j) => FestivalEntry(
        id: _i(j['id']), festivalId: _s(j['f']), title: _s(j['t']), genre: _s(j['g']), quality: _d(j['q']), week: _i(j['w']),
        filmId: _i(j['film']), won: _b(j['won']), resolved: _b(j['done']), prize: _d(j['prize']),
      );
}

class BoardMember {
  BoardMember({required this.name, required this.trait, required this.hawk, required this.approval});
  String name, trait;
  bool hawk;
  double approval;
  Map<String, dynamic> toJson() => {'n': name, 't': trait, 'h': hawk, 'a': approval};
  factory BoardMember.fromJson(Map<String, dynamic> j) => BoardMember(name: _s(j['n']), trait: _s(j['t']), hawk: _b(j['h']), approval: _d(j['a'], 55));
}

class StockState {
  StockState({this.public = false, this.shares = 0, this.price = 0, this.prevPrice = 0, this.quarterNet = 0, List<double>? history}) : history = List.of(history ?? const []);
  bool public;
  double shares, price, prevPrice, quarterNet;
  List<double> history;
  double get marketCap => shares * price;
  Map<String, dynamic> toJson() => {'public': public, 'shares': shares, 'price': price, 'prevPrice': prevPrice, 'quarterNet': quarterNet, 'history': history};
  factory StockState.fromJson(Map<String, dynamic> j) => StockState(public: _b(j['public']), shares: _d(j['shares']), price: _d(j['price']), prevPrice: _d(j['prevPrice']), quarterNet: _d(j['quarterNet']), history: _l(j['history']).map((e) => _d(e)).toList());
}

class GameState {
  GameState({
    required this.studioName,
    required this.archId,
    required this.scenario,
    required this.difficulty,
    required this.cash,
    required this.debt,
    required this.rep,
    required this.overhead,
    required this.flopPenalty,
    required this.devBonus,
    required List<Talent> talent,
    required List<Idea> ideas,
    required List<RivalStudio> rivals,
    required List<BoardMember> board,
    required this.stock,
    this.week = 1,
    this.sandbox = false,
    this.over = '',
    this.overBody = '',
    this.weeksInDebt = 0,
    this.nextId = 1000,
    this.inflation = 1.0,
    this.piracy = 18,
    this.prevCash = 0,
    List<Project>? projects,
    List<Film>? films,
    List<SeriesShow>? series,
    List<GameProject>? games,
    List<Franchise>? franchises,
    Map<String, int>? assets,
    Map<String, double>? weekTx,
    List<LedgerSnap>? txHistory,
    List<NewsItem>? news,
    List<FestivalEntry>? festivalEntries,
    List<String>? awards,
    Map<String, double>? trends,
    List<int>? campaignFilmIds,
    this.pendingCrisis,
    this.boardApproval = 55,
    this.statsFilms = 0,
    this.statsSeries = 0,
    this.statsGames = 0,
    this.totalWW = 0,
    this.totalProfit = 0,
    this.hits = 0,
    this.flops = 0,
    this.bestOpening = 0,
    this.fans = 30,
    this.buzz = 0,
    this.lastBondWeek = -99,
    this.lastSeenWeek = 1,
    this.lastSavedAt = 0,
    this.sound = true,
    this.haptics = true,
    this.themeId = 'frontpage',
    this.tutorialStep = 0,
    this.scenarioWon = false,
    this.seed = 'BOW',
    this.overTitle = 'Career over',
  })  : projects = List.of(projects ?? const []),
        films = List.of(films ?? const []),
        series = List.of(series ?? const []),
        games = List.of(games ?? const []),
        franchises = List.of(franchises ?? const []),
        assets = Map.of(assets ?? const {}),
        weekTx = Map.of(weekTx ?? const {}),
        txHistory = List.of(txHistory ?? const []),
        news = List.of(news ?? const []),
        festivalEntries = List.of(festivalEntries ?? const []),
        awards = List.of(awards ?? const []),
        trends = Map.of(trends ?? const {}),
        campaignFilmIds = List.of(campaignFilmIds ?? const []),
        talent = List.of(talent),
        ideas = List.of(ideas),
        rivals = List.of(rivals),
        board = List.of(board);

  int week, nextId, weeksInDebt, statsFilms, statsSeries, statsGames, hits, flops, lastBondWeek, lastSeenWeek, tutorialStep;
  int lastSavedAt;
  String studioName, archId, scenario, difficulty, over, overBody, overTitle, seed, themeId;
  double cash, debt, rep, overhead, flopPenalty, devBonus, inflation, piracy, prevCash;
  double boardApproval, totalWW, totalProfit, bestOpening, fans, buzz;
  bool sandbox, sound, haptics, scenarioWon;
  List<Talent> talent;
  List<Idea> ideas;
  List<Project> projects;
  List<Film> films;
  List<SeriesShow> series;
  List<GameProject> games;
  List<RivalStudio> rivals;
  List<Franchise> franchises;
  List<BoardMember> board;
  StockState stock;
  Map<String, int> assets;
  Map<String, double> weekTx;
  List<LedgerSnap> txHistory;
  List<NewsItem> news;
  List<FestivalEntry> festivalEntries;
  List<String> awards;
  Map<String, double> trends;
  List<int> campaignFilmIds;
  CrisisState? pendingCrisis;

  bool get isOver => over.isNotEmpty;
  double get netWorth => cash - debt + stock.marketCap + libraryValue;
  double get libraryValue => films.fold(0.0, (s, f) => s + (f.ww * 0.04).clamp(0, 25)) + assets.entries.fold(0.0, (s, e) => s + (GameData.asset(e.key)?.costAt(0) ?? 0) * e.value * 0.45);
  int get year => (week - 1) ~/ 52 + 1;
  int get weekOfYear => (week - 1) % 52 + 1;
  int get unread => news.where((n) => n.week > lastSeenWeek).length;

  List<Project> get activeProjects => projects.where((p) => p.inProduction || p.isReady).toList();
  List<Film> get runningFilms => films.where((f) => f.inTheaters).toList();

  int newId() => nextId++;

  String weekLabel(int w) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const starts = [0, 4, 8, 13, 17, 22, 26, 30, 35, 39, 44, 48];
    final woy = (w - 1) % 52;
    var m = 0;
    for (var i = 0; i < starts.length; i++) {
      if (woy >= starts[i]) m = i;
    }
    return '${months[m]} Y${(w - 1) ~/ 52 + 1} W$woy';
  }

  bool isHolidayWeek([int? w]) {
    final idx = ((w ?? week) - 1) % 52;
    return idx >= 43; // Nov–Dec corridor
  }

  double seasonOf([int? w]) {
    final idx = ((w ?? week) - 1) % 52;
    const seasons = [0.80, 0.80, 0.95, 1.00, 1.18, 1.15, 1.20, 0.98, 0.85, 1.02, 1.28, 1.32];
    const starts = [0, 4, 8, 13, 17, 22, 26, 30, 35, 39, 44, 48];
    var m = 0;
    for (var i = 0; i < starts.length; i++) {
      if (idx >= starts[i]) m = i;
    }
    return seasons[m];
  }

  int assetLevel(String id) => assets[id] ?? 0;

  Talent? talentById(int id) {
    for (final t in talent) {
      if (t.id == id) return t;
    }
    return null;
  }

  Project? projectById(int id) {
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  Film? filmById(int id) {
    for (final f in films) {
      if (f.id == id) return f;
    }
    return null;
  }

  String toJsonString() => jsonEncode(toJson());

  Map<String, dynamic> toJson() => {
        'v': 1, 'week': week, 'studioName': studioName, 'archId': archId, 'scenario': scenario, 'difficulty': difficulty,
        'cash': cash, 'debt': debt, 'rep': rep, 'overhead': overhead, 'flopPenalty': flopPenalty, 'devBonus': devBonus,
        'inflation': inflation, 'piracy': piracy, 'prevCash': prevCash, 'sandbox': sandbox, 'over': over, 'overBody': overBody,
        'overTitle': overTitle, 'weeksInDebt': weeksInDebt, 'nextId': nextId, 'seed': seed, 'tutorialStep': tutorialStep,
        'statsFilms': statsFilms, 'statsSeries': statsSeries, 'statsGames': statsGames, 'totalWW': totalWW,
        'totalProfit': totalProfit, 'hits': hits, 'flops': flops, 'bestOpening': bestOpening, 'fans': fans, 'buzz': buzz,
        'lastBondWeek': lastBondWeek, 'lastSeenWeek': lastSeenWeek, 'lastSavedAt': lastSavedAt, 'sound': sound,
        'haptics': haptics, 'themeId': themeId, 'boardApproval': boardApproval, 'scenarioWon': scenarioWon,
        'talent': talent.map((e) => e.toJson()).toList(), 'ideas': ideas.map((e) => e.toJson()).toList(),
        'projects': projects.map((e) => e.toJson()).toList(), 'films': films.map((e) => e.toJson()).toList(),
        'series': series.map((e) => e.toJson()).toList(), 'games': games.map((e) => e.toJson()).toList(),
        'rivals': rivals.map((e) => e.toJson()).toList(), 'franchises': franchises.map((e) => e.toJson()).toList(),
        'board': board.map((e) => e.toJson()).toList(), 'stock': stock.toJson(), 'assets': assets, 'weekTx': weekTx,
        'txHistory': txHistory.map((e) => e.toJson()).toList(), 'news': news.map((e) => e.toJson()).toList(),
        'festivalEntries': festivalEntries.map((e) => e.toJson()).toList(), 'awards': awards, 'trends': trends,
        'campaignFilmIds': campaignFilmIds, 'pendingCrisis': pendingCrisis?.toJson(),
      };

  static GameState empty() => GameState(
        studioName: 'New Studio', archId: 'producer', scenario: 'standard', difficulty: 'normal', cash: 130, debt: 0, rep: 28,
        overhead: 0.9, flopPenalty: 1, devBonus: 2, talent: const [], ideas: const [], rivals: const [], board: const [], stock: StockState(),
      );

  factory GameState.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) from) => _l(j[key]).map((e) => from(_m(e))).toList();
    return GameState(
      studioName: _s(j['studioName'], 'New Studio'), archId: _s(j['archId'], 'producer'), scenario: _s(j['scenario'], 'standard'),
      difficulty: _s(j['difficulty'], 'normal'), cash: _d(j['cash'], 130), debt: _d(j['debt']), rep: _d(j['rep'], 28),
      overhead: _d(j['overhead'], 0.9), flopPenalty: _d(j['flopPenalty'], 1), devBonus: _d(j['devBonus'], 2),
      inflation: _d(j['inflation'], 1), piracy: _d(j['piracy'], 18), prevCash: _d(j['prevCash']), sandbox: _b(j['sandbox']),
      over: _s(j['over']), overBody: _s(j['overBody']), overTitle: _s(j['overTitle'], 'Career over'), weeksInDebt: _i(j['weeksInDebt']),
      nextId: _i(j['nextId'], 1000), seed: _s(j['seed'], 'BOW'), tutorialStep: _i(j['tutorialStep']), week: _i(j['week'], 1),
      statsFilms: _i(j['statsFilms']), statsSeries: _i(j['statsSeries']), statsGames: _i(j['statsGames']),
      totalWW: _d(j['totalWW']), totalProfit: _d(j['totalProfit']), hits: _i(j['hits']), flops: _i(j['flops']),
      bestOpening: _d(j['bestOpening']), fans: _d(j['fans'], 30), buzz: _d(j['buzz']), lastBondWeek: _i(j['lastBondWeek'], -99),
      lastSeenWeek: _i(j['lastSeenWeek'], 1), lastSavedAt: _i(j['lastSavedAt']), sound: _b(j['sound'], true),
      haptics: _b(j['haptics'], true), themeId: _s(j['themeId'], 'frontpage'), boardApproval: _d(j['boardApproval'], 55), scenarioWon: _b(j['scenarioWon']),
      talent: list('talent', Talent.fromJson), ideas: list('ideas', Idea.fromJson), projects: list('projects', Project.fromJson),
      films: list('films', Film.fromJson), series: list('series', SeriesShow.fromJson), games: list('games', GameProject.fromJson),
      rivals: list('rivals', RivalStudio.fromJson), franchises: list('franchises', Franchise.fromJson),
      board: list('board', BoardMember.fromJson),
      stock: j['stock'] == null ? StockState() : StockState.fromJson(_m(j['stock'])),
      assets: _m(j['assets']).map((k, v) => MapEntry(k, _i(v))), weekTx: _m(j['weekTx']).map((k, v) => MapEntry(k, _d(v))),
      txHistory: list('txHistory', LedgerSnap.fromJson), news: list('news', NewsItem.fromJson),
      festivalEntries: list('festivalEntries', FestivalEntry.fromJson), awards: _l(j['awards']).map((e) => _s(e)).toList(),
      trends: _m(j['trends']).map((k, v) => MapEntry(k, _d(v, 1))), campaignFilmIds: _l(j['campaignFilmIds']).map((e) => _i(e)).toList(),
      pendingCrisis: j['pendingCrisis'] == null ? null : CrisisState.fromJson(_m(j['pendingCrisis'])),
    );
  }
}

/// Rounds a value to one decimal and exposes it as a double.
double r1(double n) => _r1(n);
