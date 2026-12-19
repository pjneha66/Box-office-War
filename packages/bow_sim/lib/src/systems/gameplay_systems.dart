/// High-agency v51 gameplay systems built directly on `bow_sim`:
/// - `RightsNegotiationSystem`: multi-round bargaining, rival competing offers,
///   deadlines, bundles, first-look deals, and walk-aways.
/// - `ProgrammingCalendarSystem`: 12-month OTT slate planning, drought & fatigue
///   modeling, competing premiere checks, and daily launch execution.
/// - `ProgressionSystem`: career progression tiers (Movie / OTT / Combined),
///   data-driven executive memos, board targets, and release verdicts.
library;

import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../models/content_lifecycle_models.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/v51_models.dart';
import '../models/world_state.dart';
import 'content_lifecycle_system.dart';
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

/// Rights-aware OTT Release Planning Calendar (v51.1).
///
/// The calendar decides WHEN legitimate content releases — it NEVER creates
/// `ContentTitle` records, fabricates ownership, charges fake auto-production
/// fees, or grants predetermined subscriber rewards.
class ProgrammingCalendarSystem {
  ProgrammingCalendarSystem._();

  static SimResult<ProgrammingSlot> scheduleMoviePremiere(
    WorldState state, {
    required int platformId,
    required int movieId,
    required int scheduledDay,
    String releaseStrategy = 'direct_ott',
    List<String> eligibleTerritories = const ['ALL'],
  }) {
    final plat = state.platformById(platformId);
    final m = state.movieById(movieId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform is not operational.');
    if (m == null || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Selected movie does not exist or was cancelled.');
    }
    if (scheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Schedule on today or a future date.');
    }
    if (state.programmingSlots.any((s) =>
        s.isActiveSchedule &&
        s.platformId == platformId &&
        s.sourceType == ProgrammingSourceType.movie &&
        s.productionId == m.id)) {
      return const SimResult.failure('This movie is already scheduled on this platform.');
    }
    // Check incompatible theatrical-exclusive window
    if (m.phase == ProductionPhase.released &&
        m.inTheaters &&
        m.releaseStrategy == ReleaseStrategy.theatricalExclusive &&
        scheduledDay < m.actualReleaseDay + m.theatricalWindowDays) {
      return SimResult.failure(
        'Movie is locked in an exclusive theatrical window until day ${m.actualReleaseDay + m.theatricalWindowDays}.',
      );
    }

    final existingTitle = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    final titleId = existingTitle.isNotEmpty ? existingTitle.first.id : 0;
    final activeCtr = titleId > 0
        ? state.contracts.where((c) => c.active && c.titleId == titleId && c.licenseePlatformId == platformId).toList()
        : <LicenseContract>[];
    final isDelivered = m.postProduction.finalDelivered || m.phase == ProductionPhase.released;
    final hasValidRight = activeCtr.isNotEmpty || (m.ownerCompanyId == plat.ownerCompanyId && m.releaseStrategy == ReleaseStrategy.directToOtt);

    // Block exclusive conflict with another platform right at scheduling time
    if (titleId > 0 &&
        state.contracts.any((c) =>
            c.active &&
            c.titleId == titleId &&
            c.licenseePlatformId != platformId &&
            c.isExclusive &&
            c.overlapsTerritories(eligibleTerritories) &&
            c.overlapsTime(scheduledDay, scheduledDay + 1))) {
      return const SimResult.failure('Another platform holds exclusive rights in those territories.');
    }

    final delivery = isDelivered
        ? DeliveryStatus.delivered
        : (m.phase == ProductionPhase.postProduction
            ? DeliveryStatus.awaitingDelivery
            : DeliveryStatus.inProduction);
    final status = (isDelivered && hasValidRight && !m.inTheaters)
        ? PremiereStatus.confirmed
        : PremiereStatus.tentative;

    final slot = ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: m.title,
      slotType: m.genreId == 'documentary'
          ? 'documentary'
          : (m.genreId == 'animation' ? 'animation' : 'original_movie'),
      scheduledDay: scheduledDay,
      genreId: m.genreId,
      sourceType: ProgrammingSourceType.movie,
      contentId: titleId,
      productionId: m.id,
      contractId: activeCtr.isEmpty ? 0 : activeCtr.first.id,
      releaseStrategy: releaseStrategy,
      eligibleTerritories: eligibleTerritories.isEmpty ? const ['ALL'] : List.of(eligibleTerritories),
      deliveryStatus: delivery,
      premiereStatus: status,
      language: m.language,
      failureReason: status == PremiereStatus.tentative
          ? (!isDelivered ? 'Tentative: awaiting final movie delivery.' : 'Tentative: verify streaming rights / window.')
          : '',
    );
    state.programmingSlots.add(slot);
    return SimResult.success(
      slot,
      'Scheduled "${m.title}" (${status.label}) for ${state.calendar.resolve(scheduledDay).shortLabel}.',
    );
  }

