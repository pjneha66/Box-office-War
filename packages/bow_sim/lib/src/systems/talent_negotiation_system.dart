/// Phase 5: Meaningful Talent Negotiations, Preferences, Multi-Term Contract
/// Accounting, Conditional Bonus Guards, and Career Events (`bow_sim` v52).
///
/// Talent evaluates salary, script quality, director & studio reputation,
/// scheduling conflicts, genre fit, franchise upside, existing obligations, and
/// rival offers — capable of rejecting or counteroffering even when the player
/// has plenty of cash!
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/talent.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';
import 'world_factory.dart';

class TalentNegotiationSystem {
  TalentNegotiationSystem._();

  /// Derives deterministic personality preferences for any talent member.
  static TalentPreferences preferencesFor(TalentMember t) {
    final hash = t.id % 5;
    final goal = switch (hash) {
      0 => 'prestige',
      1 => 'blockbuster',
      2 => 'wealth',
      3 => 'franchise',
      _ => 'versatile',
    };
    final favs = t.genreCompatibility.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return TalentPreferences(
      careerGoal: goal,
      feePriority: goal == 'wealth' ? 0.85 : (goal == 'prestige' ? 0.35 : 0.60),
      prestigePriority: goal == 'prestige' ? 0.90 : 0.40,
      backendPriority: goal == 'blockbuster' || goal == 'franchise' ? 0.82 : 0.32,
      preferredGenres: favs.take(3).map((e) => e.key).toList(),
      homeRegion: t.homeMarketId,
      loyaltyToCompanyId: t.contractedCompanyId,
    );
  }

