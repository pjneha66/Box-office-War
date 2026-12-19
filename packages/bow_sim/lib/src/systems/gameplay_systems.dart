/// High-agency v51 gameplay systems built directly on `bow_sim`:
/// - `RightsNegotiationSystem`: multi-round bargaining, rival competing offers,
///   deadlines, bundles, first-look deals, and walk-aways.
/// - `ProgrammingCalendarSystem`: 12-month OTT slate planning, drought & fatigue
///   modeling, competing premiere checks, and daily launch execution.
/// - `ProgressionSystem`: career progression tiers (Movie / OTT / Combined),
///   data-driven executive memos, board targets, and release verdicts.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/v51_models.dart';
import '../models/world_state.dart';
import 'rights_system.dart';

class RightsNegotiationSystem {
  RightsNegotiationSystem._();

  static SimResult<RightsNegotiation> startNegotiation(
    WorldState state, {
    required int titleId,
    required String counterpartyCompanyId,
    required int counterpartyPlatformId,
    required bool playerIsBuyer,
    required RightsScope scope,
    required List<String> territories,
    required int durationDays,
    required double offeredPriceM,
    double revSharePct = 0.0,
    double minimumGuaranteeM = 0.0,
    bool renewalOption = false,
    int bundleCount = 1,
    bool firstLookDeal = false,
  }) {
    final title = state.titleById(titleId);
    final cp = state.companyById(counterpartyCompanyId);
    if (title == null || cp == null || !cp.isActive) {
      return const SimResult.failure('Select an eligible company and title.');
    }
    if (cp.id == state.playerCompanyId) {
      return const SimResult.failure('Cannot negotiate against your own company.');
    }
    if (offeredPriceM < 0) {
      return const SimResult.failure('Price must be non-negative.');
    }

    final targetPlatId = counterpartyPlatformId > 0
        ? counterpartyPlatformId
        : (state.platformsOwnedBy(cp.id).isEmpty ? 0 : state.platformsOwnedBy(cp.id).first.id);

    if (playerIsBuyer && targetPlatId <= 0 && state.playerPrimaryPlatform == null) {
      return const SimResult.failure('Launch an OTT platform before acquiring streaming rights.');
    }

    final safeTerr = territories.isEmpty ? const ['ALL'] : List.of(territories);
    final startDay = state.calendar.dayIndex;
    final expDay = durationDays <= 0 ? 0 : startDay + durationDays;
    if (RightsSystem.hasExclusivityConflict(
      state: state,
      titleId: titleId,
      scope: scope,
      territories: safeTerr,
      startDay: startDay,
      expiryDay: expDay,
    )) {
      return const SimResult.failure('Conflicting exclusive rights already exist in those territories.');
    }

    final fair = RightsSystem.fairRightsValueM(
      titleValueM: title.catalogValueM * bundleCount.clamp(1, 8) * (bundleCount > 1 ? 0.84 : 1.0),
      audienceDemand: title.audienceDemand,
      scope: scope,
      durationDays: durationDays,
    );

    // Rival competing offer if title is attractive
    final rivals = state.platforms
        .where((p) =>
            p.active &&
            p.ownerCompanyId != state.playerCompanyId &&
            p.ownerCompanyId != cp.id)
        .toList();
    var rivalOffer = 0.0;
    var rivalName = '';
    if (!playerIsBuyer && rivals.isNotEmpty && title.quality >= 64) {
      rivals.sort((a, b) => b.totalPaidSubscribersM.compareTo(a.totalPaidSubscribersM));
      rivalName = rivals.first.name;
      rivalOffer = SimMath.round2(fair * (0.86 + state.rng.nextDouble() * 0.24));
    }

    final neg = RightsNegotiation(
      id: state.ids.next(),
      titleId: titleId,
      initiatorCompanyId: state.playerCompanyId,
      counterpartyCompanyId: cp.id,
      counterpartyPlatformId: targetPlatId,
      playerIsBuyer: playerIsBuyer,
      scope: scope,
      territories: safeTerr,
      durationDays: durationDays,
      offeredPriceM: SimMath.round2(offeredPriceM),
      counterPriceM: 0.0,
      revSharePct: SimMath.clamp(revSharePct, 0.0, 0.40),
      minimumGuaranteeM: SimMath.round2(minimumGuaranteeM.clamp(0.0, fair * 1.2)),
      renewalOption: renewalOption,
      bundleCount: bundleCount.clamp(1, 8),
      firstLookDeal: firstLookDeal,
      round: 1,
      createdDay: startDay,
      deadlineDay: startDay + 14,
      rivalCompetingOfferM: rivalOffer,
      rivalBidderName: rivalName,
    );

    _evaluateCounterpartyResponse(state, neg, fair, cp.aggression);
    state.negotiations.insert(0, neg);
    if (state.negotiations.length > 40) state.negotiations.removeLast();
    return SimResult.success(neg, neg.lastMessage);
  }

