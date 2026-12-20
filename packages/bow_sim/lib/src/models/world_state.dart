/// Root serialized state for the entire Box Office War v50 simulation world.
/// Uses bounded histories and fast entity lookup indexes for 25–50+ year runs.
library;

import '../core/calendar.dart';
import '../core/ids.dart';
import '../core/rng.dart';
import '../data/name_pools.dart';
import 'company.dart';
import 'content_lifecycle_models.dart';
import 'empire_models.dart';
import 'enums.dart';
import 'events_awards.dart';
import 'franchise.dart';
import 'movie.dart';
import 'ott.dart';
import 'rights.dart';
import 'series.dart';
import 'talent.dart';
import 'v51_models.dart';
import 'v52_models.dart';
import 'v61_models.dart';
import 'v62_models.dart';
import 'v70_models.dart';

class ScreenplayOpportunity {
  ScreenplayOpportunity({
    required this.id,
    required this.title,
    required this.genreId,
    required this.subgenre,
    required this.themeId,
    required this.scale,
    required this.sourceType,
    required this.scriptQuality,
    required this.rightsCostM,
    required this.language,
    required this.homeMarketId,
    required this.logline,
    required this.expiresDay,
    this.ownedByPlayer = false,
  });

  final int id;
  final String title;
  final String genreId;
  final String subgenre;
  final String themeId;
  final MovieScale scale;
  final OriginSourceType sourceType;
  final double scriptQuality;
  final double rightsCostM;
  final String language;
  final String homeMarketId;
  final String logline;
  final int expiresDay;
  bool ownedByPlayer;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        'g': genreId,
        'sg': subgenre,
        'th': themeId,
        'sc': scale.id,
        'src': sourceType.id,
        'q': scriptQuality,
        'c': rightsCostM,
        'lang': language,
        'hm': homeMarketId,
        'log': logline,
        'ex': expiresDay,
        'own': ownedByPlayer,
      };

  factory ScreenplayOpportunity.fromJson(Map<String, dynamic> j) =>
      ScreenplayOpportunity(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        title: j['t'] is String ? j['t'] as String : 'Untitled Script',
        genreId: j['g'] is String ? j['g'] as String : 'drama',
        subgenre: j['sg'] is String ? j['sg'] as String : '',
        themeId: j['th'] is String ? j['th'] as String : '',
        scale: MovieScale.fromId(j['sc'] is String ? j['sc'] as String : 'mid'),
        sourceType: OriginSourceType.fromId(j['src'] is String ? j['src'] as String : 'script'),
        scriptQuality: j['q'] is num ? (j['q'] as num).toDouble() : 60,
        rightsCostM: j['c'] is num ? (j['c'] as num).toDouble() : 2.0,
        language: j['lang'] is String ? j['lang'] as String : 'English',
        homeMarketId: j['hm'] is String ? j['hm'] as String : 'us_ca',
        logline: j['log'] is String ? j['log'] as String : '',
        expiresDay: j['ex'] is num ? (j['ex'] as num).toInt() : 60,
        ownedByPlayer: j['own'] == true,
      );
}

