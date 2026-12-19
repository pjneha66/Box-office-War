/// Additive v52.0.0 models covering all six pillars:
/// 1. Regional Audience Cohorts, Dynamic Markets, Attention & OTT Cohorts
/// 2. Strategic Marketing Campaigns & Trailer Performance
/// 3. Deterministic Strategic Rival Profiles & Fog-of-War Intelligence
/// 4. Talent Preferences, Multi-Term Contracts & Negotiations
/// 5. Structured 12-Week / 12-Month Financial Forecasts
/// 6. Cinematic Release-Day Result Snapshots
///
/// Strictly optional/defaulted on JSON load so v48.4–v51.1 saves migrate cleanly.
library;

import '../core/math_utils.dart';

// ── PART A: Regional Audience Cohorts & Dynamic Markets ─────────────────────

class AudienceCohort {
  const AudienceCohort({
    required this.id,
    required this.marketId,
    required this.language,
    required this.ageGroup, // under25, 25_44, 45_plus, family
    required this.incomeLevel, // low, mid, high
    required this.favoriteGenres,
    required this.cinemaFrequency, // visits/year
    required this.streamingPreference, // 0..1
    required this.priceSensitivity, // 0.3..1.8
    required this.attentionHoursPerMonth, // finite hrs/month per person
    required this.franchiseLoyalty, // 0..1
    required this.celebrityAffinity, // 0..1
    required this.subscriptionBudgetUsd, // max monthly HH OTT budget
    required this.reviewSensitivity, // 0..1
    required this.populationShare, // fraction of market population
  });

  final String id;
  final String marketId;
  final String language;
  final String ageGroup;
  final String incomeLevel;
  final List<String> favoriteGenres;
  final double cinemaFrequency;
  final double streamingPreference;
  final double priceSensitivity;
  final double attentionHoursPerMonth;
  final double franchiseLoyalty;
  final double celebrityAffinity;
  final double subscriptionBudgetUsd;
  final double reviewSensitivity;
  final double populationShare;
}

class AudienceDecisionResult {
  const AudienceDecisionResult({
    required this.watchTheaterPct,
    required this.waitStreamingPct,
    required this.buyPvodPct,
    required this.subscribeOttPct,
    required this.switchProviderPct,
    required this.multiHomePct,
    required this.cancelPct,
    required this.skipPct,
    required this.theaterAffinityMult,
    required this.drivers,
  });

  final double watchTheaterPct;
  final double waitStreamingPct;
  final double buyPvodPct;
  final double subscribeOttPct;
  final double switchProviderPct;
  final double multiHomePct;
  final double cancelPct;
  final double skipPct;
  final double theaterAffinityMult;
  final List<String> drivers;
}

class OttSubscriberCohorts {
  OttSubscriberCohorts({
    this.newSubsM = 0.0,
    this.longTermSubsM = 0.0,
    this.franchiseFansM = 0.0,
    this.priceSensitiveM = 0.0,
    this.familySubsM = 0.0,
    this.sportsViewersM = 0.0,
    this.regionalViewersM = 0.0,
    this.casualViewersM = 0.0,
    this.adSupportedUsersM = 0.0,
    this.multiHomeHouseholdsM = 0.0,
    this.joinedReason = '',
    this.stayedReason = '',
    this.churnReason = '',
    this.cohortsInitialized = false,
    this.showDrivenSubsM = 0.0,
    this.postFinaleChurnBoost = 0.0,
  });

  double newSubsM;
  double longTermSubsM;
  double franchiseFansM;
  double priceSensitiveM;
  double familySubsM;
  double sportsViewersM;
  double regionalViewersM;
  double casualViewersM;
  double adSupportedUsersM;
  double multiHomeHouseholdsM;
  String joinedReason;
  String stayedReason;
  String churnReason;
  bool cohortsInitialized;
  double showDrivenSubsM;
  double postFinaleChurnBoost;

  double get totalPaidM => SimMath.round4(
        newSubsM +
            longTermSubsM +
            franchiseFansM +
            priceSensitiveM +
            familySubsM +
            sportsViewersM +
            regionalViewersM +
            casualViewersM,
      );