  static SimResult<RightsNegotiation> counterOffer(
    WorldState state, {
    required int negotiationId,
    required double newPriceM,
    double? newRevSharePct,
    int? newDurationDays,
    bool? renewalOption,
  }) {
    final matches = state.negotiations.where((n) => n.id == negotiationId && n.isOpen).toList();
    if (matches.isEmpty) return const SimResult.failure('Negotiation is closed.');
    final neg = matches.first;
    final title = state.titleById(neg.titleId);
    final cp = state.companyById(neg.counterpartyCompanyId);
    if (title == null || cp == null) return const SimResult.failure('Deal parties missing.');

    neg.round++;
    neg.offeredPriceM = SimMath.round2(newPriceM.clamp(0.1, 1500.0));
    if (newRevSharePct != null) neg.revSharePct = SimMath.clamp(newRevSharePct, 0.0, 0.40);
    if (newDurationDays != null) neg.durationDays = newDurationDays.clamp(0, 1825);
    if (renewalOption != null) neg.renewalOption = renewalOption;
    neg.deadlineDay = state.calendar.dayIndex + 10;

    final fair = RightsSystem.fairRightsValueM(
      titleValueM: title.catalogValueM * neg.bundleCount * (neg.bundleCount > 1 ? 0.84 : 1.0),
      audienceDemand: title.audienceDemand,
      scope: neg.scope,
      durationDays: neg.durationDays,
    );
    _evaluateCounterpartyResponse(state, neg, fair, cp.aggression);
    return SimResult.success(neg, neg.lastMessage);
  }

  static void _evaluateCounterpartyResponse(
    WorldState state,
    RightsNegotiation neg,
    double fair,
    double aggression,
  ) {
    final cp = state.companyById(neg.counterpartyCompanyId);
    final optAdj = (neg.renewalOption ? 0.04 : 0.0) + (neg.firstLookDeal ? 0.05 : 0.0);
    final revCredit = neg.revSharePct * fair * 0.85;
    final mgCredit = neg.minimumGuaranteeM * 0.35;
    final effOffer = neg.offeredPriceM + revCredit + mgCredit;

    if (neg.playerIsBuyer) {
      // AI is selling rights to player
      final reserve = SimMath.round2(fair * (0.94 + aggression * 0.14 + optAdj));
      if (effOffer >= reserve) {
        neg.status = 'countered';
        neg.counterPriceM = neg.offeredPriceM;
        neg.lastMessage = '${cp?.name ?? 'Seller'} accepts your terms at ${SimMath.formatMoney(neg.offeredPriceM)} — tap Sign Deal to execute.';
      } else if (neg.round >= 4 || effOffer < reserve * 0.52) {
        neg.status = 'rejected';
        neg.lastMessage = '${cp?.name ?? 'Seller'} walked away (too far from ${SimMath.formatMoney(reserve)} valuation).';
      } else {
        final counter = SimMath.round2(((reserve - revCredit * 0.5) * 0.65 + neg.offeredPriceM * 0.35).clamp(0.4, 1200.0));
        neg.status = 'countered';
        neg.counterPriceM = counter;
        neg.lastMessage = '${cp?.name ?? 'Seller'} counters at ${SimMath.formatMoney(counter)} (${(neg.revSharePct * 100).round()}% rev share).';
      }
    } else {
      // AI is buying rights from player
      final maxPay = SimMath.round2(fair * (1.06 + (1.0 - aggression) * 0.12) *
          ((cp != null && cp.cashM < fair * 1.4) ? 0.82 : 1.0));
      if (effOffer <= maxPay && (cp == null || cp.cashM >= neg.offeredPriceM)) {
        neg.status = 'countered';
        neg.counterPriceM = neg.offeredPriceM;
        neg.lastMessage = '${cp?.name ?? 'Buyer'} approves ${SimMath.formatMoney(neg.offeredPriceM)} — tap Sign Deal to close.';
      } else if (neg.round >= 4 || (cp != null && cp.cashM < neg.offeredPriceM * 0.45)) {
        neg.status = 'rejected';
        neg.lastMessage = '${cp?.name ?? 'Buyer'} passed on the deal due to budget/valuation limits.';
      } else {
        final counter = SimMath.round2((maxPay * 0.68 + neg.offeredPriceM * 0.32).clamp(0.4, cp?.cashM ?? 400.0));
        neg.status = 'countered';
        neg.counterPriceM = counter;
        neg.lastMessage = '${cp?.name ?? 'Buyer'} counters at ${SimMath.formatMoney(counter)}.';
      }
    }
  }