class WorldState {
  WorldState({
    required this.calendar,
    required this.rng,
    required this.ids,
    required this.origin,
    required this.difficulty,
    required this.primaryMarketId,
    required this.economy,
    required this.playerCompanyId,
    this.sandboxMode = false,
    this.gameOver = false,
    this.gameOverTitle = '',
    this.gameOverReason = '',
    this.objectiveComplete = false,
    this.lastSeenNewsDay = 1,
    this.savedAtEpochMs = 0,
    this.themeMode = 'dark',
    this.reducedMotion = false,
    this.batterySaver = false,
    this.artworkQuality = 'standard',
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.autoPauseOnDecisions = true,
    List<CompanyEntity>? companies,
    List<MovieEntity>? movies,
    List<SeriesEntity>? series,
    List<OttPlatform>? platforms,
    List<ContentTitle>? titles,
    List<LicenseContract>? contracts,
    List<RightsAuction>? auctions,
    List<OutputDeal>? outputDeals,
    List<TalentMember>? talent,
    List<FranchiseEntity>? franchises,
    List<CinemaChainEntity>? cinemaChains,
    List<ScreenplayOpportunity>? scriptMarket,
    List<FestivalSubmission>? festivalSubmissions,
    List<AwardRecord>? awardsHistory,
    List<NewsItem>? news,
    List<PendingDecision>? pendingDecisions,
    Map<String, List<String>>? customDatabase,
    Map<String, double>? marketExpansionBonus,
    List<RightsNegotiation>? negotiations,
    List<ProgrammingSlot>? programmingSlots,
    List<CommissionContract>? commissions,
    List<BroadcastEventRight>? broadcastRights,
    List<FirstLookDeal>? firstLookDeals,
    double legacyCreditsM = 0.0,
    Map<String, DynamicMarketState>? dynamicMarkets,
    List<MarketingCampaign>? marketingCampaigns,
    Map<String, RivalStrategyProfile>? rivalProfiles,
    List<TalentContract>? talentContracts,
    List<TalentOffer>? talentOffers,
    List<ReleaseResultSnapshot>? releaseResults,
    IndustryRecords? records,
    int? lastPrivateRoundDay,
    int? lastAdCampaignDay,
    EmpireState? empire,
    IntelligentEmpireState? v61,
    V62AssistantState? v62,
    V70StreamingState? v70,
  })  : companies = List.of(companies ?? const []),
        movies = List.of(movies ?? const []),
        series = List.of(series ?? const []),
        platforms = List.of(platforms ?? const []),
        titles = List.of(titles ?? const []),
        contracts = List.of(contracts ?? const []),
        auctions = List.of(auctions ?? const []),
        outputDeals = List.of(outputDeals ?? const []),
        talent = List.of(talent ?? const []),
        franchises = List.of(franchises ?? const []),
        cinemaChains = List.of(cinemaChains ?? const []),
        scriptMarket = List.of(scriptMarket ?? const []),
        festivalSubmissions = List.of(festivalSubmissions ?? const []),
        awardsHistory = List.of(awardsHistory ?? const []),
        news = List.of(news ?? const []),
        pendingDecisions = List.of(pendingDecisions ?? const []),
        customDatabase = Map.of(customDatabase ?? const {}),
        marketExpansionBonus = Map.of(marketExpansionBonus ?? const {}),
        negotiations = List.of(negotiations ?? const []),
        programmingSlots = List.of(programmingSlots ?? const []),
        commissions = List.of(commissions ?? const []),
        broadcastRights = List.of(broadcastRights ?? const []),
        firstLookDeals = List.of(firstLookDeals ?? const []),
        legacyCreditsM = legacyCreditsM,
        dynamicMarkets = Map.of(dynamicMarkets ?? const {}),
        marketingCampaigns = List.of(marketingCampaigns ?? const []),
        rivalProfiles = Map.of(rivalProfiles ?? const {}),
        talentContracts = List.of(talentContracts ?? const []),
        talentOffers = List.of(talentOffers ?? const []),
        releaseResults = List.of(releaseResults ?? const []),
        records = records ?? IndustryRecords(),
        lastPrivateRoundDay = lastPrivateRoundDay ?? -999,
        lastAdCampaignDay = lastAdCampaignDay ?? -999,
        empire = empire ?? EmpireState(),
        v61 = v61 ?? IntelligentEmpireState(),
        v62 = v62 ?? V62AssistantState(),
        v70 = v70 ?? V70StreamingState() {
    rebuildIndexes();
  }

  static const int currentSchemaVersion = 70;

  final GameCalendar calendar;
  final SeededRng rng;
  final IdGenerator ids;
  CareerOrigin origin;
  DifficultyLevel difficulty;
  String primaryMarketId;
  final MacroEconomyState economy;
  String playerCompanyId;
  bool sandboxMode;
  bool gameOver;
  String gameOverTitle;
  String gameOverReason;
  bool objectiveComplete;
  int lastSeenNewsDay;
  int savedAtEpochMs;
  String themeMode; // dark, light
  bool reducedMotion;
  bool batterySaver;
  String artworkQuality; // battery, standard, cinematic
  bool soundEnabled;
  bool hapticsEnabled;
  bool autoPauseOnDecisions;

