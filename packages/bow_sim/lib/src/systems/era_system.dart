/// v60 technological-era gating.
///
/// A business line can only be opened once the simulated world has reached its
/// technology era. Sandbox careers (and the explicit `unlockAll` flag) bypass
/// the gate. Eras advance automatically with the game calendar, and can be
/// fast-forwarded by the player through `unlockNextEra`.
library;

import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/world_state.dart';

class EraSystem {
  EraSystem._();

  /// Current technology era of the simulated world.
  static TechEra currentEra(WorldState state) {
    if (state.empire.sandboxUnlockAll || state.sandboxMode) {
      return TechEra.advancedEntertainment;
    }
    final year = state.calendar.year;
    final unlockedYear = state.empire.eraUnlockedYear;
    final effectiveYear = year > unlockedYear ? year : unlockedYear;
    return TechEra.eraForYear(effectiveYear);
  }

  static bool isAvailable(WorldState state, BusinessLine line) {
    if (state.empire.sandboxUnlockAll || state.sandboxMode) return true;
    return currentEra(state).year >= line.minEra.year;
  }

  static List<BusinessLine> availableLines(WorldState state) =>
      BusinessLine.values.where((l) => isAvailable(state, l)).toList();

  static List<BusinessLine> lockedLines(WorldState state) =>
      BusinessLine.values.where((l) => !isAvailable(state, l)).toList();

  /// Sandbox / scenario unlock: raises the world to [era] immediately.
  static SimResult<TechEra> unlockEra(WorldState state, TechEra era) {
    if (era.year < currentEra(state).year) {
      return const SimResult.failure('That era has already passed.');
    }
    state.empire.eraUnlockedYear = era.year;
    state.emitNews(
      category: NewsCategory.streamingMilestone,
      headline: 'Industry enters the ${era.label} era',
      detail: 'New business models are now available: '
          '${BusinessLine.values.where((l) => l.minEra == era).map((l) => l.label).join(', ')}.',
      sourceEntityType: 'company',
      sourceEntityId: state.playerCompanyId,
      priority: 'important',
    );
    return SimResult.success(era, '${era.label} unlocked.');
  }

  /// Next locked era for UI countdowns.
  static TechEra? nextEra(WorldState state) {
    final cur = currentEra(state);
    for (final e in TechEra.values) {
      if (e.year > cur.year) return e;
    }
    return null;
  }

  static int? yearsUntilNextEra(WorldState state) {
    final n = nextEra(state);
    if (n == null) return null;
    return SimMath.clampInt(n.year - state.calendar.year, 0, 999);
  }
}