  static SimResult<LicenseContract> acceptOffer(
    WorldState state, {
    required int negotiationId,
    required int playerPlatformId,
  }) {
    final matches = state.negotiations.where((n) => n.id == negotiationId && n.isOpen).toList();
    if (matches.isEmpty) return const SimResult.failure('Negotiation closed.');
    final neg = matches.first;
    final price = neg.counterPriceM > 0 ? neg.counterPriceM : neg.offeredPriceM;
    final targetPlatId = neg.playerIsBuyer ? playerPlatformId : neg.counterpartyPlatformId;
    if (targetPlatId <= 0) return const SimResult.failure('Select a streaming platform.');

    final res = RightsSystem.executeLicense(
      state: state,
      titleId: neg.titleId,
      licenseePlatformId: targetPlatId,
      scope: neg.scope,
      territories: neg.territories,
      durationDays: neg.durationDays,
      feeUpfrontM: price,
      revSharePct: neg.revSharePct,
      autoRenew: neg.renewalOption,
    );
    if (!res.ok) return res;

    // Optional bundled sibling titles
    if (neg.bundleCount > 1) {
      final t = state.titleById(neg.titleId);
      if (t != null) {
        final siblings = state.titles
            .where((x) =>
                x.id != t.id &&
                x.ownerCompanyId == t.ownerCompanyId &&
                !state.contracts.any((c) => c.active && c.titleId == x.id && c.licenseePlatformId == targetPlatId))
            .take(neg.bundleCount - 1);
        for (final s in siblings) {
          RightsSystem.executeLicense(
            state: state,
            titleId: s.id,
            licenseePlatformId: targetPlatId,
            scope: RightsScope.nonExclusive,
            territories: neg.territories,
            durationDays: neg.durationDays,
            feeUpfrontM: 0.0, // already priced inside bundle!
            autoRenew: neg.renewalOption,
          );
        }
      }
    }

    if (neg.firstLookDeal) {
      final studioId = neg.playerIsBuyer ? neg.counterpartyCompanyId : state.playerCompanyId;
      RightsSystem.signOutputDeal(
        state,
        studioCompanyId: studioId,
        platformId: targetPlatId,
        titleCount: 3,
        feeMultiplier: 1.08,
      );
    }

    neg.status = 'accepted';
    neg.lastMessage = 'Deal signed for ${SimMath.formatMoney(price)}.';
    state.emitNews(
      category: NewsCategory.subscriptionWar,
      headline: 'Rights deal signed: ${state.titleById(neg.titleId)?.title ?? 'Title'} (${SimMath.formatMoney(price)})',
      detail: '${neg.scope.label}${neg.bundleCount > 1 ? ' · ${neg.bundleCount}-title bundle' : ''}${neg.firstLookDeal ? ' + First-Look' : ''}.',
      sourceEntityType: 'title',
      sourceEntityId: '${neg.titleId}',
    );
    return res;
  }

  static SimResult<String> walkAway(WorldState state, int negotiationId) {
    final matches = state.negotiations.where((n) => n.id == negotiationId && n.isOpen).toList();
    if (matches.isEmpty) return const SimResult.failure('Negotiation already closed.');
    matches.first
      ..status = 'rejected'
      ..lastMessage = 'You walked away from the table.';
    return const SimResult.success('closed', 'Walked away from negotiation.');
  }

  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final n in state.negotiations) {
      if (n.isOpen && today > n.deadlineDay) {
        n.status = 'expired';
        n.lastMessage = 'Negotiation deadline expired.';
      }
    }
  }
}

class ProgrammingCalendarSystem {
  ProgrammingCalendarSystem._();