  final List<CompanyEntity> companies;
  final List<MovieEntity> movies;
  final List<SeriesEntity> series;
  final List<OttPlatform> platforms;
  final List<ContentTitle> titles;
  final List<LicenseContract> contracts;
  final List<RightsAuction> auctions;
  final List<OutputDeal> outputDeals;
  final List<TalentMember> talent;
  final List<FranchiseEntity> franchises;
  final List<CinemaChainEntity> cinemaChains;
  final List<ScreenplayOpportunity> scriptMarket;
  final List<FestivalSubmission> festivalSubmissions;
  final List<AwardRecord> awardsHistory;
  final List<NewsItem> news;
  final List<PendingDecision> pendingDecisions;
  final Map<String, List<String>> customDatabase;
  final Map<String, double> marketExpansionBonus;
  final List<RightsNegotiation> negotiations;
  final List<ProgrammingSlot> programmingSlots;
  final List<CommissionContract> commissions;
  final List<BroadcastEventRight> broadcastRights;
  final List<FirstLookDeal> firstLookDeals;
  double legacyCreditsM;
  final Map<String, DynamicMarketState> dynamicMarkets;
  final List<MarketingCampaign> marketingCampaigns;
  final Map<String, RivalStrategyProfile> rivalProfiles;
  final List<TalentContract> talentContracts;
  final List<TalentOffer> talentOffers;
  final List<ReleaseResultSnapshot> releaseResults;
  final IndustryRecords records;
  int lastPrivateRoundDay;
  int lastAdCampaignDay;

  /// v60 entertainment-empire expansion state (assistants, games, social,
  /// cinema operations, subsidiaries & IP registry).
  final EmpireState empire;

  /// v61 intelligent-empire expansion state (Assistant 2.0 tasks/evaluations/
  /// reservations/entity profiles, creative studio, characters, universes,
  /// publishing, social trends, cinema bookings, news & historical analytics).
  final IntelligentEmpireState v61;

  /// v62 intelligent-assistants overhaul state (granular permissions, 4-mode
  /// entity overrides, protection sets, researched content proposals,
  /// shared marketing coordination, honest inactivity notes).
  final V62AssistantState v62;

  /// v70 streaming empire state (per-platform P&L/amortization/runway/lifecycle,
  /// sponsorships, 8-segment plan mix, competitive leaderboard & Assistant 3.0
  /// alternative evaluations).
  final V70StreamingState v70;

  // Fast O(1) lookup indexes (rebuilt on load / structural add)
  final Map<String, CompanyEntity> _companyIdx = {};
  final Map<int, MovieEntity> _movieIdx = {};
  final Map<int, SeriesEntity> _seriesIdx = {};
  final Map<int, OttPlatform> _platformIdx = {};
  final Map<int, ContentTitle> _titleIdx = {};
  final Map<int, TalentMember> _talentIdx = {};
  final Map<int, FranchiseEntity> _franchiseIdx = {};

  CommissionContract? commissionById(int id) {
    for (final c in commissions) {
      if (c.id == id) return c;
    }
    return null;
  }

  BroadcastEventRight? broadcastEventById(int id) {
    for (final b in broadcastRights) {
      if (b.id == id) return b;
    }
    return null;
  }

  void rebuildIndexes() {
    _companyIdx.clear();
    for (final c in companies) {
      _companyIdx[c.id] = c;
    }
    _movieIdx.clear();
    for (final m in movies) {
      _movieIdx[m.id] = m;
      ids.ensureAbove(m.id);
    }
    _seriesIdx.clear();
    for (final s in series) {
      _seriesIdx[s.id] = s;
      ids.ensureAbove(s.id);
    }
    _platformIdx.clear();
    for (final p in platforms) {
      _platformIdx[p.id] = p;
      ids.ensureAbove(p.id);
    }
    _titleIdx.clear();
    for (final t in titles) {
      _titleIdx[t.id] = t;
      ids.ensureAbove(t.id);
    }
    _talentIdx.clear();
    for (final t in talent) {
      _talentIdx[t.id] = t;
      ids.ensureAbove(t.id);
    }
    _franchiseIdx.clear();
    for (final f in franchises) {
      _franchiseIdx[f.id] = f;
      ids.ensureAbove(f.id);
    }
    for (final cm in commissions) {
      ids.ensureAbove(cm.id);
    }
    for (final br in broadcastRights) {
      ids.ensureAbove(br.id);
    }
    for (final fl in firstLookDeals) {
      ids.ensureAbove(fl.id);
    }
  }