  /// Submits a structured multi-term contract offer. Can reject or counter!
  static SimResult<TalentOffer> submitOffer(
    WorldState state, {
    required int talentId,
    required String companyId,
    int projectMovieId = 0,
    int projectSeriesId = 0,
    required String movieTitle,
    required String genreId,
    required double scriptQuality,
    required double directorReputation,
    required bool isFranchise,
    required double upfrontSalaryM,
    double profitSharePct = 0.0,
    double boBonusThresholdM = 120.0,
    double boBonusM = 0.0,
    double ottBonusViewsM = 20.0,
    double ottBonusM = 0.0,
    bool sequelCommitted = false,
    int multiPictureCount = 1,
    bool exclusive = false,
    double creativeControl = 0.5,
    int promoDaysRequired = 10,
    int billingOrder = 1,
    int durationDays = 100,
  }) {
    final t = state.talentById(talentId);
    final comp = state.companyById(companyId);
    if (t == null || t.retired || comp == null || !comp.isActive) {
      return const SimResult.failure('Talent or company unavailable.');
    }
    final today = state.calendar.dayIndex;
    if (t.injuryDaysLeft > 0) {
      return SimResult.failure('${t.name} is unavailable due to injury (${t.injuryDaysLeft}d remaining).');
    }
    if (!t.isAvailableOn(today)) {
      return SimResult.failure('${t.name} has a scheduling conflict until ${state.calendar.resolve(t.bookedUntilDay).shortLabel}.');
    }
    if (t.contractedCompanyId.isNotEmpty && t.contractedCompanyId != comp.id && t.contractProjectsLeft > 0) {
      return SimResult.failure('${t.name} is under exclusive contract elsewhere (${t.contractProjectsLeft} left).');
    }
    // Reject duplicate open offers for the same (company, talent, project)
    final dupOpen = state.talentOffers.any((o) =>
        o.isOpen &&
        o.companyId == comp.id &&
        o.talentId == t.id &&
        ((projectMovieId > 0 && o.projectMovieId == projectMovieId) ||
            (projectSeriesId > 0 && o.projectSeriesId == projectSeriesId) ||
            (projectMovieId == 0 && projectSeriesId == 0 && o.movieTitle.toLowerCase() == movieTitle.trim().toLowerCase())));
    if (dupOpen) {
      return SimResult.failure('An open negotiation already exists with ${t.name} for this project.');
    }
    // Verify bound project exists & is owned by this company
    if (projectMovieId > 0) {
      final m = state.movieById(projectMovieId);
      if (m == null || m.ownerCompanyId != comp.id) {
        return const SimResult.failure('Invalid or unowned target movie ID.');
      }
    }
    if (projectSeriesId > 0) {
      final sr = state.seriesById(projectSeriesId);
      if (sr == null || sr.ownerCompanyId != comp.id) {
        return const SimResult.failure('Invalid or unowned target series ID.');
      }
    }

    // Rival competing offer picked deterministically from active studios with cash
    final rivalComp = state.companies
        .where((c) => !c.isPlayer && c.isActive && c.kind == CompanyKind.studio && c.cashM > t.salaryM * 4)
        .toList();
    final pickedRival = rivalComp.isEmpty ? null : rivalComp[(t.id + today) % rivalComp.length];
    final rivalOfferM = (t.starPower >= 5.5 && pickedRival != null)
        ? SimMath.round2(t.salaryM * (0.98 + state.rng.nextDouble() * 0.25))
        : 0.0;
    final rivalName = rivalOfferM > 0 && pickedRival != null ? pickedRival.name : '';

    final offer = TalentOffer(
      id: state.ids.next(),
      talentId: t.id,
      companyId: comp.id,
      projectMovieId: projectMovieId,
      projectSeriesId: projectSeriesId,
      movieTitle: movieTitle.trim().isEmpty ? 'Untitled Project' : movieTitle.trim(),
      genreId: genreId,
      scriptQuality: scriptQuality.clamp(20, 99),
      directorReputation: directorReputation.clamp(10, 100),
      isFranchise: isFranchise,
      upfrontSalaryM: SimMath.round2(upfrontSalaryM.clamp(0.1, 80.0)),
      profitSharePct: SimMath.clamp(profitSharePct, 0.0, 0.20),
      boBonusThresholdM: boBonusThresholdM.clamp(20, 1000),
      boBonusM: SimMath.round2(boBonusM.clamp(0.0, 30.0)),
      ottBonusViewsM: ottBonusViewsM.clamp(1, 200),
      ottBonusM: SimMath.round2(ottBonusM.clamp(0.0, 20.0)),
      sequelCommitted: sequelCommitted,
      multiPictureCount: multiPictureCount.clamp(1, 5),
      exclusive: exclusive,
      creativeControl: creativeControl.clamp(0.0, 1.0),
      promoDaysRequired: promoDaysRequired.clamp(0, 45),
      billingOrder: billingOrder.clamp(1, 5),
      startDay: today,
      endDay: today + durationDays.clamp(30, 365),
      rivalOfferM: rivalOfferM,
      rivalName: rivalName,
      createdDay: today,
      deadlineDay: today + 14,
    );
    _evaluateOffer(state, t, comp, offer);
    state.talentOffers.insert(0, offer);
    if (state.talentOffers.length > 40) state.talentOffers.removeLast();
    return SimResult.success(offer, offer.lastMessage);
  }

  /// Submits a revised round in an open talent negotiation.
  static SimResult<TalentOffer> counterOffer(
    WorldState state, {
    required int offerId,
    required double newUpfrontM,
    double? newProfitSharePct,
    double? newBoBonusM,
    bool? sequelCommitted,
    double? creativeControl,
  }) {
    final matches = state.talentOffers.where((o) => o.id == offerId && o.isOpen).toList();
    if (matches.isEmpty) return const SimResult.failure('Negotiation is closed.');
    final offer = matches.first;
    final t = state.talentById(offer.talentId);
    final comp = state.companyById(offer.companyId);
    if (t == null || comp == null) return const SimResult.failure('Missing negotiation party.');
    offer.round++;
    offer.upfrontSalaryM = SimMath.round2(newUpfrontM.clamp(0.1, 80.0));
    if (newProfitSharePct != null) offer.profitSharePct = SimMath.clamp(newProfitSharePct, 0.0, 0.20);
    if (newBoBonusM != null) offer.boBonusM = SimMath.round2(newBoBonusM.clamp(0.0, 30.0));
    if (sequelCommitted != null) offer.sequelCommitted = sequelCommitted;
    if (creativeControl != null) offer.creativeControl = creativeControl.clamp(0.0, 1.0);
    offer.deadlineDay = state.calendar.dayIndex + 10;
    _evaluateOffer(state, t, comp, offer);
    return SimResult.success(offer, offer.lastMessage);
  }

