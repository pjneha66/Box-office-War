/// Phase 3: Strategic Movie & OTT Marketing Campaign Builder, 18-stage
/// Production-Gated Timeline, Trailer Performance & Recut Fatigue, and
/// Pre-Spend Marketing Intelligence (`bow_sim` v52).
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/markets_data.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/talent.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';

class MarketingTimelineStage {
  const MarketingTimelineStage({
    required this.id,
    required this.label,
    required this.minPhase, // 0=preProd/dev, 1=shooting, 2=postProd, 3=ready, 4=released
    required this.baseCostM,
    required this.reachGain,
    required this.awarenessGain,
    required this.interestGain,
    required this.sentimentShift,
    required this.advanceBoost,
    required this.maxUses,
  });

  final String id;
  final String label;
  final int minPhase;
  final double baseCostM;
  final double reachGain;
  final double awarenessGain;
  final double interestGain;
  final double sentimentShift;
  final double advanceBoost;
  final int maxUses;
}

class MarketingCampaignSystem {
  MarketingCampaignSystem._();

  /// Complete 18-stage movie marketing timeline gated by production progress!
  static const List<MarketingTimelineStage> movieStages = [
    MarketingTimelineStage(id: 'project_announcement', label: 'Project Announcement', minPhase: 0, baseCostM: 0.4, reachGain: 0.05, awarenessGain: 0.05, interestGain: 0.04, sentimentShift: 0.02, advanceBoost: 0.0, maxUses: 1),
    MarketingTimelineStage(id: 'casting_announcement', label: 'Casting Announcement', minPhase: 0, baseCostM: 0.6, reachGain: 0.07, awarenessGain: 0.07, interestGain: 0.06, sentimentShift: 0.03, advanceBoost: 0.0, maxUses: 1),
    MarketingTimelineStage(id: 'first_look', label: 'First Look Stills', minPhase: 1, baseCostM: 0.9, reachGain: 0.09, awarenessGain: 0.08, interestGain: 0.07, sentimentShift: 0.03, advanceBoost: 0.01, maxUses: 1),
    MarketingTimelineStage(id: 'character_posters', label: 'Character Posters', minPhase: 1, baseCostM: 1.1, reachGain: 0.09, awarenessGain: 0.06, interestGain: 0.06, sentimentShift: 0.03, advanceBoost: 0.02, maxUses: 2),
    MarketingTimelineStage(id: 'teaser', label: 'Teaser Trailer', minPhase: 2, baseCostM: 1.8, reachGain: 0.14, awarenessGain: 0.12, interestGain: 0.09, sentimentShift: 0.04, advanceBoost: 0.04, maxUses: 1),
    MarketingTimelineStage(id: 'trailer', label: 'Official Trailer', minPhase: 2, baseCostM: 4.2, reachGain: 0.24, awarenessGain: 0.22, interestGain: 0.15, sentimentShift: 0.06, advanceBoost: 0.09, maxUses: 2),
    MarketingTimelineStage(id: 'final_trailer', label: 'Final Trailer', minPhase: 3, baseCostM: 3.4, reachGain: 0.18, awarenessGain: 0.14, interestGain: 0.11, sentimentShift: 0.03, advanceBoost: 0.10, maxUses: 1),
    MarketingTimelineStage(id: 'tv_ads', label: 'Television Ad Spots', minPhase: 3, baseCostM: 5.2, reachGain: 0.24, awarenessGain: 0.19, interestGain: 0.10, sentimentShift: 0.02, advanceBoost: 0.08, maxUses: 2),
    MarketingTimelineStage(id: 'digital_ads', label: 'Digital Ad Buy', minPhase: 2, baseCostM: 2.6, reachGain: 0.19, awarenessGain: 0.14, interestGain: 0.09, sentimentShift: 0.02, advanceBoost: 0.05, maxUses: 3),
    MarketingTimelineStage(id: 'social_campaign', label: 'Social Media Blitz', minPhase: 1, baseCostM: 3.0, reachGain: 0.20, awarenessGain: 0.15, interestGain: 0.12, sentimentShift: 0.04, advanceBoost: 0.06, maxUses: 3),
    MarketingTimelineStage(id: 'press_tour', label: 'Press Tour & Junkets', minPhase: 3, baseCostM: 2.4, reachGain: 0.13, awarenessGain: 0.10, interestGain: 0.08, sentimentShift: 0.05, advanceBoost: 0.04, maxUses: 2),
    MarketingTimelineStage(id: 'music_release', label: 'Soundtrack / Single Drop', minPhase: 2, baseCostM: 1.4, reachGain: 0.10, awarenessGain: 0.09, interestGain: 0.10, sentimentShift: 0.05, advanceBoost: 0.03, maxUses: 1),
    MarketingTimelineStage(id: 'fan_screenings', label: 'Fan Screenings', minPhase: 3, baseCostM: 1.5, reachGain: 0.06, awarenessGain: 0.06, interestGain: 0.12, sentimentShift: 0.10, advanceBoost: 0.06, maxUses: 2),
    MarketingTimelineStage(id: 'festival_campaign', label: 'Festival Campaign', minPhase: 2, baseCostM: 2.2, reachGain: 0.08, awarenessGain: 0.08, interestGain: 0.11, sentimentShift: 0.09, advanceBoost: 0.03, maxUses: 1),
    MarketingTimelineStage(id: 'celebrity_interviews', label: 'Celebrity Interviews', minPhase: 3, baseCostM: 1.3, reachGain: 0.10, awarenessGain: 0.08, interestGain: 0.07, sentimentShift: 0.04, advanceBoost: 0.03, maxUses: 2),
    MarketingTimelineStage(id: 'advance_sales', label: 'Advance Ticket Push', minPhase: 3, baseCostM: 2.6, reachGain: 0.10, awarenessGain: 0.08, interestGain: 0.10, sentimentShift: 0.03, advanceBoost: 0.18, maxUses: 2),
    MarketingTimelineStage(id: 'premiere', label: 'Red-Carpet Premiere', minPhase: 3, baseCostM: 3.6, reachGain: 0.14, awarenessGain: 0.13, interestGain: 0.13, sentimentShift: 0.09, advanceBoost: 0.08, maxUses: 1),
    MarketingTimelineStage(id: 'post_release_wom', label: 'Post-Release WOM Push', minPhase: 4, baseCostM: 2.1, reachGain: 0.09, awarenessGain: 0.06, interestGain: 0.11, sentimentShift: 0.08, advanceBoost: 0.0, maxUses: 2),
  ];