  CompanyEntity get playerCompany =>
      _companyIdx[playerCompanyId] ?? companies.first;

  CompanyEntity? companyById(String id) => _companyIdx[id];
  MovieEntity? movieById(int id) => _movieIdx[id];
  SeriesEntity? seriesById(int id) => _seriesIdx[id];
  OttPlatform? platformById(int id) => _platformIdx[id];
  ContentTitle? titleById(int id) => _titleIdx[id];
  TalentMember? talentById(int id) => _talentIdx[id];
  FranchiseEntity? franchiseById(int id) => _franchiseIdx[id];

  void registerCompany(CompanyEntity c) {
    if (!_companyIdx.containsKey(c.id)) companies.add(c);
    _companyIdx[c.id] = c;
  }

  void registerMovie(MovieEntity m) {
    if (!_movieIdx.containsKey(m.id)) movies.add(m);
    _movieIdx[m.id] = m;
  }

  void registerSeries(SeriesEntity s) {
    if (!_seriesIdx.containsKey(s.id)) series.add(s);
    _seriesIdx[s.id] = s;
  }

  void registerPlatform(OttPlatform p) {
    if (!_platformIdx.containsKey(p.id)) platforms.add(p);
    _platformIdx[p.id] = p;
  }

  void registerTitle(ContentTitle t) {
    if (!_titleIdx.containsKey(t.id)) titles.add(t);
    _titleIdx[t.id] = t;
  }

  void registerTalent(TalentMember t) {
    if (!_talentIdx.containsKey(t.id)) talent.add(t);
    _talentIdx[t.id] = t;
  }

  void registerFranchise(FranchiseEntity f) {
    if (!_franchiseIdx.containsKey(f.id)) franchises.add(f);
    _franchiseIdx[f.id] = f;
  }

  List<OttPlatform> platformsOwnedBy(String companyId) =>
      platforms.where((p) => p.ownerCompanyId == companyId && p.active).toList();

  OttPlatform? get playerPrimaryPlatform {
    final owned = platformsOwnedBy(playerCompanyId);
    return owned.isEmpty ? null : owned.first;
  }

  List<PendingDecision> get openDecisions =>
      pendingDecisions.where((d) => !d.resolved).toList();

  int get unreadNewsCount =>
      news.where((n) => n.dayIndex > lastSeenNewsDay).length;

  /// Appends a real state-linked news item, capped for memory hygiene.
  void emitNews({
    required NewsCategory category,
    required String headline,
    required String detail,
    required String sourceEntityType,
    required String sourceEntityId,
    String priority = 'normal',
  }) {
    news.insert(
      0,
      NewsItem(
        id: ids.next(),
        dayIndex: calendar.dayIndex,
        category: category,
        headline: headline,
        detail: detail,
        sourceEntityType: sourceEntityType,
        sourceEntityId: sourceEntityId,
        priority: priority,
      ),
    );
    if (news.length > 250) news.removeRange(250, news.length);
  }

  void importCustomDatabase(Map<String, dynamic> raw) {
    final validated = NamePools.validateCustomPack(raw);
    validated.forEach((key, list) {
      if (list.isNotEmpty) customDatabase[key] = list;
    });
  }