  Map<String, dynamic> toJson() => {
        'n': newSubsM,
        'lt': longTermSubsM,
        'fr': franchiseFansM,
        'ps': priceSensitiveM,
        'fm': familySubsM,
        'sp': sportsViewersM,
        'rg': regionalViewersM,
        'cs': casualViewersM,
        'ad': adSupportedUsersM,
        'mh': multiHomeHouseholdsM,
        'jr': joinedReason,
        'sr': stayedReason,
        'cr': churnReason,
        'ci': cohortsInitialized,
        'sds': showDrivenSubsM,
        'pfc': postFinaleChurnBoost,
      };

  factory OttSubscriberCohorts.fromJson(Map<String, dynamic> j) => OttSubscriberCohorts(
        newSubsM: _d(j['n']),
        longTermSubsM: _d(j['lt']),
        franchiseFansM: _d(j['fr']),
        priceSensitiveM: _d(j['ps']),
        familySubsM: _d(j['fm']),
        sportsViewersM: _d(j['sp']),
        regionalViewersM: _d(j['rg']),
        casualViewersM: _d(j['cs']),
        adSupportedUsersM: _d(j['ad']),
        multiHomeHouseholdsM: _d(j['mh']),
        joinedReason: j['jr'] is String ? j['jr'] as String : '',
        stayedReason: j['sr'] is String ? j['sr'] as String : '',
        churnReason: j['cr'] is String ? j['cr'] as String : '',
        cohortsInitialized: j['ci'] == true,
        showDrivenSubsM: _d(j['sds']),
        postFinaleChurnBoost: SimMath.clamp(_d(j['pfc']), 0.0, 0.25),
      );
}

class DynamicMarketState {
  DynamicMarketState({
    required this.marketId,
    this.populationMult = 1.0,
    this.ticketPriceMult = 1.0,
    this.incomeMult = 1.0,
    required this.streamingAdoption,
    this.localCompetitionIntensity = 1.0,
    this.monthlyAttentionUsedHoursM = 0.0,
    this.maxMonthlyAttentionHoursM = 100.0,
  });

  final String marketId;
  double populationMult;
  double ticketPriceMult;
  double incomeMult;
  double streamingAdoption;
  double localCompetitionIntensity;
  double monthlyAttentionUsedHoursM;
  double maxMonthlyAttentionHoursM;

  Map<String, dynamic> toJson() => {
        'm': marketId,
        'pm': populationMult,
        'tm': ticketPriceMult,
        'im': incomeMult,
        'sa': streamingAdoption,
        'lc': localCompetitionIntensity,
        'au': monthlyAttentionUsedHoursM,
        'am': maxMonthlyAttentionHoursM,
      };

  factory DynamicMarketState.fromJson(Map<String, dynamic> j) => DynamicMarketState(
        marketId: j['m'] is String ? j['m'] as String : 'us_ca',
        populationMult: SimMath.clamp(_d(j['pm'], 1.0), 0.7, 2.5),
        ticketPriceMult: SimMath.clamp(_d(j['tm'], 1.0), 0.6, 3.0),
        incomeMult: SimMath.clamp(_d(j['im'], 1.0), 0.6, 2.8),
        streamingAdoption: SimMath.clamp(_d(j['sa'], 0.5), 0.1, 0.96),
        localCompetitionIntensity: SimMath.clamp(_d(j['lc'], 1.0), 0.5, 2.0),
        monthlyAttentionUsedHoursM: SimMath.clamp(_d(j['au'], 0.0), 0.0, 500000.0),
        maxMonthlyAttentionHoursM: SimMath.clamp(_d(j['am'], 100.0), 1.0, 500000.0),
      );
}

// ── PART B: Movie & OTT Marketing Intelligence ──────────────────────────────

class TrailerPerformance {
  TrailerPerformance({
    required this.cutNumber,
    required this.editingQuality,
    required this.footageQuality,
    required this.viewsM,
    required this.engagementRate,
    required this.positiveSentiment,
    required this.negativeSentiment,
    required this.awarenessDelta,
    required this.anticipationDelta,
    required this.advanceBookingBoostM,
    required this.verdict, // VIRAL, STRONG, MIXED, BACKLASH
    required this.summary,
    required this.launchDay,
  });