  static const Map<String, ({double baseCostM, double freshnessBoost, double subLiftBase})> slotSpecs = {
    'original_movie': (baseCostM: 14.0, freshnessBoost: 0.14, subLiftBase: 0.55),
    'weekly_series': (baseCostM: 10.0, freshnessBoost: 0.16, subLiftBase: 0.65),
    'binge_series': (baseCostM: 12.0, freshnessBoost: 0.15, subLiftBase: 0.72),
    'holiday_special': (baseCostM: 6.5, freshnessBoost: 0.11, subLiftBase: 0.42),
    'acquisition': (baseCostM: 8.5, freshnessBoost: 0.10, subLiftBase: 0.36),
    'documentary': (baseCostM: 4.0, freshnessBoost: 0.08, subLiftBase: 0.25),
    'regional': (baseCostM: 5.5, freshnessBoost: 0.10, subLiftBase: 0.38),
    'sports_live': (baseCostM: 15.0, freshnessBoost: 0.13, subLiftBase: 0.85),
    'franchise_launch': (baseCostM: 22.0, freshnessBoost: 0.20, subLiftBase: 1.15),
  };

  static SimResult<ProgrammingSlot> scheduleSlot(
    WorldState state, {
    required int platformId,
    required String title,
    required String slotType,
    required int scheduledDay,
    required String genreId,
    String language = 'English',
    String marketFocus = 'ALL',
    double? customCostM,
  }) {
    final plat = state.platformById(platformId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform unavailable.');
    final comp = state.companyById(plat.ownerCompanyId)!;
    final spec = slotSpecs[slotType] ?? slotSpecs['original_movie']!;
    final cost = SimMath.round2((customCostM ?? spec.baseCostM).clamp(1.5, 120.0));
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2) return const SimResult.failure('Enter a premiere title.');
    if (scheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Schedule on today or a future date.');
    }
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Scheduling requires ${SimMath.formatMoney(cost)}.');
    }
    final slotId = state.ids.next();
    comp.ledger.spend(TxCategory.seriesProduction, cost, idempotencyKey: 'prog_$slotId');

    // Fatigue penalty if >2 player drops land within 14 days
    final nearSame = state.programmingSlots
        .where((s) => s.platformId == platformId && (s.scheduledDay - scheduledDay).abs() <= 14)
        .length;
    final fatigueMult = nearSame >= 2 ? 0.68 : (nearSame == 1 ? 0.86 : 1.0);
    final lift = SimMath.round4(spec.subLiftBase * (0.7 + cost / (spec.baseCostM * 3.0)) * fatigueMult);