  static const List<({String id, String label, double baseCostM, double discountPct, int trialDays, String desc})> ottCampaignTypes = [
    (id: 'launch', label: 'Platform Launch Blitz', baseCostM: 8.0, discountPct: 0.0, trialDays: 0, desc: 'Broad brand awareness push across launched markets.'),
    (id: 'acquisition', label: 'Subscriber Acquisition', baseCostM: 5.5, discountPct: 0.0, trialDays: 0, desc: 'Performance ads driving new paying signups.'),
    (id: 'original_series', label: 'Original Series Spotlight', baseCostM: 3.8, discountPct: 0.0, trialDays: 0, desc: 'Promotes flagship delivered series to lift retention & adds.'),
    (id: 'original_movie', label: 'Original Movie Event', baseCostM: 3.5, discountPct: 0.0, trialDays: 0, desc: 'Highlights delivered original films across digital channels.'),
    (id: 'homepage', label: 'Homepage Feature Push', baseCostM: 1.2, discountPct: 0.0, trialDays: 0, desc: 'Boosts completion and catalog engagement internally.'),
    (id: 'regional', label: 'Regional Content Promo', baseCostM: 3.2, discountPct: 0.0, trialDays: 0, desc: 'Targeted language campaign in local markets.'),
    (id: 'free_trial', label: 'Free Trial Offer (14d)', baseCostM: 4.5, discountPct: 0.0, trialDays: 14, desc: 'Trial lift with elevated conversion risk & near-term churn.'),
    (id: 'promo_pricing', label: 'Promo Pricing (30% Off)', baseCostM: 2.0, discountPct: 0.30, trialDays: 0, desc: 'Discounts monthly price to accelerate adds at lower ARPU.'),
    (id: 'referral', label: 'Member Referral Program', baseCostM: 2.8, discountPct: 0.0, trialDays: 0, desc: 'Rewards active subscribers for inviting households.'),
    (id: 'franchise_collection', label: 'Franchise Hub Promo', baseCostM: 2.4, discountPct: 0.0, trialDays: 0, desc: 'Drives franchise bingeing & lower churn.'),
    (id: 'win_back', label: 'Win-Back Campaign', baseCostM: 3.4, discountPct: 0.20, trialDays: 0, desc: 'Targets churned ex-subscribers with discounted return offer.'),
    (id: 'retention', label: 'Loyalty Retention Push', baseCostM: 2.6, discountPct: 0.0, trialDays: 0, desc: 'Reduces monthly churn across core subscribers.'),
    (id: 'annual_promo', label: 'Annual Plan Promo', baseCostM: 3.0, discountPct: 0.15, trialDays: 0, desc: 'Shifts subs onto stickier annual commitments (ARPU discount).'),
  ];