  final int cutNumber;
  final double editingQuality;
  final double footageQuality;
  final double viewsM;
  final double engagementRate;
  final double positiveSentiment;
  final double negativeSentiment;
  final double awarenessDelta;
  final double anticipationDelta;
  final double advanceBookingBoostM;
  final String verdict;
  final String summary;
  final int launchDay;

  Map<String, dynamic> toJson() => {
        'cn': cutNumber,
        'eq': editingQuality,
        'fq': footageQuality,
        'v': viewsM,
        'er': engagementRate,
        'ps': positiveSentiment,
        'ns': negativeSentiment,
        'aw': awarenessDelta,
        'an': anticipationDelta,
        'ab': advanceBookingBoostM,
        'vd': verdict,
        'sm': summary,
        'd': launchDay,
      };

  factory TrailerPerformance.fromJson(Map<String, dynamic> j) => TrailerPerformance(
        cutNumber: _i(j['cn'], 1),
        editingQuality: _d(j['eq'], 60),
        footageQuality: _d(j['fq'], 60),
        viewsM: _d(j['v'], 0),
        engagementRate: SimMath.clamp(_d(j['er'], 0.05), 0, 1),
        positiveSentiment: SimMath.clamp(_d(j['ps'], 0.6), 0, 1),
        negativeSentiment: SimMath.clamp(_d(j['ns'], 0.15), 0, 1),
        awarenessDelta: _d(j['aw'], 0),
        anticipationDelta: _d(j['an'], 0),
        advanceBookingBoostM: _d(j['ab'], 0),
        verdict: j['vd'] is String ? j['vd'] as String : 'MIXED',
        summary: j['sm'] is String ? j['sm'] as String : '',
        launchDay: _i(j['d'], 1),
      );
}

class MarketingCampaign {
  MarketingCampaign({
    required this.id,
    required this.entityType, // movie, ott, series
    required this.entityId,
    required this.platformId,
    required this.objective, // awareness, opening_weekend, acquisition, win_back, retention, promo, launch, referral, annual
    required this.targetAudience, // four_quadrant, young_adult, family, adult_prestige, regional
    required this.targetRegion, // ALL or marketId
    required this.budgetM,
    required this.durationDays,
    required this.channels,
    required this.creativeDirection, // mass_spectacle, prestige, word_of_mouth, humor, suspense, value
    required this.startDay,
    this.remainingDays = 0,
    this.discountPct = 0.0,
    this.trialDays = 0,
    this.estimatedReach = 0.0,
    this.actualReach = 0.0,
    this.actualAwarenessGain = 0.0,
    this.actualConversionsM = 0.0,
    this.actualCacUsd = 0.0,
    this.spentM = 0.0,
    this.active = true,
    this.outcomeSummary = '',
  });

  final int id;
  final String entityType;
  final int entityId;
  final int platformId;
  final String objective;
  final String targetAudience;
  final String targetRegion;
  final double budgetM;
  final int durationDays;
  final List<String> channels;
  final String creativeDirection;
  final int startDay;
  int remainingDays;
  double discountPct;
  int trialDays;
  double estimatedReach;
  double actualReach;
  double actualAwarenessGain;
  double actualConversionsM;
  double actualCacUsd;
  double spentM;
  bool active;
  String outcomeSummary;

  Map<String, dynamic> toJson() => {
        'id': id,
        'et': entityType,
        'eid': entityId,
        'pid': platformId,
        'obj': objective,
        'ta': targetAudience,
        'tr': targetRegion,
        'b': budgetM,
        'dur': durationDays,
        'ch': channels,
        'cd': creativeDirection,
        'sd': startDay,
        'rd': remainingDays,
        'dp': discountPct,
        'td': trialDays,
        'er': estimatedReach,
        'ar': actualReach,
        'ag': actualAwarenessGain,
        'ac': actualConversionsM,
        'cac': actualCacUsd,
        'sp': spentM,
        'act': active,
        'out': outcomeSummary,
      };