  /// Signs a countered/approved offer into a binding [TalentContract] & ledger obligation!
  static SimResult<TalentContract> acceptOffer(WorldState state, int offerId) {
    final matches = state.talentOffers.where((o) => o.id == offerId && o.isOpen).toList();
    if (matches.isEmpty) return const SimResult.failure('Offer is closed.');
    final offer = matches.first;
    final today = state.calendar.dayIndex;
    if (today > offer.deadlineDay) {
      offer.status = 'expired';
      offer.lastMessage = 'Offer deadline expired.';
      return const SimResult.failure('Offer deadline expired.');
    }
    if (offer.status != 'countered' || offer.acceptanceScore < 0.72) {
      return const SimResult.failure('Talent has not accepted these terms yet — counter higher.');
    }
    final t = state.talentById(offer.talentId);
    final comp = state.companyById(offer.companyId);
    if (t == null || t.retired || comp == null || !comp.isActive) return const SimResult.failure('Missing party.');
    if (t.injuryDaysLeft > 0) {
      return SimResult.failure('${t.name} is injured (${t.injuryDaysLeft}d remaining).');
    }
    if (!t.isAvailableOn(today)) {
      return SimResult.failure('${t.name} became unavailable due to a scheduling conflict.');
    }
    if (t.contractedCompanyId.isNotEmpty && t.contractedCompanyId != comp.id && t.contractProjectsLeft > 0) {
      return SimResult.failure('${t.name} signed an exclusive contract elsewhere.');
    }
    // Check overlapping active contracts for the same talent
    final overlaps = state.talentContracts.any((c) =>
        c.status == 'active' &&
        c.talentId == t.id &&
        !(offer.endDay < c.startDay || offer.startDay > c.endDay) &&
        c.companyId != comp.id);
    if (overlaps) {
      return SimResult.failure('${t.name} already holds an overlapping active contract.');
    }
    final fee = offer.counterUpfrontM > 0 ? offer.counterUpfrontM : offer.upfrontSalaryM;
    final ps = offer.counterProfitSharePct > 0 ? offer.counterProfitSharePct : offer.profitSharePct;
    final boB = offer.counterBoBonusM > 0 ? offer.counterBoBonusM : offer.boBonusM;
    final ottB = offer.counterOttBonusM > 0 ? offer.counterOttBonusM : offer.ottBonusM;
    if (!state.sandboxMode && comp.cashM < fee) {
      return SimResult.failure('Signing upfront salary requires ${SimMath.formatMoney(fee)}.');
    }
    final contractId = state.ids.next();
    final reservationId = state.ids.next();
    comp.ledger.spend(TxCategory.talentFee, fee, idempotencyKey: 'tctr_$contractId');
    t.bookedUntilDay = offer.endDay;
    t.bookedProjectTitle = offer.movieTitle;
    t.careerEarningsM = SimMath.round2(t.careerEarningsM + fee);
    // NEVER mutate global t.profitShareRate — bind strictly to the target project!
    if (offer.exclusive || offer.multiPictureCount > 1) {
      t.contractedCompanyId = comp.id;
      t.contractProjectsLeft = (t.contractProjectsLeft + offer.multiPictureCount).clamp(1, 5);
    }

    final ctr = TalentContract(
      id: contractId,
      talentId: t.id,
      companyId: comp.id,
      projectMovieId: offer.projectMovieId,
      projectSeriesId: offer.projectSeriesId,
      reservationId: reservationId,
      roleId: t.role.id,
      upfrontSalaryM: fee,
      profitSharePct: ps,
      boBonusThresholdM: offer.boBonusThresholdM,
      boBonusM: boB,
      ottBonusViewsM: offer.ottBonusViewsM,
      ottBonusM: ottB,
      sequelCommitted: offer.sequelCommitted,
      multiPictureCount: offer.multiPictureCount,
      multiPictureUsed: (offer.projectMovieId > 0 || offer.projectSeriesId > 0) ? 1 : 0,
      exclusive: offer.exclusive,
      creativeControl: offer.creativeControl,
      startDay: offer.startDay,
      endDay: offer.endDay,
      promoDaysRequired: offer.promoDaysRequired,
      billingOrder: offer.billingOrder,
    );
    state.talentContracts.add(ctr);

    if (offer.projectMovieId > 0) {
      final m = state.movieById(offer.projectMovieId);
      if (m != null && m.ownerCompanyId == comp.id) {
        m.contractIds.add(contractId);
        if (ps > 0) m.profitShareByTalentId[t.id] = ps;
      }
    }
    // Reject competing open offers for the same talent with overlapping dates
    for (final other in state.talentOffers) {
      if (other.id != offer.id && other.isOpen && other.talentId == t.id) {
        if (!(other.endDay < offer.startDay || other.startDay > offer.endDay)) {
          other.status = 'rejected';
          other.lastMessage = '${t.name} signed a conflicting production commitment.';
        }
      }
    }
    offer.status = 'accepted';
    offer.lastMessage = 'Signed ${t.name} for ${SimMath.formatMoney(fee)}${ps > 0 ? ' + ${(ps * 100).toStringAsFixed(1)}% backend' : ''}.';
    return SimResult.success(ctr, offer.lastMessage);
  }

