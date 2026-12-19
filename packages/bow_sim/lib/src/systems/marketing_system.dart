/// Marketing campaign engine supporting all 12 promotional levers with
/// realistic diminishing returns, tracking reach, awareness, audience interest,
/// social sentiment, trailer performance, and advance ticket bookings.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/content_data.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/world_state.dart';

class MarketingSystem {
  MarketingSystem._();

  static double costForAction(MovieEntity movie, MarketingActionDef action) {
    final scaleMult = switch (movie.scale) {
      MovieScale.micro => 0.35,
      MovieScale.indie => 0.70,
      MovieScale.mid => 1.25,
      MovieScale.event => 2.15,
      MovieScale.tentpole => 3.10,
    };
    return SimMath.round2(action.baseCostM * scaleMult);
  }

  static SimResult<MovieEntity> runCampaignAction(
    WorldState state, {
    required int movieId,
    required String actionId,
  }) {
    final m = state.movieById(movieId);
    if (m == null) return const SimResult.failure('Movie not found.');
    if (m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Campaign can only run before release.');
    }
    final comp = state.companyById(m.ownerCompanyId);
    if (comp == null || !comp.isActive) {
      return const SimResult.failure('Company not active.');
    }
    final def = ContentData.marketingAction(actionId);
    final uses = m.marketing.actionCounts[def.id] ?? 0;
    if (uses >= def.maxUses) {
      return SimResult.failure('${def.name} already hit maximum (${def.maxUses}x).');
    }

    final cost = costForAction(m, def);
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('${def.name} requires ${SimMath.formatMoney(cost)}.');
    }

    comp.ledger.spend(
      TxCategory.marketing,
      cost,
      idempotencyKey: 'mkt_${m.id}_${def.id}_$uses',
    );
    m.marketing.spendM = SimMath.round2(m.marketing.spendM + cost);
    m.marketing.actionCounts[def.id] = uses + 1;

    // Realistic diminishing returns as awareness/reach approach saturation!
    final repeatFactor = SimMath.powSafe(0.68, uses);
    final headReach = (1.0 - m.marketing.reach).clamp(0.08, 1.0);
    final headAware = (1.0 - m.marketing.awareness).clamp(0.08, 1.0);
    final headInt = (1.0 - m.marketing.interest).clamp(0.08, 1.0);

    m.marketing.reach = SimMath.round4(
      SimMath.clamp(m.marketing.reach + def.reachGain * repeatFactor * headReach, 0, 0.99),
    );
    m.marketing.awareness = SimMath.round4(
      SimMath.clamp(m.marketing.awareness + def.awarenessGain * repeatFactor * headAware, 0, 0.99),
    );
    m.marketing.interest = SimMath.round4(
      SimMath.clamp(m.marketing.interest + def.interestGain * repeatFactor * headInt, 0, 0.99),
    );
    m.marketing.sentiment = SimMath.round4(
      SimMath.clamp(m.marketing.sentiment + def.sentimentShift * repeatFactor, 0.1, 0.98),
    );

    if (def.id == 'trailer' || def.id == 'teaser') {
      final qualityPeek = m.qualityOverall > 0 ? m.qualityOverall : m.scriptQuality;
      final score = SimMath.clamp(
        42 + qualityPeek * 0.45 + state.rng.gauss(stdDev: 7.0),
        18,
        99,
      );
      m.marketing.trailerPerformance = SimMath.round1(score);
      if (score >= 78) {
        m.marketing.interest = SimMath.clamp(m.marketing.interest + 0.08, 0, 0.99);
        m.marketing.sentiment = SimMath.clamp(m.marketing.sentiment + 0.06, 0, 0.99);
      }
    }

    // Advance ticket booking revenue projection
    final advM = SimMath.round2(
      m.budgetM * 0.08 * def.advanceBoost * (0.6 + m.marketing.interest) * repeatFactor,
    );
    m.marketing.advanceBookingsM = SimMath.round2(m.marketing.advanceBookingsM + advM);

    return SimResult.success(
      m,
      '${def.name} launched (${SimMath.formatMoney(cost)}). Awareness ${(m.marketing.awareness * 100).round()}%.',
    );
  }
}