  /// Note: `v` MUST remain the FIRST key so Kotlin's `NativeVault.looksLikeSave`
  /// finds `"v"` within the first 24 bytes of the serialized save file.
  Map<String, dynamic> toJson() => {
        'v': currentSchemaVersion,
        'cal': calendar.toJson(),
        'rng': rng.toJson(),
        'ids': ids.toJson(),
        'orig': origin.id,
        'diff': difficulty.id,
        'pm': primaryMarketId,
        'eco': economy.toJson(),
        'pc': playerCompanyId,
        'sb': sandboxMode,
        'over': gameOver,
        'overT': gameOverTitle,
        'overR': gameOverReason,
        'obj': objectiveComplete,
        'seen': lastSeenNewsDay,
        'savedAt': savedAtEpochMs,
        'theme': themeMode,
        'rm': reducedMotion,
        'bs': batterySaver,
        'awQ': artworkQuality,
        'snd': soundEnabled,
        'hap': hapticsEnabled,
        'pause': autoPauseOnDecisions,
        'comps': companies.map((c) => c.toJson()).toList(),
        'movies': movies.map((m) => m.toJson()).toList(),
        'series': series.map((s) => s.toJson()).toList(),
        'plats': platforms.map((p) => p.toJson()).toList(),
        'titles': titles.map((t) => t.toJson()).toList(),
        'ctr': contracts.map((c) => c.toJson()).toList(),
        'auc': auctions.map((a) => a.toJson()).toList(),
        'out': outputDeals.map((o) => o.toJson()).toList(),
        'tal': talent.map((t) => t.toJson()).toList(),
        'fran': franchises.map((f) => f.toJson()).toList(),
        'chains': cinemaChains.map((c) => c.toJson()).toList(),
        'scrM': scriptMarket.map((s) => s.toJson()).toList(),
        'fest': festivalSubmissions.map((f) => f.toJson()).toList(),
        'aw': awardsHistory.map((a) => a.toJson()).toList(),
        'news': news.map((n) => n.toJson()).toList(),
        'dec': pendingDecisions.map((d) => d.toJson()).toList(),
        'cdb': customDatabase,
        'meb': marketExpansionBonus,
        'neg': negotiations.map((n) => n.toJson()).toList(),
        'prog': programmingSlots.map((p) => p.toJson()).toList(),
        'comm': commissions.map((c) => c.toJson()).toList(),
        'brR': broadcastRights.map((b) => b.toJson()).toList(),
        'fld': firstLookDeals.map((f) => f.toJson()).toList(),
        'lCr': legacyCreditsM,
        'dmk': dynamicMarkets.map((k, v) => MapEntry(k, v.toJson())),
        'mCmp': marketingCampaigns.map((c) => c.toJson()).toList(),
        'rProf': rivalProfiles.map((k, v) => MapEntry(k, v.toJson())),
        'tCtr': talentContracts.map((c) => c.toJson()).toList(),
        'tOff': talentOffers.map((o) => o.toJson()).toList(),
        'relR': releaseResults.map((r) => r.toJson()).toList(),
        'rec': records.toJson(),
        'lpr': lastPrivateRoundDay,
        'lac': lastAdCampaignDay,
        'emp': empire.toJson(),
        'v61': v61.toJson(),
        'v62': v62.toJson(),
        'v70': v70.toJson(),
      };