  static void _evaluateOffer(WorldState state, TalentMember t, dynamic comp, TalentOffer offer) {
    final prefs = preferencesFor(t);
    final studioRep = (comp.reputation as double).clamp(5.0, 100.0);

    // Prestige actors happily accept lower upfront for strong script/director!
    final prestigeDiscount = prefs.careerGoal == 'prestige' && offer.scriptQuality >= 78 ? 0.78 : 1.0;
    final exclusivityPremium = offer.exclusive ? 1.18 : 1.0;
    final rivalFloor = offer.rivalOfferM > 0 ? offer.rivalOfferM * 0.94 : 0.0;
    final askUpfront = SimMath.round2(
      ((t.salaryM * prestigeDiscount * exclusivityPremium) > rivalFloor
              ? (t.salaryM * prestigeDiscount * exclusivityPremium)
              : rivalFloor)
          .clamp(0.2, 80.0),
    );
    // Blockbuster stars demand real backend participation!
    final desiredPs = prefs.careerGoal == 'blockbuster' && t.starPower >= 5.0 ? 0.06 : (prefs.backendPriority * 0.04);

    final feeRatio = SimMath.clamp(offer.upfrontSalaryM / askUpfront, 0.0, 1.5);
    final backendCredit = (offer.profitSharePct >= desiredPs ? 0.14 : offer.profitSharePct * 1.4) +
        (offer.boBonusM / askUpfront).clamp(0.0, 0.18) +
        (offer.ottBonusM / askUpfront).clamp(0.0, 0.12);
    final scriptFit = (offer.scriptQuality / 100.0) * (0.28 + prefs.prestigePriority * 0.30);
    final genreFit = (t.fitForGenre(offer.genreId) - 0.85).clamp(-0.15, 0.25);
    final repBonus = (studioRep / 100.0) * 0.14 + (offer.directorReputation / 100.0) * 0.12;
    final franBonus = offer.isFranchise && prefs.careerGoal == 'franchise' ? 0.12 : 0.0;
    final promoPenalty = offer.promoDaysRequired > 20 ? -0.06 : 0.0;
    final billingPenalty = offer.billingOrder > 2 && t.starPower >= 6.0 ? -0.10 : 0.0;

    final score = SimMath.round4(
      feeRatio * (0.45 + prefs.feePriority * 0.20) +
          backendCredit +
          scriptFit +
          genreFit +
          repBonus +
          franBonus +
          promoPenalty +
          billingPenalty,
    );
    offer.acceptanceScore = score;

    if (score >= 0.96 || (score >= 0.84 && offer.upfrontSalaryM >= askUpfront * 0.94)) {
      offer.acceptanceScore = SimMath.clamp(score, 0.85, 1.0);
      offer.status = 'countered';
      offer.counterUpfrontM = offer.upfrontSalaryM;
      offer.counterProfitSharePct = offer.profitSharePct;
      offer.counterBoBonusM = offer.boBonusM;
      offer.lastMessage = '${t.name} agrees to your terms (${SimMath.formatMoney(offer.upfrontSalaryM)}) — tap Sign Contract!';
    } else if (offer.round >= 4 || score < 0.48) {
      offer.status = 'rejected';
      offer.lastMessage = '${t.name} passed on the offer${offer.rivalName.isNotEmpty ? ' (considering ${offer.rivalName} at ${SimMath.formatMoney(offer.rivalOfferM)})' : ' (below career goals/valuation)'}.';
    } else {
      offer.status = 'countered';
      offer.counterUpfrontM = SimMath.round2((askUpfront * 0.65 + offer.upfrontSalaryM * 0.35).clamp(0.2, 80.0));
      offer.counterProfitSharePct = SimMath.round4(desiredPs > offer.profitSharePct ? desiredPs : offer.profitSharePct);
      offer.counterBoBonusM = prefs.careerGoal == 'blockbuster' ? SimMath.round2((askUpfront * 0.25).clamp(0.5, 10.0)) : offer.boBonusM;
      offer.counterOttBonusM = prefs.careerGoal == 'versatile' ? SimMath.round2((askUpfront * 0.15).clamp(0.25, 6.0)) : offer.ottBonusM;
      offer.lastMessage = '${t.name} counters at ${SimMath.formatMoney(offer.counterUpfrontM)} + ${(offer.counterProfitSharePct * 100).toStringAsFixed(1)}% backend${offer.counterBoBonusM > 0 ? ' + ${SimMath.formatMoney(offer.counterBoBonusM)} BO bonus' : ''}.';
    }
  }