    final slot = ProgrammingSlot(
      id: slotId,
      platformId: platformId,
      title: cleanTitle,
      slotType: slotType,
      scheduledDay: scheduledDay,
      genreId: genreId,
      costM: cost,
      expectedLiftM: lift,
      language: language,
      marketFocus: marketFocus,
    );
    state.programmingSlots.add(slot);
    return SimResult.success(
      slot,
      'Scheduled "$cleanTitle" (${slot.slotLabel})${nearSame >= 2 ? ' — warning: audience fatigue!' : '.'}',
    );
  }

  static SimResult<String> cancelSlot(WorldState state, int slotId) {
    final idx = state.programmingSlots.indexWhere((s) => s.id == slotId && !s.launched);
    if (idx < 0) return const SimResult.failure('Slot not found or already launched.');
    final slot = state.programmingSlots.removeAt(idx);
    final plat = state.platformById(slot.platformId);
    final comp = plat != null ? state.companyById(plat.ownerCompanyId) : null;
    if (comp != null && slot.costM > 0) {
      comp.ledger.earn(TxCategory.otherOperating, SimMath.round2(slot.costM * 0.55), idempotencyKey: 'progcx_$slotId');
    }
    return SimResult.success(slot.title, 'Cancelled "${slot.title}" (55% cost refunded).');
  }

  /// Identifies empty calendar months over the next 12 months (content droughts!).
  static List<int> droughtMonthsAhead(WorldState state, int platformId) {
    final today = state.calendar.dayIndex;
    final droughts = <int>[];
    for (var m = 0; m < 12; m++) {
      final start = today + m * 30;
      final end = start + 30;
      final hasDrop = state.programmingSlots.any(
            (s) => s.platformId == platformId && s.scheduledDay >= start && s.scheduledDay < end,
          ) ||
          state.series.any(
            (sr) =>
                sr.targetPlatformId == platformId &&
                sr.status == 'active' &&
                sr.currentSeason != null &&
                sr.currentSeason!.episodes.any((e) => !e.released && e.airDay >= start && e.airDay < end),
          );
      if (!hasDrop) droughts.add(m + 1);
    }
    return droughts;
  }

  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final slot in state.programmingSlots) {
      if (slot.launched || slot.scheduledDay > today) continue;
      slot.launched = true;
      final plat = state.platformById(slot.platformId);
      if (plat == null || !plat.active) continue;
      final spec = slotSpecs[slot.slotType] ?? slotSpecs['original_movie']!;
      // Competing rival premieres within +-7 days shave off growth!
      final rivalClashes = state.programmingSlots
          .where((o) =>
              o.id != slot.id &&
              o.platformId != slot.platformId &&
              (o.scheduledDay - today).abs() <= 7)
          .length;
      final clashMult = SimMath.clamp(1.0 - rivalClashes * 0.14, 0.55, 1.0);
      final actualLift = SimMath.round4(slot.expectedLiftM * clashMult * state.rng.rangeDouble(0.82, 1.24));
      plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + actualLift);
      plat.catalogFreshness = SimMath.clamp(plat.catalogFreshness + spec.freshnessBoost * clashMult, 0.12, 1.0);

      // Register title onto platform catalog!
      final ct = ContentTitle(
        id: state.ids.next(),
        title: slot.title,
        contentType: slot.slotType == 'documentary'
            ? ContentType.documentary
            : (slot.slotType == 'sports_live'
                ? ContentType.liveEvent
                : (slot.slotType.contains('series') ? ContentType.webSeries : ContentType.movie)),
        ownerCompanyId: plat.ownerCompanyId,
        productionCompanyId: plat.ownerCompanyId,
        releaseDay: today,
        genreId: slot.genreId,
        language: slot.language,
        availableTerritories: slot.marketFocus == 'ALL' ? const ['ALL'] : [slot.marketFocus],
        quality: SimMath.round1(SimMath.clamp(58 + slot.costM * 1.4 + state.rng.gauss(stdDev: 6.5), 42, 95)),
        audienceDemand: SimMath.round1(SimMath.clamp(54 + actualLift * 30, 35, 96)),
        catalogValueM: SimMath.round2(slot.costM * 0.85),
        isOriginal: slot.slotType != 'acquisition',
        runtimeHours: slot.slotType.contains('series') ? 6.5 : 2.0,
      );
      state.registerTitle(ct);
      state.contracts.add(LicenseContract(
        id: state.ids.next(),
        titleId: ct.id,
        licensorCompanyId: plat.ownerCompanyId,
        licenseePlatformId: plat.id,
        licenseeCompanyId: plat.ownerCompanyId,
        scope: RightsScope.permanentOwnership,
        territories: ct.availableTerritories,
        startDay: today,
        expiryDay: 0,
        feeUpfrontM: 0,
      ));
      if (plat.ownerCompanyId == state.playerCompanyId) {
        state.emitNews(
          category: NewsCategory.streamingMilestone,
          headline: '${plat.name} premieres "${slot.title}" (${slot.slotLabel})',
          detail: 'Drove +${SimMath.formatMillions(actualLift)} estimated signups${rivalClashes > 0 ? ' (competed with $rivalClashes rival drop(s))' : ''}.',
          sourceEntityType: 'ott',
          sourceEntityId: '${plat.id}',
          priority: 'important',
        );
      }
    }
  }
}

class ProgressionSystem {
  ProgressionSystem._();

