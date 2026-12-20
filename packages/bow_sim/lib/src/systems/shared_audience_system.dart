/// v61 Shared Cross-Division Audience Competition System.
///
/// Models finite regional entertainment time and disposable income across
/// movies, OTT streaming, video games, social platforms, and cinema using
/// aggregated market cohorts — zero double-counted attention or revenue.
library;

import '../core/math_utils.dart';
import '../data/markets_data.dart';
import '../models/world_state.dart';

class SharedAudienceSystem {
  SharedAudienceSystem._();

  /// Total monthly entertainment attention hours (millions) available in a market.
  static double monthlyPoolHoursM(String marketId) {
    final m = MarketsData.byId(marketId);
    // Average ~32h/mo of discretionary screen/entertainment attention per household.
    return SimMath.round2(m.householdsMillions * 32.0);
  }

  /// Cross-division attention load factor (0.72..1.0) representing competition
  /// from major live video games and high-engagement social platforms.
  static double theatricalAndOttHeadroom(WorldState state, String marketId) {
    final pool = monthlyPoolHoursM(marketId);
    if (pool <= 0.1) return 1.0;

    // Live games consume real hours proportional to MAU.
    final gameMauTotal = state.empire.gameProjects
        .where((g) => g.stage.isLive && !g.cancelled)
        .fold(0.0, (s, g) => s + g.mauM);
    final marketShare = MarketsData.byId(marketId).householdsMillions / 900.0;
    final gameHoursM = gameMauTotal * marketShare.clamp(0.02, 0.45) * 14.0;

    // Social platforms live in this market consume daily minutes.
    var socialHoursM = 0.0;
    for (final p in state.empire.socialPlatforms) {
      if (!p.isLive || !p.markets.contains(marketId)) continue;
      final split = p.markets.isEmpty ? 1.0 : p.markets.length.toDouble();
      socialHoursM += (p.dauM / split) * (p.engagementMinutes / 60.0) * 30.0 * 0.25;
    }

    final totalDigital = gameHoursM + socialHoursM;
    state.v61.sharedAttentionUsedByMarket[marketId] = SimMath.round2(totalDigital);
    final pressure = SimMath.clamp(totalDigital / pool, 0.0, 0.28);
    return SimMath.round4(1.0 - pressure);
  }

  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;
    if (today - state.v61.lastAttentionShareDay < 7) return;
    state.v61.lastAttentionShareDay = today;
    for (final m in MarketsData.markets) {
      theatricalAndOttHeadroom(state, m.id);
    }
  }
}