  static SimResult<ProgrammingSlot> scheduleSeriesPremiere(
    WorldState state, {
    required int platformId,
    required int seriesId,
    required int scheduledDay,
    String releaseStrategy = 'weekly',
    List<String> eligibleTerritories = const ['ALL'],
  }) {
    final plat = state.platformById(platformId);
    final s = state.seriesById(seriesId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform is not operational.');
    if (s == null || s.status == 'cancelled') {
      return const SimResult.failure('Selected series does not exist or was cancelled.');
    }
    if (scheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Schedule on today or a future date.');
    }
    if (state.programmingSlots.any((sl) =>
        sl.isActiveSchedule &&
        sl.platformId == platformId &&
        sl.sourceType == ProgrammingSourceType.series &&
        sl.productionId == s.id)) {
      return const SimResult.failure('This series is already scheduled on this platform.');
    }
    final sn = s.currentSeason;
    final delivered = sn != null &&
        (sn.phase == ProductionPhase.ready || sn.phase == ProductionPhase.released) &&
        sn.episodes.isNotEmpty &&
        sn.episodes.every((e) => e.delivered);
    final existingTitle = state.titles.where((t) => t.sourceSeriesId == s.id).toList();
    if (existingTitle.isNotEmpty &&
        state.contracts.any((c) =>
            c.active &&
            c.isExclusive &&
            c.titleId == existingTitle.first.id &&
            c.licenseePlatformId != platformId &&
            c.overlapsTerritories(eligibleTerritories) &&
            c.overlapsTime(scheduledDay, scheduledDay + 365))) {
      return const SimResult.failure('Series is blocked by an active exclusivity conflict on another platform.');
    }
    final titleId = existingTitle.isNotEmpty ? existingTitle.first.id : 0;
    final activeCtr = titleId > 0
        ? state.contracts.where((c) => c.active && c.titleId == titleId && c.licenseePlatformId == platformId).toList()
        : <LicenseContract>[];
    final status = (delivered && (activeCtr.isNotEmpty || s.ownerCompanyId == plat.ownerCompanyId))
        ? PremiereStatus.confirmed
        : PremiereStatus.tentative;

    final slot = ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: '${s.title} S${sn?.seasonNumber ?? 1}',
      slotType: releaseStrategy == 'binge' ? 'binge_series' : 'weekly_series',
      scheduledDay: scheduledDay,
      genreId: s.genreId,
      sourceType: ProgrammingSourceType.series,
      contentId: titleId,
      productionId: s.id,
      contractId: activeCtr.isEmpty ? 0 : activeCtr.first.id,
      releaseStrategy: releaseStrategy,
      eligibleTerritories: eligibleTerritories.isEmpty ? const ['ALL'] : List.of(eligibleTerritories),
      deliveryStatus: delivered ? DeliveryStatus.delivered : DeliveryStatus.inProduction,
      premiereStatus: status,
      language: s.language,
      failureReason: status == PremiereStatus.tentative ? 'Tentative: awaiting episode production & delivery.' : '',
    );
    state.programmingSlots.add(slot);
    return SimResult.success(
      slot,
      'Scheduled "${slot.title}" (${status.label}) for ${state.calendar.resolve(scheduledDay).shortLabel}.',
    );
  }