  factory MarketingCampaign.fromJson(Map<String, dynamic> j) => MarketingCampaign(
        id: _i(j['id']),
        entityType: j['et'] is String ? j['et'] as String : 'movie',
        entityId: _i(j['eid']),
        platformId: _i(j['pid']),
        objective: j['obj'] is String ? j['obj'] as String : 'awareness',
        targetAudience: j['ta'] is String ? j['ta'] as String : 'four_quadrant',
        targetRegion: j['tr'] is String ? j['tr'] as String : 'ALL',
        budgetM: _d(j['b']),
        durationDays: _i(j['dur'], 14),
        channels: j['ch'] is List ? (j['ch'] as List).whereType<String>().toList() : const ['digital'],
        creativeDirection: j['cd'] is String ? j['cd'] as String : 'mass_spectacle',
        startDay: _i(j['sd'], 1),
        remainingDays: _i(j['rd']),
        discountPct: SimMath.clamp(_d(j['dp']), 0, 0.6),
        trialDays: _i(j['td']).clamp(0, 60),
        estimatedReach: _d(j['er']),
        actualReach: _d(j['ar']),
        actualAwarenessGain: _d(j['ag']),
        actualConversionsM: _d(j['ac']),
        actualCacUsd: _d(j['cac']),
        spentM: _d(j['sp']),
        active: j['act'] == true,
        outcomeSummary: j['out'] is String ? j['out'] as String : '',
      );
}

class MarketingForecast {
  const MarketingForecast({
    required this.estimatedReach,
    required this.conversionLowM,
    required this.conversionHighM,
    required this.estimatedCacUsd,
    required this.expectedAwarenessGain,
    required this.breakevenNote,
    required this.competitorActivityNote,
    required this.risks,
  });

  final double estimatedReach;
  final double conversionLowM;
  final double conversionHighM;
  final double estimatedCacUsd;
  final double expectedAwarenessGain;
  final String breakevenNote;
  final String competitorActivityNote;
  final List<String> risks;
}

// ── PART C: Strategic Rival AI & Intelligence ───────────────────────────────

class RivalStrategyProfile {
  RivalStrategyProfile({
    required this.archetypeId, // blockbuster, horror, prestige, family, regional, premium_ott, ad_ott, franchise, low_price_ott, sports_ott
    this.riskTolerance = 0.55,
    this.contentBudgetPct = 0.36,
    List<String>? genreStrengths,
    List<String>? regionalPriorities,
    this.targetMarketShareBo = 0.14,
    this.targetMarketShareOtt = 0.16,
    this.nextYearPlan = '',
    this.lastPivotYear = 2025,
    List<String>? recentDecisions,
  })  : genreStrengths = List.of(genreStrengths ?? const ['action', 'drama']),
        regionalPriorities = List.of(regionalPriorities ?? const ['us_ca']),
        recentDecisions = List.of(recentDecisions ?? const []);

  String archetypeId;
  double riskTolerance;
  double contentBudgetPct;
  List<String> genreStrengths;
  final List<String> regionalPriorities;
  double targetMarketShareBo;
  double targetMarketShareOtt;
  String nextYearPlan;
  int lastPivotYear;
  final List<String> recentDecisions;

  void logDecision(String note) {
    recentDecisions.insert(0, note);
    if (recentDecisions.length > 8) recentDecisions.removeLast();
  }

  Map<String, dynamic> toJson() => {
        'ar': archetypeId,
        'rt': riskTolerance,
        'cb': contentBudgetPct,
        'gs': genreStrengths,
        'rp': regionalPriorities,
        'tbo': targetMarketShareBo,
        'tott': targetMarketShareOtt,
        'np': nextYearPlan,
        'py': lastPivotYear,
        'rd': recentDecisions,
      };