  static CareerTierInfo currentTier(WorldState state, {OttPlatform? activePlatform}) {
    final p = state.playerCompany;
    final plat = activePlatform ?? state.playerPrimaryPlatform;
    final released = state.movies.where((m) => m.ownerCompanyId == p.id && m.phase == ProductionPhase.released).toList();
    final hits = released.where((m) => m.netProfitM > 0).length;
    final hasOtt = plat != null;
    final subs = plat?.totalPaidSubscribersM ?? 0.0;
    final markets = plat?.territories.values.where((t) => t.launched).length ?? 0;

    if (state.origin == CareerOrigin.indieOttStartup || state.origin == CareerOrigin.establishedStreamer) {
      if (subs >= 45 && markets >= 8 && p.reputation >= 72) {
        return const CareerTierInfo(
          trackLabel: 'OTT Operator',
          tierIndex: 3,
          tierName: 'Market Leader',
          nextTierName: 'Max Tier',
          progress: 1.0,
          requirementSummary: 'Dominant global streaming powerhouse',
          perksUnlocked: 'Priority auction bids & global brand lift',
        );
      }
      if (subs >= 18 && markets >= 4) {
        return CareerTierInfo(
          trackLabel: 'OTT Operator',
          tierIndex: 2,
          tierName: 'Global Streamer',
          nextTierName: 'Market Leader',
          progress: SimMath.clamp((subs / 45 + markets / 8) / 2.0, 0.1, 0.99),
          requirementSummary: 'Need 45M paid subs, 8 markets, 72 rep',
          perksUnlocked: 'Lower borrowing spread & stronger originals lift',
        );
      }
      if (subs >= 5) {
        return CareerTierInfo(
          trackLabel: 'OTT Operator',
          tierIndex: 1,
          tierName: 'Established Service',
          nextTierName: 'Global Streamer',
          progress: SimMath.clamp((subs / 18 + markets / 4) / 2.0, 0.1, 0.99),
          requirementSummary: 'Need 18M paid subs & 4 launched markets',
          perksUnlocked: 'Output deal eligibility unlocked',
        );
      }
      return CareerTierInfo(
        trackLabel: 'OTT Operator',
        tierIndex: 0,
        tierName: 'Regional Startup',
        nextTierName: 'Established Service',
        progress: SimMath.clamp(subs / 5.0, 0.05, 0.99),
        requirementSummary: 'Reach 5M paid subscribers',
        perksUnlocked: 'Build catalog & localize home market',
      );
    }

    if (hasOtt && state.origin == CareerOrigin.conglomerate) {
      if (p.reputation >= 78 && subs >= 30 && p.ownedCinemaScreens >= 2000) {
        return const CareerTierInfo(
          trackLabel: 'Combined Empire',
          tierIndex: 2,
          tierName: 'Global Media Empire',
          nextTierName: 'Max Tier',
          progress: 1.0,
          requirementSummary: 'Integrated studio, streamer & exhibition giant',
          perksUnlocked: 'Global scale & top credit rating ceiling',
        );
      }
      if (hits >= 2 && subs >= 10) {
        return CareerTierInfo(
          trackLabel: 'Combined Empire',
          tierIndex: 1,
          tierName: 'Integrated Studio & Streamer',
          nextTierName: 'Global Media Empire',
          progress: SimMath.clamp((p.reputation / 78 + subs / 30) / 2.0, 0.1, 0.99),
          requirementSummary: 'Need 78 rep, 30M subs & 2,000 screens',
          perksUnlocked: 'Cross-window synergies & IPO access',
        );
      }
      return CareerTierInfo(
        trackLabel: 'Combined Empire',
        tierIndex: 0,
        tierName: 'Independent Entertainment Group',
        nextTierName: 'Integrated Studio & Streamer',
        progress: SimMath.clamp((hits / 2 + subs / 10) / 2.0, 0.05, 0.99),
        requirementSummary: 'Need 2 profitable films & 10M subs',
        perksUnlocked: 'Dual theatrical + OTT business active',
      );
    }

    // Movie Producer track
    if (p.marketShareBo >= 0.22 && p.reputation >= 75 && p.ownedCinemaScreens >= 1500) {
      return const CareerTierInfo(
        trackLabel: 'Movie Studio',
        tierIndex: 3,
        tierName: 'Global Distributor',
        nextTierName: 'Max Tier',
        progress: 1.0,
        requirementSummary: 'World-leading theatrical distribution force',
        perksUnlocked: 'Top studio rental share & global slate capacity',
      );
    }
    if (p.reputation >= 60 && hits >= 5) {
      return CareerTierInfo(
        trackLabel: 'Movie Studio',
        tierIndex: 2,
        tierName: 'Major Studio',
        nextTierName: 'Global Distributor',
        progress: SimMath.clamp((p.marketShareBo / 0.22 + p.reputation / 75) / 2.0, 0.1, 0.99),
        requirementSummary: 'Need 22% BO share, 75 rep & 1,500 screens',
        perksUnlocked: 'Tentpole scale & global rights leverage',
      );
    }
    if (hits >= 2 || p.reputation >= 45) {
      return CareerTierInfo(
        trackLabel: 'Movie Studio',
        tierIndex: 1,
        tierName: 'Production House',
        nextTierName: 'Major Studio',
        progress: SimMath.clamp((hits / 5 + p.reputation / 60) / 2.0, 0.1, 0.99),
        requirementSummary: 'Need 5 profitable films & 60 rep',
        perksUnlocked: 'Franchise & mid/event scale financing',
      );
    }
    return CareerTierInfo(
      trackLabel: 'Movie Studio',
      tierIndex: 0,
      tierName: 'Independent Filmmaker',
      nextTierName: 'Production House',
      progress: SimMath.clamp((hits / 2 + p.reputation / 45) / 2.0, 0.05, 0.99),
      requirementSummary: 'Ship 2 profitable releases or reach 45 rep',
      perksUnlocked: 'Keep budgets lean & chase festival buzz',
    );
  }