  static SimResult<ProgrammingSlot> scheduleCommissionPremiere(
    WorldState state, {
    required int platformId,
    required int commissionId,
    required int scheduledDay,
  }) {
    final plat = state.platformById(platformId);
    final cm = state.commissionById(commissionId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform is not operational.');
    if (cm == null || cm.isCancelled) return const SimResult.failure('Commission missing or cancelled.');
    if (cm.commissioningPlatformId != platformId) {
      return const SimResult.failure('Commission belongs to a different platform.');
    }
    if (scheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Schedule on today or a future date.');
    }
    if (state.programmingSlots.any((sl) =>
        sl.isActiveSchedule &&
        sl.platformId == platformId &&
        sl.sourceType == ProgrammingSourceType.commission &&
        sl.productionId == cm.id)) {
      return const SimResult.failure('Commission is already scheduled.');
    }
    final status = cm.isDelivered && cm.contentTitleId > 0
        ? PremiereStatus.confirmed
        : PremiereStatus.tentative;
    final slot = ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: cm.title,
      slotType: 'commission',
      scheduledDay: scheduledDay,
      genreId: cm.genreId,
      sourceType: ProgrammingSourceType.commission,
      contentId: cm.contentTitleId,
      productionId: cm.id,
      contractId: cm.licenseContractId,
      releaseStrategy: cm.contentKind == 'series' ? 'weekly' : 'direct_ott',
      eligibleTerritories: List.of(cm.territories),
      deliveryStatus: cm.isDelivered ? DeliveryStatus.delivered : DeliveryStatus.inProduction,
      premiereStatus: status,
      language: cm.language,
      failureReason: status == PremiereStatus.tentative ? 'Tentative: waiting for third-party producer delivery.' : '',
    );
    state.programmingSlots.add(slot);
    return SimResult.success(slot, 'Scheduled commission "${cm.title}" (${status.label}).');
  }

  static SimResult<ProgrammingSlot> scheduleLicensedTitlePremiere(
    WorldState state, {
    required int platformId,
    required int titleId,
    required int scheduledDay,
    List<String>? eligibleTerritories,
  }) {
    final plat = state.platformById(platformId);
    final ct = state.titleById(titleId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform is not operational.');
    if (ct == null) return const SimResult.failure('Content title not found in registry.');
    if (scheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Schedule on today or a future date.');
    }
    final ctrs = state.contracts
        .where((c) => c.active && c.titleId == titleId && c.licenseePlatformId == platformId)
        .toList();
    if (ctrs.isEmpty) {
      return const SimResult.failure('No active license contract exists for this title on your platform.');
    }
    final lc = ctrs.first;
    final terr = eligibleTerritories == null || eligibleTerritories.isEmpty
        ? List.of(lc.territories)
        : List.of(eligibleTerritories);
    if (!lc.territories.contains('ALL') && terr.any((t) => !lc.territories.contains(t))) {
      return const SimResult.failure('License does not cover all selected territories.');
    }
    if (lc.expiryDay > 0 && scheduledDay >= lc.expiryDay) {
      return const SimResult.failure('Scheduled premiere date falls after license expiry.');
    }
    if (state.programmingSlots.any((sl) =>
        sl.isActiveSchedule &&
        sl.platformId == platformId &&
        sl.contentId == titleId)) {
      return const SimResult.failure('This licensed title is already scheduled.');
    }
    final readyNow = ct.isDelivered && lc.startDay <= scheduledDay;
    final slot = ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: ct.title,
      slotType: 'acquisition',
      scheduledDay: scheduledDay,
      genreId: ct.genreId,
      sourceType: ProgrammingSourceType.licensed,
      contentId: ct.id,
      productionId: ct.sourceMovieId > 0 ? ct.sourceMovieId : ct.sourceSeriesId,
      contractId: lc.id,
      releaseStrategy: 'first_window',
      eligibleTerritories: terr,
      deliveryStatus: ct.isDelivered ? DeliveryStatus.delivered : DeliveryStatus.awaitingDelivery,
      premiereStatus: readyNow ? PremiereStatus.confirmed : PremiereStatus.tentative,
      language: ct.language,
      failureReason: readyNow ? '' : 'Tentative: waiting for contract start or delivery.',
    );
    state.programmingSlots.add(slot);
    return SimResult.success(slot, 'Scheduled licensed premiere "${ct.title}".');
  }

  static SimResult<ProgrammingSlot> scheduleBroadcastEventPremiere(
    WorldState state, {
    required int platformId,
    required int broadcastEventId,
    int? scheduledDay,
  }) {
    final plat = state.platformById(platformId);
    final ev = state.broadcastEventById(broadcastEventId);
    if (plat == null || !plat.active) return const SimResult.failure('Platform is not operational.');
    if (ev == null || ev.aired) return const SimResult.failure('Broadcast right unavailable or already aired.');
    if (ev.platformId != platformId) return const SimResult.failure('Broadcast right belongs to another platform.');
    final day = scheduledDay ?? ev.eventDay;
    if (day < state.calendar.dayIndex) return const SimResult.failure('Event date must be today or later.');
    if (state.programmingSlots.any((sl) =>
        sl.isActiveSchedule &&
        sl.sourceType == ProgrammingSourceType.liveEvent &&
        sl.productionId == ev.id)) {
      return const SimResult.failure('Event is already scheduled.');
    }
    final slot = ProgrammingSlot(
      id: state.ids.next(),
      platformId: platformId,
      title: ev.title,
      slotType: 'sports_live',
      scheduledDay: day,
      genreId: ev.genreId,
      sourceType: ProgrammingSourceType.liveEvent,
      contentId: ev.contentTitleId,
      productionId: ev.id,
      contractId: ev.licenseContractId,
      releaseStrategy: 'live_broadcast',
      eligibleTerritories: List.of(ev.territories),
      deliveryStatus: DeliveryStatus.delivered,
      premiereStatus: PremiereStatus.confirmed,
      language: plat.supportedLanguages.isEmpty ? 'English' : plat.supportedLanguages.first,
    );
    state.programmingSlots.add(slot);
    return SimResult.success(slot, 'Scheduled broadcast "${ev.title}".');
  }