  /// Settles conditional box-office & streaming bonuses strictly against the
  /// bound production (`projectMovieId == m.id`, NEVER by loose talentId match!).
  static void settleConditionalBonuses(WorldState state, MovieEntity m) {
    for (final c in state.talentContracts) {
      if (c.status != 'active' || c.companyId != m.ownerCompanyId) continue;
      if (c.projectMovieId != m.id) continue;
      final comp = state.companyById(c.companyId);
      if (comp == null || !comp.isActive) continue;

      if (!c.boBonusPaid && c.boBonusM > 0 && c.boBonusThresholdM > 0 && m.worldwideGrossM >= c.boBonusThresholdM) {
        if (state.sandboxMode || comp.cashM >= c.boBonusM || comp.totalDebtM < comp.creditLimitM) {
          if (comp.ledger.spend(TxCategory.profitParticipation, c.boBonusM, idempotencyKey: 'tbo_${c.id}_${m.id}')) {
            c.boBonusPaid = true;
            final t = state.talentById(c.talentId);
            if (t != null) t.careerEarningsM = SimMath.round2(t.careerEarningsM + c.boBonusM);
          }
        }
      }
      if (!c.ottBonusPaid && c.ottBonusM > 0 && c.ottBonusViewsM > 0) {
        final ct = state.titles.where((x) => x.sourceMovieId == m.id).toList();
        if (ct.isNotEmpty && ct.first.totalViewsM >= c.ottBonusViewsM) {
          if (state.sandboxMode || comp.cashM >= c.ottBonusM || comp.totalDebtM < comp.creditLimitM) {
            if (comp.ledger.spend(TxCategory.profitParticipation, c.ottBonusM, idempotencyKey: 'tott_${c.id}_${m.id}')) {
              c.ottBonusPaid = true;
              final t = state.talentById(c.talentId);
              if (t != null) t.careerEarningsM = SimMath.round2(t.careerEarningsM + c.ottBonusM);
            }
          }
        }
      }
      final boDone = c.boBonusM <= 0 || c.boBonusPaid;
      final ottDone = c.ottBonusM <= 0 || c.ottBonusPaid;
      if (boDone && ottDone && !m.inTheaters) {
        c.status = 'completed';
      }
    }
  }