  factory RivalStrategyProfile.fromJson(Map<String, dynamic> j) => RivalStrategyProfile(
        archetypeId: j['ar'] is String ? j['ar'] as String : 'blockbuster',
        riskTolerance: SimMath.clamp(_d(j['rt'], 0.55), 0.15, 0.95),
        contentBudgetPct: SimMath.clamp(_d(j['cb'], 0.36), 0.15, 0.65),
        genreStrengths: j['gs'] is List ? (j['gs'] as List).whereType<String>().toList() : const ['action', 'drama'],
        regionalPriorities: j['rp'] is List ? (j['rp'] as List).whereType<String>().toList() : const ['us_ca'],
        targetMarketShareBo: _d(j['tbo'], 0.14),
        targetMarketShareOtt: _d(j['tott'], 0.16),
        nextYearPlan: j['np'] is String ? j['np'] as String : '',
        lastPivotYear: _i(j['py'], 2025),
        recentDecisions: j['rd'] is List ? (j['rd'] as List).whereType<String>().toList() : const [],
      );
}

class RivalIntelligenceProfile {
  const RivalIntelligenceProfile({
    required this.companyId,
    required this.name,
    required this.archetypeLabel,
    required this.financialHealthLabel,
    required this.creditRating,
    required this.marketShareBo,
    required this.marketShareOtt,
    required this.subscriberTrendLabel,
    required this.nextYearPlan,
    required this.successfulFranchises,
    required this.upcomingDatedReleases,
    required this.activeProdRangeLabel, // fog-of-war: e.g. "2–4 projects"
    required this.recentDecisions,
  });

  final String companyId;
  final String name;
  final String archetypeLabel;
  final String financialHealthLabel;
  final String creditRating;
  final double marketShareBo;
  final double marketShareOtt;
  final String subscriberTrendLabel;
  final String nextYearPlan;
  final List<String> successfulFranchises;
  final List<String> upcomingDatedReleases;
  final String activeProdRangeLabel;
  final List<String> recentDecisions;
}

// ── PART D: Talent Preferences, Contracts & Negotiations ────────────────────

class TalentPreferences {
  const TalentPreferences({
    required this.careerGoal, // prestige, blockbuster, wealth, franchise, versatile
    required this.feePriority,
    required this.prestigePriority,
    required this.backendPriority,
    required this.preferredGenres,
    required this.homeRegion,
    required this.loyaltyToCompanyId,
  });

  final String careerGoal;
  final double feePriority;
  final double prestigePriority;
  final double backendPriority;
  final List<String> preferredGenres;
  final String homeRegion;
  final String loyaltyToCompanyId;
}

class TalentContract {
  TalentContract({
    required this.id,
    required this.talentId,
    required this.companyId,
    this.projectMovieId = 0,
    this.projectSeriesId = 0,
    this.reservationId = 0,
    required this.roleId,
    required this.upfrontSalaryM,
    this.profitSharePct = 0.0,
    this.boBonusThresholdM = 0.0,
    this.boBonusM = 0.0,
    this.boBonusPaid = false,
    this.ottBonusViewsM = 0.0,
    this.ottBonusM = 0.0,
    this.ottBonusPaid = false,
    this.sequelCommitted = false,
    this.multiPictureCount = 1,
    this.multiPictureUsed = 0,
    this.exclusive = false,
    this.creativeControl = 0.4,
    this.startDay = 1,
    this.endDay = 180,
    this.promoDaysRequired = 10,
    this.billingOrder = 1,
    this.status = 'active', // active, completed, disputed, expired
  });