  /// Generates actionable executive memos straight from live simulation state.
  static List<ExecutiveMemo> executiveMemos(WorldState state, {OttPlatform? activePlatform}) {
    final memos = <ExecutiveMemo>[];
    final p = state.playerCompany;
    final plat = activePlatform ?? state.playerPrimaryPlatform;

    if (p.weeksInDistress > 0 || p.cashM < p.weeklyOverheadM * 8) {
      memos.add(ExecutiveMemo(
        senderRole: 'CFO',
        title: 'Cash runway tightening',
        body: 'Cash is ${SimMath.formatMoney(p.cashM)} vs ${SimMath.formatMoney(p.weeklyOverheadM)}/wk overhead. Consider presales, Pay-1 sale, or a credit facility.',
        actionLabel: 'Open Treasury',
        targetTab: 4,
        urgency: 'high',
      ));
    }

    final readyUnscheduled = state.movies
        .where((m) => m.ownerCompanyId == p.id && m.phase == ProductionPhase.ready && m.plannedReleaseDay <= 0)
        .toList();
    if (readyUnscheduled.isNotEmpty) {
      memos.add(ExecutiveMemo(
        senderRole: 'Head of Distribution',
        title: '${readyUnscheduled.length} finished movie(s) awaiting release date',
        body: '"${readyUnscheduled.first.title}" is wrapped and ready. Run a clash check and book a Friday opening.',
        actionLabel: 'Date Release',
        targetTab: 1,
        urgency: 'high',
      ));
    }

    final pay1Waiting = state.movies
        .where((m) => m.ownerCompanyId == p.id && m.phase == ProductionPhase.released && !m.inTheaters && !m.pay1Paid)
        .toList();
    if (pay1Waiting.isNotEmpty) {
      memos.add(ExecutiveMemo(
        senderRole: 'Head of Strategy',
        title: 'Pay-1 window decision ready',
        body: '"${pay1Waiting.first.title}" can be licensed for immediate cash or held exclusively for subscriber growth.',
        actionLabel: 'Settle Pay-1',
        targetTab: 1,
      ));
    }

    if (plat != null) {
      final droughts = ProgrammingCalendarSystem.droughtMonthsAhead(state, plat.id);
      if (droughts.length >= 6) {
        memos.add(ExecutiveMemo(
          senderRole: 'Head of Content',
          title: '${droughts.length} drought months on ${plat.name}',
          body: 'Upcoming calendar gaps raise churn risk. Schedule originals, docuseries, or exclusive acquisitions.',
          actionLabel: 'Plan Calendar',
          targetTab: 2,
          urgency: plat.currentChurnRateMonthly > 0.065 ? 'high' : 'normal',
        ));
      }
      if (plat.currentChurnRateMonthly > 0.075) {
        memos.add(ExecutiveMemo(
          senderRole: 'CMO',
          title: 'Elevated OTT churn (${(plat.currentChurnRateMonthly * 100).toStringAsFixed(1)}%/mo)',
          body: plat.latestExplanations.isNotEmpty
              ? plat.latestExplanations.first
              : 'Review plan pricing, freshness, and CDN reliability.',
          actionLabel: 'Review OTT',
          targetTab: 2,
          urgency: 'high',
        ));
      }
    }

    final hotGenre = state.economy.genreTrends.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (hotGenre.isNotEmpty) {
      final gName = ContentData.genre(hotGenre.first.key).name;
      memos.add(ExecutiveMemo(
        senderRole: 'Market Intelligence',
        title: '$gName is surging (${hotGenre.first.value.toStringAsFixed(2)}×)',
        body: 'Audience demand currently favors $gName across theaters and streaming. Great timing for a mid-budget or tentpole entry.',
        actionLabel: 'Create Movie',
        targetTab: 1,
        urgency: 'low',
      ));
    }

    return memos;
  }