  /// Monthly talent career events: breakouts, slumps, comebacks, injuries,
  /// disputes, mentorship, and discovery!
  static void tickCareerEventsMonthly(WorldState state) {
    final active = state.talent.where((t) => !t.retired).toList();
    for (final t in active) {
      if (t.injuryDaysLeft > 0) t.injuryDaysLeft = (t.injuryDaysLeft - 30).clamp(0, 365);
    }
    if (active.isEmpty) return;

    // Modest probability (1–2 meaningful headlines per year, never spammy!)
    if (!state.rng.chance(0.10)) return;
    final pick = state.rng.pick(active);
    final roll = state.rng.nextDouble();
    if (roll < 0.24 && pick.age <= 32) {
      // Breakout discovery / rise
      pick.popularity = SimMath.clamp(pick.popularity + 10.0, 5, 100);
      pick.starPower = SimMath.clamp(pick.starPower + 0.65, 0.2, 10.0);
      pick.salaryM = SimMath.round2(pick.salaryM * 1.18);
      pick.careerStateLabel = 'Breakout';
      state.emitNews(
        category: NewsCategory.casting,
        headline: '${pick.name} breaks out as a hot ticket',
        detail: 'Surging fanbase lifts star power to ${pick.starPower.toStringAsFixed(1)} and quotes to ${SimMath.formatMoney(pick.salaryM)}.',
        sourceEntityType: 'talent',
        sourceEntityId: '${pick.id}',
      );
    } else if (roll < 0.42 && pick.fatigue >= 45) {
      // Temporary injury / unavailability
      pick.injuryDaysLeft = 45;
      pick.careerStateLabel = 'Recovering';
      state.emitNews(
        category: NewsCategory.talentDispute,
        headline: '${pick.name} sidelined for 45 days',
        detail: 'Temporary injury pauses availability on new casting commitments.',
        sourceEntityType: 'talent',
        sourceEntityId: '${pick.id}',
      );
    } else if (roll < 0.60 && pick.reputation >= 58) {
      // Mentorship lifts an emerging talent
      final rookies = active.where((x) => x.id != pick.id && x.age <= 26 && x.skill < 70).toList();
      if (rookies.isNotEmpty) {
        final mentee = state.rng.pick(rookies);
        mentee.skill = SimMath.clamp(mentee.skill + 4.0, 20, 99);
        mentee.careerStateLabel = 'Mentored';
      }
    } else if (roll < 0.78 && pick.popularity < 48) {
      // Comeback arc
      pick.popularity = SimMath.clamp(pick.popularity + 12.0, 5, 100);
      pick.reputation = SimMath.clamp(pick.reputation + 8.0, 10, 100);
      pick.careerStateLabel = 'Comeback';
    } else if (pick.starPower >= 5.0 && pick.popularity > 55) {
      // Career slump after overexposure
      pick.popularity = SimMath.clamp(pick.popularity - 7.0, 5, 100);
      pick.starPower = SimMath.clamp(pick.starPower - 0.35, 0.2, 10.0);
      pick.careerStateLabel = 'Slump';
    } else {
      // Fresh talent discovery
      final fresh = WorldFactory.generateTalent(state, state.rng.pick(TalentRole.values), isStar: false);
      fresh.careerStateLabel = 'Rising';
      state.registerTalent(fresh);
    }
  }

  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final o in state.talentOffers) {
      if (o.isOpen && today > o.deadlineDay) {
        o.status = 'expired';
        o.lastMessage = 'Offer deadline expired.';
      }
    }
  }
}