  final int id;
  final int talentId;
  final String companyId;
  int projectMovieId;
  int projectSeriesId;
  final int reservationId;
  final String roleId;
  final double upfrontSalaryM;
  final double profitSharePct;
  final double boBonusThresholdM;
  final double boBonusM;
  bool boBonusPaid;
  final double ottBonusViewsM;
  final double ottBonusM;
  bool ottBonusPaid;
  final bool sequelCommitted;
  final int multiPictureCount;
  int multiPictureUsed;
  final bool exclusive;
  final double creativeControl;
  final int startDay;
  final int endDay;
  final int promoDaysRequired;
  final int billingOrder;
  String status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tid': talentId,
        'cid': companyId,
        'mid': projectMovieId,
        'sid': projectSeriesId,
        'res': reservationId,
        'r': roleId,
        'up': upfrontSalaryM,
        'ps': profitSharePct,
        'bt': boBonusThresholdM,
        'bm': boBonusM,
        'bp': boBonusPaid,
        'ot': ottBonusViewsM,
        'om': ottBonusM,
        'op': ottBonusPaid,
        'sq': sequelCommitted,
        'mp': multiPictureCount,
        'mu': multiPictureUsed,
        'ex': exclusive,
        'cc': creativeControl,
        'sd': startDay,
        'ed': endDay,
        'pd': promoDaysRequired,
        'bo': billingOrder,
        'st': status,
      };

  factory TalentContract.fromJson(Map<String, dynamic> j) => TalentContract(
        id: _i(j['id']),
        talentId: _i(j['tid']),
        companyId: j['cid'] is String ? j['cid'] as String : '',
        projectMovieId: _i(j['mid']),
        projectSeriesId: _i(j['sid']),
        reservationId: _i(j['res']),
        roleId: j['r'] is String ? j['r'] as String : 'lead_actor',
        upfrontSalaryM: _d(j['up']),
        profitSharePct: SimMath.clamp(_d(j['ps']), 0, 0.25),
        boBonusThresholdM: _d(j['bt']),
        boBonusM: _d(j['bm']),
        boBonusPaid: j['bp'] == true,
        ottBonusViewsM: _d(j['ot']),
        ottBonusM: _d(j['om']),
        ottBonusPaid: j['op'] == true,
        sequelCommitted: j['sq'] == true,
        multiPictureCount: _i(j['mp'], 1).clamp(1, 5),
        multiPictureUsed: _i(j['mu'], 0).clamp(0, 5),
        exclusive: j['ex'] == true,
        creativeControl: SimMath.clamp(_d(j['cc'], 0.4), 0, 1),
        startDay: _i(j['sd'], 1),
        endDay: _i(j['ed'], 180),
        promoDaysRequired: _i(j['pd'], 10),
        billingOrder: _i(j['bo'], 1),
        status: j['st'] is String ? j['st'] as String : 'active',
      );
}

class TalentOffer {
  TalentOffer({
    required this.id,
    required this.talentId,
    required this.companyId,
    this.projectMovieId = 0,
    this.projectSeriesId = 0,
    required this.movieTitle,
    required this.genreId,
    required this.scriptQuality,
    required this.directorReputation,
    required this.isFranchise,
    required this.upfrontSalaryM,
    this.profitSharePct = 0.0,
    this.boBonusThresholdM = 120.0,
    this.boBonusM = 0.0,
    this.ottBonusViewsM = 20.0,
    this.ottBonusM = 0.0,
    this.sequelCommitted = false,
    this.multiPictureCount = 1,
    this.exclusive = false,
    this.creativeControl = 0.5,
    this.promoDaysRequired = 10,
    this.billingOrder = 1,
    this.startDay = 1,
    this.endDay = 120,
    this.rivalOfferM = 0.0,
    this.rivalName = '',
    this.status = 'open', // open, countered, accepted, rejected, expired
    this.round = 1,
    this.createdDay = 1,
    this.deadlineDay = 15,
    this.lastMessage = '',
    this.counterUpfrontM = 0.0,
    this.counterProfitSharePct = 0.0,
    this.counterBoBonusM = 0.0,
    this.counterOttBonusM = 0.0,
    this.acceptanceScore = 0.5,
  });

  final int id;
  final int talentId;
  final String companyId;
  final int projectMovieId;
  final int projectSeriesId;
  final String movieTitle;
  final String genreId;
  final double scriptQuality;
  final double directorReputation;
  final bool isFranchise;
  double upfrontSalaryM;
  double profitSharePct;
  double boBonusThresholdM;
  double boBonusM;
  double ottBonusViewsM;
  double ottBonusM;
  bool sequelCommitted;
  int multiPictureCount;
  bool exclusive;
  double creativeControl;
  int promoDaysRequired;
  int billingOrder;
  int startDay;
  int endDay;
  double rivalOfferM;
  String rivalName;
  String status;
  int round;
  final int createdDay;
  int deadlineDay;
  String lastMessage;
  double counterUpfrontM;
  double counterProfitSharePct;
  double counterBoBonusM;
  double counterOttBonusM;
  double acceptanceScore;