  static int phaseRank(ProductionPhase p) => switch (p) {
        ProductionPhase.development => 0,
        ProductionPhase.preProduction => 0,
        ProductionPhase.shooting => 1,
        ProductionPhase.reshoot => 2,
        ProductionPhase.postProduction => 2,
        ProductionPhase.ready => 3,
        ProductionPhase.released => 4,
        ProductionPhase.cancelled => -1,
      };

  static MarketingTimelineStage? stageById(String id) {
    for (final s in movieStages) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Launches a production-gated movie marketing stage (trailers require real footage!).
  static SimResult<MovieEntity> runGatedStage(
    WorldState state, {
    required int movieId,
    required String stageId,
  }) {
    final m = state.movieById(movieId);
    if (m == null || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Movie not found or cancelled.');
    }
    final st = stageById(stageId);
    if (st == null) return const SimResult.failure('Unknown marketing stage.');
    final rank = phaseRank(m.phase);
    if (rank < st.minPhase) {
      final needed = switch (st.minPhase) {
        1 => 'Principal Photography',
        2 => 'Post-Production (footage required)',
        3 => 'Ready for Release',
        4 => 'Released (post-release only)',
        _ => 'Pre-Production',
      };
      return SimResult.failure('${st.label} requires $needed first.');
    }
    if (m.phase == ProductionPhase.released && st.id == 'post_release_wom' && !m.inTheaters) {
      return const SimResult.failure('Post-release WOM push requires an active theatrical run.');
    }
    if (m.phase == ProductionPhase.released && st.minPhase < 4) {
      return const SimResult.failure('Pre-release campaigns are locked after launch.');
    }
    final uses = m.marketing.actionCounts[st.id] ?? 0;
    if (uses >= st.maxUses) {
      return SimResult.failure('${st.label} reached max uses (${st.maxUses}x).');
    }
    final scaleMult = switch (m.scale) {
      MovieScale.micro => 0.35,
      MovieScale.indie => 0.70,
      MovieScale.mid => 1.25,
      MovieScale.event => 2.15,
      MovieScale.tentpole => 3.10,
    };
    final cost = SimMath.round2(st.baseCostM * scaleMult);
    final comp = state.companyById(m.ownerCompanyId)!;
    if (!state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('${st.label} requires ${SimMath.formatMoney(cost)}.');
    }
    comp.ledger.spend(TxCategory.marketing, cost, idempotencyKey: 'mstage_${m.id}_${st.id}_$uses');
    m.marketing.spendM = SimMath.round2(m.marketing.spendM + cost);
    m.marketing.actionCounts[st.id] = uses + 1;

    // Trailers run the rich TrailerPerformance model (can backlash if weak!)
    if (st.id == 'teaser' || st.id == 'trailer' || st.id == 'final_trailer') {
      final tp = evaluateTrailer(state, m, cutNumber: m.trailerHistory.length + 1);
      m.trailerHistory.add(tp);
      m.marketing.trailerPerformance = SimMath.round1((tp.positiveSentiment * 100.0).clamp(10, 99));
      m.marketing.awareness = SimMath.round4(SimMath.clamp(m.marketing.awareness + tp.awarenessDelta, 0, 0.99));
      m.marketing.interest = SimMath.round4(SimMath.clamp(m.marketing.interest + tp.anticipationDelta, 0.05, 0.99));
      m.marketing.sentiment = SimMath.round4(SimMath.clamp(m.marketing.sentiment + (tp.positiveSentiment - 0.55) * 0.25, 0.10, 0.98));
      m.marketing.advanceBookingsM = SimMath.round2(m.marketing.advanceBookingsM + tp.advanceBookingBoostM);
      return SimResult.success(m, '${st.label} [${tp.verdict}]: ${tp.summary}');
    }

    final rep = SimMath.powSafe(0.66, uses);
    // Cumulative fatigue & backlash risk if sentiment is weak or stage over-used
    final fatiguePenalty = (uses >= 2 || m.marketing.sentiment < 0.35) ? 0.72 : 1.0;
    m.marketing.reach = SimMath.round4(SimMath.clamp(m.marketing.reach + st.reachGain * rep * fatiguePenalty * (1.0 - m.marketing.reach).clamp(0.08, 1.0), 0, 0.99));
    m.marketing.awareness = SimMath.round4(SimMath.clamp(m.marketing.awareness + st.awarenessGain * rep * fatiguePenalty * (1.0 - m.marketing.awareness).clamp(0.08, 1.0), 0, 0.99));
    m.marketing.interest = SimMath.round4(SimMath.clamp(m.marketing.interest + st.interestGain * rep * fatiguePenalty * (1.0 - m.marketing.interest).clamp(0.08, 1.0), 0, 0.99));
    final sentDelta = (uses >= 2 && m.marketing.sentiment < 0.45) ? -0.025 : st.sentimentShift * rep;
    m.marketing.sentiment = SimMath.round4(SimMath.clamp(m.marketing.sentiment + sentDelta, 0.10, 0.98));
    final advM = SimMath.round2(m.budgetM * 0.07 * st.advanceBoost * (0.6 + m.marketing.interest) * rep);
    m.marketing.advanceBookingsM = SimMath.round2(m.marketing.advanceBookingsM + advM);
    if (m.phase == ProductionPhase.released && st.id == 'post_release_wom') {
      m.wordOfMouth = SimMath.round4(SimMath.clamp(m.wordOfMouth + 0.06 * rep, 0.15, 0.98));
    }
    return SimResult.success(m, '${st.label} launched (${SimMath.formatMoney(cost)}). Awareness ${(m.marketing.awareness * 100).round()}%.');
  }

  /// Detailed trailer evaluation with negative backlash & recut fatigue!
  static TrailerPerformance evaluateTrailer(WorldState state, MovieEntity m, {required int cutNumber}) {
    final editorSkill = state.talentById(m.crewIds['editor'] ?? 0)?.skill ?? 58.0;
    final starSum = m.leadCastIds.map(state.talentById).whereType<TalentMember>().fold(0.0, (s, t) => s + t.starPower);
    final footageQ = m.qualityOverall > 0 ? m.qualityOverall : m.scriptQuality;
    final editQ = SimMath.clamp(editorSkill * 0.65 + m.postProduction.editingEffort * 28.0 + state.rng.gauss(stdDev: 5.5), 25, 98);
    final recutFatigue = cutNumber > 1 ? SimMath.powSafe(0.76, cutNumber - 1) : 1.0;
    final trend = state.economy.genreTrends[m.genreId] ?? 1.0;
    final fran = m.franchiseId > 0 ? 1.25 : 1.0;

    final rawAppeal = (footageQ * 0.48 + editQ * 0.34 + starSum.clamp(0, 12) * 1.4) * trend * fran * recutFatigue + state.rng.gauss(stdDev: 7.5);
    final posSent = SimMath.round4(SimMath.clamp((rawAppeal - 18.0) / 86.0, 0.18, 0.94));
    final negSent = SimMath.round4(SimMath.clamp(1.0 - posSent - 0.14, 0.04, 0.72));
    final viewsM = SimMath.round2(
      ((4.0 + m.budgetM * 0.45 + starSum * 4.2) * fran * (0.55 + posSent * 0.95) * recutFatigue * state.rng.rangeDouble(0.85, 1.22))
          .clamp(0.4, 240.0),
    );
    final engagement = SimMath.round4(SimMath.clamp(0.03 + posSent * 0.12, 0.02, 0.24));

    final awDelta = SimMath.round4(SimMath.clamp(0.18 * recutFatigue * (0.5 + posSent * 0.7), 0.04, 0.28));
    // Weak trailer CAN damage anticipation (negative delta)!
    final antDelta = posSent < 0.42
        ? SimMath.round4(-0.08 * (1.0 - posSent))
        : SimMath.round4(0.14 * posSent * recutFatigue);
    final advBoost = posSent >= 0.45
        ? SimMath.round2(m.budgetM * 0.06 * posSent * recutFatigue)
        : 0.0;
    final verdict = posSent >= 0.76
        ? 'VIRAL'
        : (posSent >= 0.58 ? 'STRONG' : (posSent >= 0.42 ? 'MIXED' : 'BACKLASH'));

    final summary = verdict == 'BACKLASH'
        ? 'Cut #$cutNumber drew ${SimMath.formatMillions(viewsM)} views but negative backlash (${(negSent * 100).round()}% dislike) hurt anticipation. Consider recutting.'
        : 'Cut #$cutNumber hit ${SimMath.formatMillions(viewsM)} views · ${(posSent * 100).round()}% positive · +${(awDelta * 100).round()}% awareness${advBoost > 0 ? ' · +${SimMath.formatMoney(advBoost)} advance tickets' : ''}.';

    return TrailerPerformance(
      cutNumber: cutNumber,
      editingQuality: SimMath.round1(editQ),
      footageQuality: SimMath.round1(footageQ),
      viewsM: viewsM,
      engagementRate: engagement,
      positiveSentiment: posSent,
      negativeSentiment: negSent,
      awarenessDelta: awDelta,
      anticipationDelta: antDelta,
      advanceBookingBoostM: advBoost,
      verdict: verdict,
      summary: summary,
      launchDay: state.calendar.dayIndex,
    );
  }

  /// Pre-spend marketing forecast for either a movie or OTT campaign!
  static MarketingForecast forecastCampaign(
    WorldState state, {
    required String entityType,
    required double budgetM,
    required List<String> channels,
    required String targetRegion,
    required int durationDays,
    int movieId = 0,
    int platformId = 0,
  }) {
    final mDef = targetRegion == 'ALL' ? null : MarketsData.byId(targetRegion);
    final channelMult = 0.72 + (channels.length.clamp(1, 5) * 0.11);
    final durMult = SimMath.clamp(durationDays / 21.0, 0.55, 1.35);
    final sat = SimMath.saturate(budgetM, 18.0, 14.0);
    final estReach = SimMath.round4(SimMath.clamp((sat / 36.0) * channelMult * durMult, 0.04, 0.92));
    final awGain = SimMath.round4(SimMath.clamp(estReach * 0.42, 0.02, 0.48));
    double poolM;
    if (mDef != null) {
      poolM = mDef.addressableOttHouseholdsM;
    } else if (platformId > 0) {
      final plat = state.platformById(platformId);
      final launched = plat?.territories.values.where((t) => t.launched).toList() ?? const [];
      poolM = launched.isEmpty
          ? 120.0
          : launched.fold(0.0, (s, tm) => s + MarketsData.byId(tm.marketId).addressableOttHouseholdsM);
    } else {
      poolM = MarketsData.markets.fold(0.0, (s, md) => s + md.addressableOttHouseholdsM) * 0.35;
    }
    final overlapCount = state.marketingCampaigns
        .where((c) => c.active && ((movieId > 0 && c.entityId == movieId) || (platformId > 0 && c.platformId == platformId)))
        .length;
    final overlapMult = SimMath.powSafe(0.84, overlapCount);
    final convMid = SimMath.round4((poolM * estReach * overlapMult * (entityType == 'ott' ? 0.012 : 0.008)).clamp(0.02, 12.0));
    final convLow = SimMath.round4(convMid * 0.52);
    final convHigh = SimMath.round4(convMid * 1.62);
    final cac = convMid > 0.01 ? SimMath.round2(budgetM / convMid) : 999.0;

    final rivals = state.movies.where((x) => x.inTheaters || (x.plannedReleaseDay > state.calendar.dayIndex && x.plannedReleaseDay <= state.calendar.dayIndex + durationDays)).length;
    final risks = <String>[
      if (budgetM >= 35) 'High spend hits steep diminishing returns above \$35M.',
      if (rivals >= 4) 'Crowded market ($rivals active/upcoming rival films) raises CPMs.',
      if (channels.length == 1) 'Single-channel mix limits demographic reach.',
      if (risksEmpty(budgetM, rivals)) 'Balanced spend & channel mix; results still depend on content reception.',
    ];
    return MarketingForecast(
      estimatedReach: estReach,
      conversionLowM: convLow,
      conversionHighM: convHigh,
      estimatedCacUsd: cac,
      expectedAwarenessGain: awGain,
      breakevenNote: entityType == 'ott'
          ? 'At ~\$10 ARPU & 55% margin, need ~${SimMath.formatMillions((budgetM / 35.0).clamp(0.05, 50.0))} retained subs to pay back.'
          : 'Needs ~${SimMath.formatMoney((budgetM / 0.48).clamp(1.0, 400.0))} extra WW box office to recoup ad spend.',
      competitorActivityNote: '$rivals competing release(s) active during campaign window.',
      risks: risks,
    );
  }

  static bool risksEmpty(double b, int r) => b < 35 && r < 4;

  /// Launches a strategic Movie or OTT Marketing Campaign with NO guaranteed outcomes.
  static SimResult<MarketingCampaign> launchCampaign(
    WorldState state, {
    required String entityType, // movie or ott
    int movieId = 0,
    int platformId = 0,
    required String objective,
    required String targetAudience,
    required String targetRegion,
    required double budgetM,
    required int durationDays,
    required List<String> channels,
    required String creativeDirection,
    double discountPct = 0.0,
    int trialDays = 0,
  }) {
    final safeBud = SimMath.round2(budgetM.clamp(0.5, 120.0));
    final comp = entityType == 'ott'
        ? state.companyById(state.platformById(platformId)?.ownerCompanyId ?? '')
        : state.companyById(state.movieById(movieId)?.ownerCompanyId ?? '');
    if (comp == null || !comp.isActive) return const SimResult.failure('Owner company unavailable.');
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < safeBud) {
      return SimResult.failure('Campaign budget requires ${SimMath.formatMoney(safeBud)}.');
    }

    final fc = forecastCampaign(
      state,
      entityType: entityType,
      budgetM: safeBud,
      channels: channels.isEmpty ? const ['digital'] : channels,
      targetRegion: targetRegion,
      durationDays: durationDays,
      movieId: movieId,
      platformId: platformId,
    );

    final id = state.ids.next();
    comp.ledger.spend(
      entityType == 'ott' ? TxCategory.ottMarketing : TxCategory.marketing,
      safeBud,
      idempotencyKey: 'camp_$id',
    );

    // Apply uncertain simulated result (can underperform or beat forecast!)
    final luck = SimMath.clamp(1.0 + state.rng.gauss(stdDev: 0.24), 0.38, 1.65);
    final actualAw = SimMath.round4((fc.expectedAwarenessGain * luck).clamp(0.01, 0.50));
    var actualConv = SimMath.round4((fc.conversionLowM + (fc.conversionHighM - fc.conversionLowM) * ((luck - 0.35) / 1.30)).clamp(0.0, fc.conversionHighM));
    var totalSpentM = safeBud;
    var outcome = '';

    if (entityType == 'movie') {
      final m = state.movieById(movieId);
      if (m == null) return const SimResult.failure('Movie missing.');
      m.marketing.spendM = SimMath.round2(m.marketing.spendM + safeBud);
      m.marketing.awareness = SimMath.round4(SimMath.clamp(m.marketing.awareness + actualAw * (1.0 - m.marketing.awareness).clamp(0.1, 1.0), 0, 0.99));
      m.marketing.reach = SimMath.round4(SimMath.clamp(m.marketing.reach + fc.estimatedReach * luck * 0.5, 0, 0.99));
      m.marketing.interest = SimMath.round4(SimMath.clamp(m.marketing.interest + actualAw * 0.65, 0, 0.99));
      if (luck < 0.72) {
        m.marketing.sentiment = SimMath.round4(SimMath.clamp(m.marketing.sentiment - 0.04, 0.1, 0.98));
        outcome = 'Campaign underperformed creative expectations (+${(actualAw * 100).round()}% aw).';
      } else {
        outcome = 'Strong reach across ${channels.join(', ')} (+${(actualAw * 100).round()}% aw).';
      }
    } else {
      final plat = state.platformById(platformId);
      if (plat == null || !plat.active) return const SimResult.failure('Platform missing.');
      // Real ledger-backed promotional discount cost (cash-checked & included in spentM/CAC!)
      if (discountPct > 0) {
        final promoCost = SimMath.round2(plat.currentSubRevenueMonthlyM * discountPct * 0.18);
        if (promoCost > 0.05 && (state.sandboxMode || comp.cashM >= promoCost)) {
          if (comp.ledger.spend(TxCategory.ottMarketing, promoCost, idempotencyKey: 'camp_disc_$id')) {
            totalSpentM = SimMath.round2(totalSpentM + promoCost);
          }
        }
      }
      // Retention / loyalty campaigns lower churn slightly via satisfaction, acquisition adds finite demand!
      if (objective == 'retention' || objective == 'franchise_collection' || objective == 'homepage') {
        plat.satisfaction = SimMath.clamp(plat.satisfaction + 0.045 * luck, 0.15, 0.98);
        actualConv = 0.0;
        outcome = 'Boosted engagement & satisfaction (${(plat.satisfaction * 100).round()}%) with zero guaranteed sub minting.';
      } else {
        final appliedAdds = SimMath.round4((actualConv * (plat.catalogFreshness * 0.7 + 0.3)).clamp(0.0, 4.5));
        actualConv = appliedAdds;
        plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + appliedAdds);
        if (trialDays > 0) {
          plat.subscriberCohorts.postFinaleChurnBoost = SimMath.round4(
            (plat.subscriberCohorts.postFinaleChurnBoost + 0.008).clamp(0.0, 0.14),
          );
        }
        final cac = appliedAdds > 0.005 ? SimMath.round2(totalSpentM / appliedAdds) : 999.0;
        outcome = 'Est. +${SimMath.formatMillions(appliedAdds)} trial/acquisition lift (CAC \$${cac.toStringAsFixed(1)}).';
      }
    }