  static SimResult<ProgrammingSlot> rescheduleSlot(
    WorldState state, {
    required int slotId,
    required int newScheduledDay,
  }) {
    final matches = state.programmingSlots.where((s) => s.id == slotId && s.isActiveSchedule).toList();
    if (matches.isEmpty) return const SimResult.failure('Slot not found or already closed.');
    if (newScheduledDay < state.calendar.dayIndex) {
      return const SimResult.failure('Choose today or a future date.');
    }
    final slot = matches.first;
    final pushedLater = newScheduledDay > slot.scheduledDay;
    slot.scheduledDay = newScheduledDay;
    if (pushedLater && slot.marketingSpendM > 0) {
      PremiereMarketingSystem.applyDelayWaste(state, slot, 'Rescheduled premiere date pushed campaign momentum back.');
    }
    return SimResult.success(slot, 'Moved "${slot.title}" to ${state.calendar.resolve(newScheduledDay).shortLabel}.');
  }

  static SimResult<String> cancelSlot(WorldState state, int slotId) {
    final matches = state.programmingSlots.where((s) => s.id == slotId && !s.launched).toList();
    if (matches.isEmpty) return const SimResult.failure('Slot not found or already premiered.');
    final slot = matches.first;
    slot
      ..premiereStatus = PremiereStatus.cancelled
      ..failureReason = 'Cancelled by operator (zero subscriber growth).';
    if (slot.marketingSpendM > 0) {
      slot.marketingWasteM = SimMath.round2(slot.marketingWasteM + slot.marketingSpendM);
    }
    return SimResult.success(slot.title, 'Cancelled "${slot.title}" (no subscribers granted).');
  }