  bool get isOpen => status == 'open' || status == 'countered';

  Map<String, dynamic> toJson() => {
        'id': id,
        'tid': talentId,
        'cid': companyId,
        'mid': projectMovieId,
        'sid': projectSeriesId,
        'mt': movieTitle,
        'g': genreId,
        'sq': scriptQuality,
        'dr': directorReputation,
        'fr': isFranchise,
        'up': upfrontSalaryM,
        'ps': profitSharePct,
        'bt': boBonusThresholdM,
        'bm': boBonusM,
        'ot': ottBonusViewsM,
        'om': ottBonusM,
        'sqc': sequelCommitted,
        'mp': multiPictureCount,
        'ex': exclusive,
        'cc': creativeControl,
        'pd': promoDaysRequired,
        'bo': billingOrder,
        'sd': startDay,
        'ed': endDay,
        'riv': rivalOfferM,
        'rivN': rivalName,
        'st': status,
        'rd': round,
        'cd': createdDay,
        'dl': deadlineDay,
        'msg': lastMessage,
        'cup': counterUpfrontM,
        'cps': counterProfitSharePct,
        'cbm': counterBoBonusM,
        'com': counterOttBonusM,
        'acc': acceptanceScore,
      };

  factory TalentOffer.fromJson(Map<String, dynamic> j) => TalentOffer(
        id: _i(j['id']),
        talentId: _i(j['tid']),
        companyId: j['cid'] is String ? j['cid'] as String : '',
        projectMovieId: _i(j['mid']),
        projectSeriesId: _i(j['sid']),
        movieTitle: j['mt'] is String ? j['mt'] as String : '',
        genreId: j['g'] is String ? j['g'] as String : 'drama',
        scriptQuality: _d(j['sq'], 65),
        directorReputation: _d(j['dr'], 55),
        isFranchise: j['fr'] == true,
        upfrontSalaryM: _d(j['up'], 1),
        profitSharePct: _d(j['ps']),
        boBonusThresholdM: _d(j['bt'], 120),
        boBonusM: _d(j['bm']),
        ottBonusViewsM: _d(j['ot'], 20),
        ottBonusM: _d(j['om']),
        sequelCommitted: j['sqc'] == true,
        multiPictureCount: _i(j['mp'], 1),
        exclusive: j['ex'] == true,
        creativeControl: _d(j['cc'], 0.5),
        promoDaysRequired: _i(j['pd'], 10),
        billingOrder: _i(j['bo'], 1),
        startDay: _i(j['sd'], 1),
        endDay: _i(j['ed'], 120),
        rivalOfferM: _d(j['riv']),
        rivalName: j['rivN'] is String ? j['rivN'] as String : '',
        status: j['st'] is String ? j['st'] as String : 'open',
        round: _i(j['rd'], 1),
        createdDay: _i(j['cd'], 1),
        deadlineDay: _i(j['dl'], 15),
        lastMessage: j['msg'] is String ? j['msg'] as String : '',
        counterUpfrontM: _d(j['cup']),
        counterProfitSharePct: _d(j['cps']),
        counterBoBonusM: _d(j['cbm']),
        counterOttBonusM: _d(j['com']),
        acceptanceScore: _d(j['acc'], 0.5),
      );
}

// ── PART E: Structured Financial Forecasts ──────────────────────────────────

class ForecastPeriodPoint {
  const ForecastPeriodPoint({
    required this.label,
    required this.cashBaseM,
    required this.cashDownsideM,
    required this.firmCommitmentsM,
    required this.debtRepaymentsM,
    required this.licensingObligationsM,
    required this.marketingObligationsM,
    required this.theatricalLowM,
    required this.theatricalHighM,
    required this.ottLowM,
    required this.ottHighM,
  });