  /// Classifies a released movie and explains WHY it performed that way.
  static ReleaseVerdict computeReleaseVerdict(WorldState state, MovieEntity m) {
    final cost = m.totalCostM <= 0.1 ? m.budgetM : m.totalCostM;
    final profit = m.netProfitM;
    final roiPct = SimMath.round1((profit / cost) * 100.0);
    final label = switch (roiPct) {
      >= 140 => 'BLOCKBUSTER',
      >= 55 => 'HIT',
      >= 0 => 'PROFITABLE',
      >= -35 => 'UNDERPERFORMER',
      _ => 'DISASTER',
    };
    final reasons = <String>[];
    if (m.audienceScore >= 78) {
      reasons.add('Strong audience word-of-mouth (${m.audienceScore.round()}/100) fueled long legs.');
    } else if (m.audienceScore < 50) {
      reasons.add('Weak audience reception (${m.audienceScore.round()}/100) triggered steep drops.');
    }
    if (m.marketing.awareness >= 0.65) {
      reasons.add('High campaign awareness (${(m.marketing.awareness * 100).round()}%) maximized opening reach.');
    } else if (m.marketing.awareness < 0.35) {
      reasons.add('Low pre-release awareness (${(m.marketing.awareness * 100).round()}%) capped opening turnout.');
    }
    if (m.overrunM >= m.budgetBaselineM * 0.08) {
      reasons.add('Budget overruns (+${SimMath.formatMoney(m.overrunM)}) pushed break-even higher.');
    }
    if (m.presalesReceivedM > 0) {
      reasons.add('Territory presales cushioned downside (${SimMath.formatMoney(m.presalesReceivedM)} upfront).');
    }
    if (m.releaseStrategy == ReleaseStrategy.dayAndDate) {
      reasons.add('Day-and-date window traded theatrical legs for streaming signups.');
    }
    if (m.plfEnabled) {
      reasons.add('PLF/IMAX screens lifted average ticket yield.');
    }
    if (reasons.isEmpty) {
      reasons.add('Balanced budget, release date, and reception produced a steady theatrical run.');
    }
    final summary = profit >= 0
        ? 'Earned ${SimMath.formatMoney(profit)} net studio profit (${roiPct.toStringAsFixed(0)}% ROI) on ${SimMath.formatMoney(m.worldwideGrossM)} WW gross.'
        : 'Lost ${SimMath.formatMoney(profit.abs())} net (${roiPct.toStringAsFixed(0)}% ROI) despite ${SimMath.formatMoney(m.worldwideGrossM)} WW gross.';
    return ReleaseVerdict(label: label, roiPct: roiPct, summary: summary, reasons: reasons);
  }
}

class RecordTracker {
  RecordTracker._();

  static void checkMovie(WorldState state, MovieEntity m) {
    final rec = state.records;
    final owner = state.companyById(m.ownerCompanyId)?.name ?? m.ownerCompanyId;
    if (m.openingDayGrossM > rec.biggestOpeningDayM) {
      final had = rec.biggestOpeningDayM > 0;
      rec
        ..biggestOpeningDayM = m.openingDayGrossM
        ..biggestOpeningDayTitle = m.title
        ..biggestOpeningDayOwner = owner;
      if (had && m.openingDayGrossM >= 15) {
        state.emitNews(
          category: NewsCategory.boxOfficeRecord,
          headline: 'RECORD OPENING DAY: "${m.title}" (${SimMath.formatMoney(m.openingDayGrossM)})',
          detail: '$owner sets a new all-time opening day benchmark!',
          sourceEntityType: 'movie',
          sourceEntityId: '${m.id}',
          priority: 'important',
        );
      }
    }
    if (m.openingWeekendGrossM > rec.biggestOpeningWeekendM) {
      final had = rec.biggestOpeningWeekendM > 0;
      rec
        ..biggestOpeningWeekendM = m.openingWeekendGrossM
        ..biggestOpeningWeekendTitle = m.title
        ..biggestOpeningWeekendOwner = owner;
      if (had && m.openingWeekendGrossM >= 40) {
        state.emitNews(
          category: NewsCategory.boxOfficeRecord,
          headline: 'RECORD OPENING WEEKEND: "${m.title}" (${SimMath.formatMoney(m.openingWeekendGrossM)})',
          detail: '$owner shatters the industry opening weekend record!',
          sourceEntityType: 'movie',
          sourceEntityId: '${m.id}',
          priority: 'important',
        );
      }
    }
    if (m.worldwideGrossM > rec.highestWorldwideM) {
      final had = rec.highestWorldwideM > 0;
      rec
        ..highestWorldwideM = m.worldwideGrossM
        ..highestWorldwideTitle = m.title
        ..highestWorldwideOwner = owner;
      if (had && m.worldwideGrossM >= 150) {
        state.emitNews(
          category: NewsCategory.boxOfficeRecord,
          headline: 'ALL-TIME WW RECORD: "${m.title}" (${SimMath.formatMoney(m.worldwideGrossM)})',
          detail: '$owner holds the highest-grossing release in world history!',
          sourceEntityType: 'movie',
          sourceEntityId: '${m.id}',
          priority: 'important',
        );
      }
    }
  }
}