  /// Strict 9-point Premiere Validation Gate (§9).
  static PremiereValidationResult validatePremiere(WorldState state, ProgrammingSlot slot) {
    final today = state.calendar.dayIndex;
    final blockers = <String>[];
    var terminal = false;

    // 9. Platform operational
    final plat = state.platformById(slot.platformId);
    final platOwner = plat != null ? state.companyById(plat.ownerCompanyId) : null;
    if (plat == null || !plat.active || platOwner == null || !platOwner.isActive) {
      return const PremiereValidationResult(
        ok: false,
        blockers: ['Platform is inactive or shut down.'],
        recommendedAction: 'cancel',
      );
    }

    if (slot.isLegacyPending && slot.contentId <= 0 && slot.productionId <= 0) {
      return const PremiereValidationResult(
        ok: false,
        blockers: ['Migrated v51.0.0 placeholder has no linked production or licensed content.'],
        recommendedAction: 'postpone',
      );
    }

    // 1 & 2. Production completion & final delivery
    if (slot.sourceType == ProgrammingSourceType.movie) {
      final m = state.movieById(slot.productionId);
      if (m == null) {
        blockers.add('Linked movie production record is missing.');
        terminal = true;
      } else if (m.phase == ProductionPhase.cancelled) {
        blockers.add('Movie production was cancelled.');
        terminal = true;
      } else if (m.phase != ProductionPhase.ready && m.phase != ProductionPhase.released) {
        blockers.add('Movie is still in ${m.phase.label} (not complete).');
      } else if (!m.postProduction.finalDelivered && m.phase != ProductionPhase.released) {
        blockers.add('Movie has not passed final delivery.');
      }
      // 8. Incompatible theatrical window
      if (m != null &&
          m.inTheaters &&
          m.releaseStrategy == ReleaseStrategy.theatricalExclusive &&
          today < m.actualReleaseDay + m.theatricalWindowDays) {
        blockers.add('Movie is inside an incompatible exclusive theatrical window.');
      }
    } else if (slot.sourceType == ProgrammingSourceType.series) {
      final s = state.seriesById(slot.productionId);
      final sn = s?.currentSeason;
      if (s == null || sn == null) {
        blockers.add('Linked series production record is missing.');
        terminal = true;
      } else if (s.status == 'cancelled') {
        blockers.add('Series was cancelled before premiere.');
        terminal = true;
      } else if (sn.phase != ProductionPhase.ready && sn.phase != ProductionPhase.released) {
        blockers.add('Series season is still in ${sn.phase.label}.');
      } else if (sn.episodes.isEmpty || !sn.episodes.every((e) => e.delivered)) {
        blockers.add('Episodes have not completed production delivery.');
      }
    } else if (slot.sourceType == ProgrammingSourceType.commission) {
      final cm = state.commissionById(slot.productionId);
      if (cm == null || cm.isCancelled) {
        blockers.add('Commissioned project was cancelled or missing.');
        terminal = true;
      } else if (!cm.isDelivered) {
        blockers.add('Third-party producer has not delivered final content yet.');
      }
    } else if (slot.sourceType == ProgrammingSourceType.liveEvent) {
      final ev = state.broadcastEventById(slot.productionId);
      if (ev == null) {
        blockers.add('Broadcast rights record missing.');
        terminal = true;
      } else if (ev.aired) {
        blockers.add('Broadcast event already aired.');
        terminal = true;
      }
    }

    // Resolve ContentTitle if linked
    ContentTitle? ct = slot.contentId > 0 ? state.titleById(slot.contentId) : null;
    if (ct == null && slot.sourceType == ProgrammingSourceType.movie && slot.productionId > 0) {
      final list = state.titles.where((t) => t.sourceMovieId == slot.productionId).toList();
      if (list.isNotEmpty) ct = list.first;
    } else if (ct == null && slot.sourceType == ProgrammingSourceType.series && slot.productionId > 0) {
      final list = state.titles.where((t) => t.sourceSeriesId == slot.productionId).toList();
      if (list.isNotEmpty) ct = list.first;
    }

    // 8b. Duplicate premiere check (allow new seasons of a series, never re-launch same ended slot!)
    final sameSeasonAlreadyAired = slot.sourceType == ProgrammingSourceType.series &&
        slot.productionId > 0 &&
        (state.seriesById(slot.productionId)?.currentSeason?.allEpisodesAired ?? false);
    if (slot.launched ||
        sameSeasonAlreadyAired ||
        (ct != null && ct.premiereExecuted && slot.sourceType != ProgrammingSourceType.series)) {
      blockers.add('Content premiere has already executed.');
      terminal = true;
    }

    // 3, 4, 5, 6, 7. Rights validity, territory coverage, exclusivity, start & expiry
    if (ct != null) {
      if (!ct.isDelivered) {
        blockers.add('Content title is not marked delivered.');
      }
      final ownedDirect = ct.ownerCompanyId == plat.ownerCompanyId &&
          (slot.sourceType == ProgrammingSourceType.movie || slot.sourceType == ProgrammingSourceType.series);
      final platformContracts = state.contracts
          .where((c) => c.titleId == ct!.id && c.licenseePlatformId == plat.id)
          .toList();
      LicenseContract? validCtr;
      for (final c in platformContracts) {
        if (c.active) {
          validCtr = c;
          break;
        }
      }
      if (validCtr == null && !ownedDirect) {
        final hadExpired = platformContracts.any((c) => !c.active || (c.expiryDay > 0 && c.expiryDay <= today));
        blockers.add(hadExpired ? 'License contract has expired.' : 'No valid distribution rights held by platform.');
        terminal = true;
      } else if (validCtr != null) {
        // 6. Contract start date
        if (validCtr.startDay > today) {
          blockers.add('License contract start date (${state.calendar.resolve(validCtr.startDay).shortLabel}) has not arrived.');
        }
        // 7. Contract expiry
        if (validCtr.expiryDay > 0 && validCtr.expiryDay <= today) {
          blockers.add('License contract expired on ${state.calendar.resolve(validCtr.expiryDay).shortLabel}.');
          terminal = true;
        }
        // 4. Territories
        if (!validCtr.territories.contains('ALL') &&
            slot.eligibleTerritories.any((t) => !validCtr!.territories.contains(t))) {
          blockers.add('Rights do not cover all selected territories.');
          terminal = true;
        }
      }
      // 5. Exclusivity conflict on other platform
      final exclConflict = state.contracts.any((c) =>
          c.active &&
          c.titleId == ct!.id &&
          c.licenseePlatformId != plat.id &&
          c.isExclusive &&
          c.overlapsTerritories(slot.eligibleTerritories) &&
          c.overlapsTime(today, today + 1));
      if (exclConflict) {
        blockers.add('Exclusivity conflict: another platform holds exclusive rights in those territories.');
        terminal = true;
      }
    } else if (slot.sourceType == ProgrammingSourceType.licensed) {
      blockers.add('Licensed content record missing.');
      terminal = true;
    }

    if (blockers.isEmpty) {
      return const PremiereValidationResult(ok: true, blockers: [], recommendedAction: 'proceed');
    }
    return PremiereValidationResult(
      ok: false,
      blockers: blockers,
      recommendedAction: terminal ? 'cancel' : 'postpone',
    );
  }