  factory WorldState.fromJson(Map<String, dynamic> j) {
    List<T> decodeList<T>(String key, T Function(Map<String, dynamic>) fn) {
      final raw = j[key];
      if (raw is! List) return [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => fn(m.map((k, v) => MapEntry(k.toString(), v))))
          .toList();
    }

    final cdbRaw = j['cdb'] is Map ? j['cdb'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final cdb = <String, List<String>>{};
    cdbRaw.forEach((k, v) {
      if (v is List) cdb[k.toString()] = v.whereType<String>().toList();
    });

    final mebRaw = j['meb'] is Map ? j['meb'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final meb = <String, double>{};
    mebRaw.forEach((k, v) {
      if (v is num && v.isFinite) meb[k.toString()] = v.toDouble();
    });

    return WorldState(
      calendar: j['cal'] is Map
          ? GameCalendar.fromJson((j['cal'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : GameCalendar(),
      rng: j['rng'] is Map
          ? SeededRng.fromJson((j['rng'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : SeededRng.fromSeedString('BOW50'),
      ids: IdGenerator.fromJson(j['ids']),
      origin: CareerOrigin.fromId(j['orig'] is String ? j['orig'] as String : 'indie_producer'),
      difficulty: DifficultyLevel.fromId(j['diff'] is String ? j['diff'] as String : 'normal'),
      primaryMarketId: j['pm'] is String ? j['pm'] as String : 'us_ca',
      economy: j['eco'] is Map
          ? MacroEconomyState.fromJson((j['eco'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : MacroEconomyState(),
      playerCompanyId: j['pc'] is String ? j['pc'] as String : 'player',
      sandboxMode: j['sb'] == true,
      gameOver: j['over'] == true,
      gameOverTitle: j['overT'] is String ? j['overT'] as String : '',
      gameOverReason: j['overR'] is String ? j['overR'] as String : '',
      objectiveComplete: j['obj'] == true,
      lastSeenNewsDay: j['seen'] is num ? (j['seen'] as num).toInt() : 1,
      savedAtEpochMs: j['savedAt'] is num ? (j['savedAt'] as num).toInt() : 0,
      themeMode: j['theme'] is String ? j['theme'] as String : 'dark',
      reducedMotion: j['rm'] == true,
      batterySaver: j['bs'] == true,
      artworkQuality: j['awQ'] is String ? j['awQ'] as String : 'standard',
      soundEnabled: j['snd'] != false,
      hapticsEnabled: j['hap'] != false,
      autoPauseOnDecisions: j['pause'] != false,
      companies: decodeList('comps', CompanyEntity.fromJson),
      movies: decodeList('movies', MovieEntity.fromJson),
      series: decodeList('series', SeriesEntity.fromJson),
      platforms: decodeList('plats', OttPlatform.fromJson),
      titles: decodeList('titles', ContentTitle.fromJson),
      contracts: decodeList('ctr', LicenseContract.fromJson),
      auctions: decodeList('auc', RightsAuction.fromJson),
      outputDeals: decodeList('out', OutputDeal.fromJson),
      talent: decodeList('tal', TalentMember.fromJson),
      franchises: decodeList('fran', FranchiseEntity.fromJson),
      cinemaChains: decodeList('chains', CinemaChainEntity.fromJson),
      scriptMarket: decodeList('scrM', ScreenplayOpportunity.fromJson),
      festivalSubmissions: decodeList('fest', FestivalSubmission.fromJson),
      awardsHistory: decodeList('aw', AwardRecord.fromJson),
      news: decodeList('news', NewsItem.fromJson),
      pendingDecisions: decodeList('dec', PendingDecision.fromJson),
      customDatabase: cdb,
      marketExpansionBonus: meb,
      negotiations: decodeList('neg', RightsNegotiation.fromJson),
      programmingSlots: decodeList('prog', ProgrammingSlot.fromJson),
      commissions: decodeList('comm', CommissionContract.fromJson),
      broadcastRights: decodeList('brR', BroadcastEventRight.fromJson),
      firstLookDeals: decodeList('fld', FirstLookDeal.fromJson),
      legacyCreditsM: j['lCr'] is num && (j['lCr'] as num).isFinite ? (j['lCr'] as num).toDouble() : 0.0,
      dynamicMarkets: j['dmk'] is Map
          ? (j['dmk'] as Map<dynamic, dynamic>).map((k, v) => MapEntry(
                k.toString(),
                DynamicMarketState.fromJson((v as Map<dynamic, dynamic>).map((rk, rv) => MapEntry(rk.toString(), rv))),
              ))
          : <String, DynamicMarketState>{},
      marketingCampaigns: decodeList('mCmp', MarketingCampaign.fromJson),
      rivalProfiles: j['rProf'] is Map
          ? (j['rProf'] as Map<dynamic, dynamic>).map((k, v) => MapEntry(
                k.toString(),
                RivalStrategyProfile.fromJson((v as Map<dynamic, dynamic>).map((rk, rv) => MapEntry(rk.toString(), rv))),
              ))
          : <String, RivalStrategyProfile>{},
      talentContracts: decodeList('tCtr', TalentContract.fromJson),
      talentOffers: decodeList('tOff', TalentOffer.fromJson),
      releaseResults: decodeList('relR', ReleaseResultSnapshot.fromJson),
      records: j['rec'] is Map
          ? IndustryRecords.fromJson((j['rec'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : IndustryRecords(),
      lastPrivateRoundDay: j['lpr'] is num ? (j['lpr'] as num).toInt() : -999,
      lastAdCampaignDay: j['lac'] is num ? (j['lac'] as num).toInt() : -999,
      empire: j['emp'] is Map
          ? EmpireState.fromJson((j['emp'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : EmpireState(),
      v61: j['v61'] is Map
          ? IntelligentEmpireState.fromJson((j['v61'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : IntelligentEmpireState(),
      v62: j['v62'] is Map
          ? V62AssistantState.fromJson((j['v62'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : V62AssistantState(),
      v70: j['v70'] is Map
          ? V70StreamingState.fromJson((j['v70'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : V70StreamingState(),
    );
  }
}