    final camp = MarketingCampaign(
      id: id,
      entityType: entityType,
      entityId: entityType == 'ott' ? platformId : movieId,
      platformId: platformId,
      objective: objective,
      targetAudience: targetAudience,
      targetRegion: targetRegion,
      budgetM: safeBud,
      durationDays: durationDays.clamp(7, 90),
      remainingDays: durationDays.clamp(7, 90),
      channels: List.of(channels.isEmpty ? const ['digital'] : channels),
      creativeDirection: creativeDirection,
      startDay: state.calendar.dayIndex,
      discountPct: discountPct,
      trialDays: trialDays,
      estimatedReach: fc.estimatedReach,
      actualReach: SimMath.round4((fc.estimatedReach * luck).clamp(0.02, 0.98)),
      actualAwarenessGain: actualAw,
      actualConversionsM: actualConv,
      actualCacUsd: actualConv > 0.005 ? SimMath.round2(totalSpentM / actualConv) : 999.0,
      spentM: totalSpentM,
      active: durationDays > 0,
      outcomeSummary: outcome,
    );
    state.marketingCampaigns.insert(0, camp);
    if (state.marketingCampaigns.length > 60) state.marketingCampaigns.removeLast();
    return SimResult.success(camp, outcome);
  }

  /// Advances active marketing campaigns daily so duration/overlap fatigue is real.
  static void tickDaily(WorldState state) {
    for (final c in state.marketingCampaigns) {
      if (!c.active) continue;
      c.remainingDays = (c.remainingDays - 1).clamp(0, 365);
      if (c.remainingDays <= 0) {
        c.active = false;
      }
    }
  }
}