  final String label;
  final double cashBaseM;
  final double cashDownsideM;
  final double firmCommitmentsM;
  final double debtRepaymentsM;
  final double licensingObligationsM;
  final double marketingObligationsM;
  final double theatricalLowM;
  final double theatricalHighM;
  final double ottLowM;
  final double ottHighM;
}

class StructuredFinancialForecast {
  const StructuredFinancialForecast({
    required this.horizonLabel,
    required this.points,
    required this.totalFirmCommitmentsM,
    required this.totalDebtDueM,
    required this.downsideMinCashM,
    required this.warningSummary,
  });

  final String horizonLabel;
  final List<ForecastPeriodPoint> points;
  final double totalFirmCommitmentsM;
  final double totalDebtDueM;
  final double downsideMinCashM;
  final String warningSummary;
}

// ── PART F: Release-Day Result Snapshot ─────────────────────────────────────

class ReleaseResultSnapshot {
  ReleaseResultSnapshot({
    required this.id,
    required this.isMovie,
    required this.entityId,
    required this.title,
    required this.genreId,
    required this.releasedDay,
    required this.criticScore,
    required this.audienceScore,
    required this.primaryMetricLabel,
    required this.primaryMetricValueM,
    required this.regionalBreakdown,
    required this.competitorNote,
    required this.totalCostM,
    required this.studioIncomeM,
    required this.netOutcomeM,
    required this.verdictLabel,
    required this.explanation,
    required this.followUpRecommendations,
  });

  final int id;
  final bool isMovie;
  final int entityId;
  final String title;
  final String genreId;
  final int releasedDay;
  final double criticScore;
  final double audienceScore;
  final String primaryMetricLabel;
  final double primaryMetricValueM;
  final Map<String, double> regionalBreakdown;
  final String competitorNote;
  final double totalCostM;
  final double studioIncomeM;
  final double netOutcomeM;
  final String verdictLabel;
  final String explanation;
  final List<String> followUpRecommendations;

  Map<String, dynamic> toJson() => {
        'id': id,
        'im': isMovie,
        'eid': entityId,
        't': title,
        'g': genreId,
        'd': releasedDay,
        'cr': criticScore,
        'au': audienceScore,
        'pl': primaryMetricLabel,
        'pv': primaryMetricValueM,
        'rb': regionalBreakdown,
        'cn': competitorNote,
        'tc': totalCostM,
        'si': studioIncomeM,
        'no': netOutcomeM,
        'vd': verdictLabel,
        'ex': explanation,
        'fr': followUpRecommendations,
      };

  factory ReleaseResultSnapshot.fromJson(Map<String, dynamic> j) {
    final rbRaw = j['rb'] is Map ? j['rb'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return ReleaseResultSnapshot(
      id: _i(j['id']),
      isMovie: j['im'] != false,
      entityId: _i(j['eid']),
      title: j['t'] is String ? j['t'] as String : '',
      genreId: j['g'] is String ? j['g'] as String : 'drama',
      releasedDay: _i(j['d'], 1),
      criticScore: _d(j['cr'], 60),
      audienceScore: _d(j['au'], 60),
      primaryMetricLabel: j['pl'] is String ? j['pl'] as String : 'Gross',
      primaryMetricValueM: _d(j['pv']),
      regionalBreakdown: rbRaw.map((k, v) => MapEntry(k.toString(), _d(v))),
      competitorNote: j['cn'] is String ? j['cn'] as String : '',
      totalCostM: _d(j['tc']),
      studioIncomeM: _d(j['si']),
      netOutcomeM: _d(j['no']),
      verdictLabel: j['vd'] is String ? j['vd'] as String : 'PROFITABLE',
      explanation: j['ex'] is String ? j['ex'] as String : '',
      followUpRecommendations: j['fr'] is List ? (j['fr'] as List).whereType<String>().toList() : const [],
    );
  }
}

double _d(dynamic v, [double f = 0.0]) => v is num && v.isFinite ? v.toDouble() : f;
int _i(dynamic v, [int f = 0]) => v is num && v.isFinite ? v.toInt() : f;
