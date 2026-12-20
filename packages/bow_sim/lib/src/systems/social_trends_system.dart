/// v61 Persistent Social Creators, Migration & Organic Entertainment Trends.
///
/// Trends emerge ONLY from real simulated releases, trailers, games, and talent
/// news. Owned social platforms do NOT give unlimited free advertising to
/// sister companies — awareness lifts are bounded and organic.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';

class SocialTrendsSystem {
  SocialTrendsSystem._();

  static const int maxActiveTrends = 24;

  static void ensureSeedCreators(WorldState state) {
    if (state.v61.creators.isNotEmpty) return;
    const names = [
      ('Maya Streams', 'gaming', 3.4),
      ('Rohan Reels', 'film', 2.8),
      ('Elena Critics', 'film', 1.9),
      ('Koji Arcade', 'gaming', 4.1),
      ('Zara Pop', 'music', 5.2),
      ('Devon Tech', 'tech', 2.3),
      ('Nadia Comedy', 'comedy', 3.7),
      ('Leo Reviews', 'film', 2.1),
    ];
    for (final n in names) {
      state.v61.creators.add(SocialCreatorProfile(
        id: state.ids.next(),
        name: n.$1,
        category: n.$2,
        followersM: n.$3,
        engagementRate: SimMath.round2(0.05 + state.rng.nextDouble() * 0.06),
        reputation: SimMath.round1(55 + state.rng.nextDouble() * 30),
        loyalty: 50.0,
      ));
    }
  }

  static SimResult<SocialCreatorProfile> signCreator(
    WorldState state, {
    required int creatorId,
    required int platformId,
    required double monthlyFeeM,
    int durationMonths = 12,
  }) {
    final cr = state.v61.creators.where((c) => c.id == creatorId).firstOrNull;
    final plat = state.empire.socialById(platformId);
    if (cr == null || plat == null) return const SimResult.failure('Creator or platform not found.');
    final comp = state.companyById(plat.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final fee = SimMath.round2(SimMath.clamp(monthlyFeeM, 0.05, 15.0));
    if (!comp.ledger.spend(TxCategory.socialCreatorPayouts, fee,
        idempotencyKey: 'cr_sign_${cr.id}_${plat.id}_${state.calendar.dayIndex}')) {
      return SimResult.failure('Signing ${cr.name} requires ${SimMath.formatMoney(fee)}.');
    }
    cr.platformId = plat.id;
    cr.contractMonthlyFeeM = fee;
    cr.contractExpiresDay = state.calendar.dayIndex + durationMonths.clamp(3, 36) * 30;
    cr.loyalty = SimMath.round1(SimMath.clamp(cr.loyalty + 20.0, 0, 100));
    return SimResult.success(cr, 'Signed ${cr.name} to ${plat.name} (${SimMath.formatMoney(fee)}/mo).');
  }

  static SocialTrend recordTrendFromEvent(
    WorldState state, {
    required String topic,
    required String kind, // movie, series, game, talent, franchise, trailer
    required int entityId,
    required double sentiment,
    required double heat,
    int durationDays = 21,
  }) {
    final existing = state.v61.trends.where((t) => t.kind == kind && t.entityId == entityId).firstOrNull;
    if (existing != null) {
      existing.heat = SimMath.round1(SimMath.clamp(existing.heat * 0.5 + heat * 0.65, 0, 100));
      existing.sentiment = SimMath.round2(SimMath.clamp((existing.sentiment + sentiment) * 0.5, 0, 1));
      existing.expiresDay = state.calendar.dayIndex + durationDays;
      return existing;
    }
    final tr = SocialTrend(
      id: state.ids.next(),
      topic: topic,
      kind: kind,
      entityId: entityId,
      sentiment: SimMath.round2(SimMath.clamp(sentiment, 0, 1)),
      heat: SimMath.round1(SimMath.clamp(heat, 5, 100)),
      startedDay: state.calendar.dayIndex,
      expiresDay: state.calendar.dayIndex + durationDays,
    );
    state.v61.trends.insert(0, tr);
    if (state.v61.trends.length > maxActiveTrends) {
      state.v61.trends.removeRange(maxActiveTrends, state.v61.trends.length);
    }
    return tr;
  }

  /// Bounded organic awareness modifier from live trends (never guarantees gross).
  static double awarenessLiftForEntity(WorldState state, String kind, int entityId) {
    final today = state.calendar.dayIndex;
    var best = 0.0;
    for (final t in state.v61.trends) {
      if (t.expiresDay < today || t.kind != kind || t.entityId != entityId) continue;
      final signed = (t.sentiment - 0.45) * (t.heat / 100.0) * 0.22;
      if (signed.abs() > best.abs()) best = signed;
    }
    return SimMath.round4(SimMath.clamp(best, -0.14, 0.16));
  }

  static void tickMonthly(WorldState state) {
    ensureSeedCreators(state);
    final today = state.calendar.dayIndex;
    final monthKey = state.calendar.year * 12 + state.calendar.current.month;
    state.v61.trends.removeWhere((t) => t.expiresDay > 0 && today > t.expiresDay);

    final livePlats = state.empire.socialPlatforms.where((p) => p.isLive).toList()
      ..sort((a, b) => b.mauM.compareTo(a.mauM));

    for (final cr in state.v61.creators) {
      if (cr.platformId <= 0) continue;
      final plat = state.empire.socialById(cr.platformId);
      if (plat == null || !plat.isLive) {
        cr.platformId = 0;
        continue;
      }
      if (cr.contractExpiresDay > 0 && today <= cr.contractExpiresDay && cr.contractMonthlyFeeM > 0) {
        final comp = state.companyById(plat.ownerCompanyId);
        if (comp != null && comp.ledger.spend(TxCategory.socialCreatorPayouts, cr.contractMonthlyFeeM,
            idempotencyKey: 'cr_pay_${cr.id}_$monthKey')) {
          cr.loyalty = SimMath.round1(SimMath.clamp(cr.loyalty + 2.0, 0, 100));
        } else {
          cr.loyalty = SimMath.round1(SimMath.clamp(cr.loyalty - 12.0, 0, 100));
        }
      } else {
        // Out of contract: loyalty drifts with platform satisfaction.
        cr.loyalty = SimMath.round1(SimMath.clamp(cr.loyalty + (plat.satisfaction >= 60 ? 0.5 : -3.5), 0, 100));
        if (cr.loyalty < 30 && livePlats.isNotEmpty && livePlats.first.id != plat.id) {
          cr.platformId = livePlats.first.id;
          cr.loyalty = 52.0;
        }
      }
      cr.followersM = SimMath.round2(SimMath.clamp(cr.followersM * (1.0 + (plat.engagementMinutes - 20.0) * 0.0005), 0.05, 500.0));
    }

    // Generate organic trends strictly from REAL live/released titles.
    for (final m in state.movies.where((m) => m.inTheaters).take(3)) {
      final heat = SimMath.clamp(m.marketing.awareness * 70 + m.wordOfMouth * 25, 10, 96);
      recordTrendFromEvent(state, topic: m.title, kind: 'movie', entityId: m.id, sentiment: m.audienceScore / 100.0, heat: heat);
    }
    for (final g in state.empire.gameProjects.where((g) => g.stage.isLive).take(2)) {
      final heat = SimMath.clamp(g.hype * 0.6 + g.mauM * 6.0, 10, 94);
      recordTrendFromEvent(state, topic: g.title, kind: 'game', entityId: g.id, sentiment: (g.userScore > 0 ? g.userScore : g.qualityOverall) / 100.0, heat: heat);
    }
  }
}