  /// Drought months over next 12 months: ONLY confirmed delivered premieres and
  /// delivered airing episodes count! Unfinished tentative projects DO NOT!
  static List<int> droughtMonthsAhead(WorldState state, int platformId) {
    final today = state.calendar.dayIndex;
    final droughts = <int>[];
    for (var m = 0; m < 12; m++) {
      final start = today + m * 30;
      final end = start + 30;
      final hasConfirmed = state.programmingSlots.any(
            (s) =>
                s.platformId == platformId &&
                s.isConfirmed &&
                s.scheduledDay >= start &&
                s.scheduledDay < end,
          ) ||
          state.series.any(
            (sr) =>
                sr.targetPlatformId == platformId &&
                sr.status == 'active' &&
                sr.currentSeason != null &&
                sr.currentSeason!.episodes.any(
                  (e) => e.delivered && !e.released && e.airDay >= start && e.airDay < end,
                ),
          );
      if (!hasConfirmed) droughts.add(m + 1);
    }
    return droughts;
  }

  static List<CalendarHolidayOpportunity> holidayOpportunitiesAhead(WorldState state) {
    final today = state.calendar.dayIndex;
    final out = <CalendarHolidayOpportunity>[];
    for (var d = 0; d < 365; d += 7) {
      final info = state.calendar.resolve(today + d);
      if (info.month == 2 && info.dayOfMonth >= 8 && info.dayOfMonth <= 16) {
        out.add(CalendarHolidayOpportunity(dayIndex: today + d, label: 'Valentine / Winter Window', demandBoost: 1.12));
      } else if (info.month == 5 && info.dayOfMonth >= 20 && info.dayOfMonth <= 30) {
        out.add(CalendarHolidayOpportunity(dayIndex: today + d, label: 'Early Summer Kickoff', demandBoost: 1.18));
      } else if (info.month == 7 && info.dayOfMonth >= 1 && info.dayOfMonth <= 10) {
        out.add(CalendarHolidayOpportunity(dayIndex: today + d, label: 'Mid-Summer Peak', demandBoost: 1.22));
      } else if (info.month == 10 && info.dayOfMonth >= 20 && info.dayOfMonth <= 31) {
        out.add(CalendarHolidayOpportunity(dayIndex: today + d, label: 'Festive / Halloween Surge', demandBoost: 1.20));
      } else if (info.month == 12 && info.dayOfMonth >= 15 && info.dayOfMonth <= 28) {
        out.add(CalendarHolidayOpportunity(dayIndex: today + d, label: 'Holiday Tentpole Window', demandBoost: 1.28));
      }
    }
    return out;
  }

  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final slot in state.programmingSlots) {
      if (slot.launched || slot.premiereStatus == PremiereStatus.cancelled) continue;

      // Keep delivery & confirmation status synced accurately before air date
      _syncSlotStatus(state, slot);

      if (slot.scheduledDay > today) continue;

      // Run strict 9-point Premiere Validation Gate!
      final check = validatePremiere(state, slot);
      if (!check.ok) {
        if (check.recommendedAction == 'cancel') {
          slot
            ..premiereStatus = PremiereStatus.cancelled
            ..failureReason = check.reasonSummary;
          if (slot.marketingSpendM > 0) {
            slot.marketingWasteM = SimMath.round2(slot.marketingWasteM + slot.marketingSpendM);
          }
          final plat = state.platformById(slot.platformId);
          if (plat != null && plat.ownerCompanyId == state.playerCompanyId) {
            state.emitNews(
              category: NewsCategory.productionDelay,
              headline: 'Premiere cancelled: "${slot.title}"',
              detail: check.reasonSummary,
              sourceEntityType: 'ott',
              sourceEntityId: '${plat.id}',
              priority: 'important',
            );
          }
        } else {
          // Postpone by 7 days (or 14 for legacy placeholder) and apply delay marketing waste
          slot
            ..premiereStatus = PremiereStatus.postponed
            ..scheduledDay = today + (slot.isLegacyPending ? 30 : 7)
            ..failureReason = check.reasonSummary;
          if (!slot.isLegacyPending) {
            PremiereMarketingSystem.applyDelayWaste(state, slot, check.reasonSummary);
          }
          final plat = state.platformById(slot.platformId);
          if (plat != null && plat.ownerCompanyId == state.playerCompanyId && !slot.isLegacyPending) {
            state.emitNews(
              category: NewsCategory.productionDelay,
              headline: 'Premiere postponed: "${slot.title}"',
              detail: '${check.reasonSummary} Moved to ${state.calendar.resolve(slot.scheduledDay).shortLabel}.',
              sourceEntityType: 'ott',
              sourceEntityId: '${plat.id}',
              priority: 'important',
            );
          }
        }
        continue;
      }

      // VALIDATED! Execute premiere strictly using existing linked ContentTitle / BroadcastEventRight!
      final plat = state.platformById(slot.platformId)!;
      if (slot.sourceType == ProgrammingSourceType.liveEvent) {
        final ev = state.broadcastEventById(slot.productionId)!;
        final res = BroadcastRightsSystem.executeBroadcast(state, ev);
        slot
          ..launched = true
          ..premiereStatus = PremiereStatus.premiered
          ..deliveryStatus = DeliveryStatus.delivered
          ..actualPremiereDay = today
          ..lastImpactSubsM = res.subLiftM
          ..lastImpactSummary = res.summary
          ..failureReason = '';
        if (plat.ownerCompanyId == state.playerCompanyId) {
          state.emitNews(
            category: NewsCategory.streamingMilestone,
            headline: '${plat.name} airs "${ev.title}"',
            detail: res.summary,
            sourceEntityType: 'ott',
            sourceEntityId: '${plat.id}',
            priority: 'important',
          );
        }
        continue;
      }

      // Look up EXISTING ContentTitle (NEVER create one inside the calendar!)
      final ct = _resolveExistingTitle(state, slot);
      if (ct == null) {
        slot
          ..premiereStatus = PremiereStatus.postponed
          ..scheduledDay = today + 7
          ..failureReason = 'Awaiting ContentTitle registration from production delivery.';
        continue;
      }

      // Mark executed BEFORE calculating lift so duplicate execution is impossible
      slot
        ..launched = true
        ..contentId = ct.id
        ..premiereStatus = PremiereStatus.premiered
        ..deliveryStatus = DeliveryStatus.delivered
        ..actualPremiereDay = today
        ..failureReason = '';
      ct
        ..premiereExecuted = true
        ..premiereDayActual = today;

      // Competing rival premieres within ±7 days
      final rivalClashes = state.programmingSlots
          .where((o) =>
              o.id != slot.id &&
              o.platformId != slot.platformId &&
              (o.launched ? o.actualPremiereDay : o.scheduledDay) >= today - 7 &&
              (o.launched ? o.actualPremiereDay : o.scheduledDay) <= today + 7 &&
              o.premiereStatus != PremiereStatus.cancelled)
          .length;

      final activeCtr = state.contracts
          .where((c) => c.active && c.titleId == ct.id && c.licenseePlatformId == plat.id)
          .toList();
      final isExcl = activeCtr.isNotEmpty
          ? activeCtr.first.isExclusive
          : (ct.ownerCompanyId == plat.ownerCompanyId);

      // Talent star power + franchise lift from real linked Movie/Series
      var starSum = 0.0;
      var franMult = 1.0;
      var movieAwareness = slot.marketingAwareness;
      if (ct.sourceMovieId > 0) {
        final mv = state.movieById(ct.sourceMovieId);
        if (mv != null) {
          movieAwareness = movieAwareness > mv.marketing.awareness ? movieAwareness : mv.marketing.awareness;
          for (final tid in mv.leadCastIds) {
            starSum += state.talentById(tid)?.starPower ?? 0.0;
          }
          if (mv.franchiseId > 0) {
            franMult = state.franchiseById(mv.franchiseId)?.boxOfficeMultiplier ?? 1.0;
          }
        }
      } else if (ct.sourceSeriesId > 0) {
        final sr = state.seriesById(ct.sourceSeriesId);
        if (sr != null) {
          for (final tid in sr.recurringCastIds) {
            starSum += state.talentById(tid)?.starPower ?? 0.0;
          }
          if (sr.franchiseId > 0) {
            franMult = state.franchiseById(sr.franchiseId)?.boxOfficeMultiplier ?? 1.0;
          }
        }
      }

      final impact = OttAudienceEngine.evaluatePremiereImpact(
        state,
        platform: plat,
        title: ct,
        eligibleTerritories: slot.eligibleTerritories,
        isExclusive: isExcl,
        marketingAwareness: movieAwareness,
        marketingAnticipation: slot.marketingAnticipation,
        talentStarPowerSum: starSum,
        franchiseMultiplier: franMult,
        rivalPremieresNearCount: rivalClashes,
      );

      plat.pendingSubscribersBoostM = SimMath.round4(plat.pendingSubscribersBoostM + impact.estimatedNewSubsM);
      plat.lastMajorPremiereDay = today;
      ct.estimatedSubsAcquiredM = SimMath.round4(ct.estimatedSubsAcquiredM + impact.estimatedNewSubsM);
      slot
        ..lastImpactSubsM = impact.estimatedNewSubsM
        ..lastImpactSummary = impact.explanation;

      if (plat.ownerCompanyId == state.playerCompanyId) {
        state.emitNews(
          category: NewsCategory.streamingMilestone,
          headline: '${plat.name} premieres "${slot.title}"',
          detail: impact.explanation,
          sourceEntityType: 'ott',
          sourceEntityId: '${plat.id}',
          priority: 'important',
        );
      }
    }
  }

  static void _syncSlotStatus(WorldState state, ProgrammingSlot slot) {
    if (slot.isLegacyPending) return;
    if (slot.sourceType == ProgrammingSourceType.movie) {
      final m = state.movieById(slot.productionId);
      if (m == null) return;
      slot.deliveryStatus = m.postProduction.finalDelivered || m.phase == ProductionPhase.released
          ? DeliveryStatus.delivered
          : (m.phase == ProductionPhase.postProduction ? DeliveryStatus.awaitingDelivery : DeliveryStatus.inProduction);
      if (slot.contentId <= 0) {
        final ts = state.titles.where((t) => t.sourceMovieId == m.id).toList();
        if (ts.isNotEmpty) slot.contentId = ts.first.id;
      }
    } else if (slot.sourceType == ProgrammingSourceType.series) {
      final s = state.seriesById(slot.productionId);
      final sn = s?.currentSeason;
      if (sn == null) return;
      final done = sn.episodes.isNotEmpty && sn.episodes.every((e) => e.delivered);
      slot.deliveryStatus = done ? DeliveryStatus.delivered : DeliveryStatus.inProduction;
      if (slot.contentId <= 0 && s != null) {
        final ts = state.titles.where((t) => t.sourceSeriesId == s.id).toList();
        if (ts.isNotEmpty) slot.contentId = ts.first.id;
      }
    } else if (slot.sourceType == ProgrammingSourceType.commission) {
      final cm = state.commissionById(slot.productionId);
      if (cm == null) return;
      if (cm.isDelivered) {
        slot.deliveryStatus = DeliveryStatus.delivered;
        if (cm.contentTitleId > 0) slot.contentId = cm.contentTitleId;
        if (cm.licenseContractId > 0) slot.contractId = cm.licenseContractId;
      }
    }
    if (slot.deliveryStatus == DeliveryStatus.delivered &&
        slot.premiereStatus == PremiereStatus.tentative &&
        validatePremiere(state, slot).ok) {
      slot.premiereStatus = PremiereStatus.confirmed;
      slot.failureReason = '';
    }
  }

  static ContentTitle? _resolveExistingTitle(WorldState state, ProgrammingSlot slot) {
    if (slot.contentId > 0) {
      final ct = state.titleById(slot.contentId);
      if (ct != null) return ct;
    }
    if (slot.sourceType == ProgrammingSourceType.movie && slot.productionId > 0) {
      final list = state.titles.where((t) => t.sourceMovieId == slot.productionId).toList();
      if (list.isNotEmpty) return list.first;
    }
    if (slot.sourceType == ProgrammingSourceType.series && slot.productionId > 0) {
      final list = state.titles.where((t) => t.sourceSeriesId == slot.productionId).toList();
      if (list.isNotEmpty) return list.first;
    }
    return null;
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
