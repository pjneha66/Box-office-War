/// v61 Cinematic Universe Builder, Phases, Timelines & Crossover Rights.
library;

import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';

class UniverseSystem {
  UniverseSystem._();

  static CinematicUniverse? universeById(WorldState state, int id) {
    for (final u in state.v61.universes) {
      if (u.id == id) return u;
    }
    return null;
  }

  static SimResult<CinematicUniverse> createUniverse(
    WorldState state, {
    required String companyId,
    required String name,
    List<int> initialFranchiseIds = const [],
    List<String> locations = const [],
  }) {
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a universe name.');
    final u = CinematicUniverse(
      id: state.ids.next(),
      name: clean,
      ownerCompanyId: companyId,
      franchiseIds: initialFranchiseIds,
      locations: locations,
      visualSeed: state.ids.next() * 2246822519 & 0x7fffffff,
    );
    for (final fid in initialFranchiseIds) {
      final f = state.franchiseById(fid);
      if (f != null) f.isSharedUniverse = true;
    }
    state.v61.universes.insert(0, u);
    return SimResult.success(u, 'Created cinematic universe "$clean".');
  }

  static SimResult<CinematicUniverse> attachFranchise(
    WorldState state,
    int universeId,
    int franchiseId,
  ) {
    final u = universeById(state, universeId);
    final f = state.franchiseById(franchiseId);
    if (u == null || f == null) return const SimResult.failure('Universe or franchise not found.');
    if (f.ownerCompanyId != u.ownerCompanyId) {
      return const SimResult.failure('License franchise rights before adding to your universe.');
    }
    if (!u.franchiseIds.contains(franchiseId)) u.franchiseIds.add(franchiseId);
    f.isSharedUniverse = true;
    return SimResult.success(u, 'Linked "${f.name}" into "${u.name}".');
  }

  static SimResult<UniversePhase> planPhase(
    WorldState state,
    int universeId, {
    required String title,
    required double budgetTargetM,
    required int targetYear,
    int dependsOnPhase = 0,
  }) {
    final u = universeById(state, universeId);
    if (u == null) return const SimResult.failure('Universe not found.');
    final nextNum = u.phases.isEmpty ? 1 : u.phases.map((p) => p.phaseNumber).reduce((a, b) => a > b ? a : b) + 1;
    final ph = UniversePhase(
      phaseNumber: nextNum,
      title: title.trim().isEmpty ? 'Phase $nextNum' : title.trim(),
      budgetTargetM: SimMath.round2(SimMath.clamp(budgetTargetM, 10, 5000)),
      targetYear: targetYear.clamp(state.calendar.year, state.calendar.year + 30),
      dependsOnPhase: dependsOnPhase,
      status: dependsOnPhase == 0 ? 'active' : 'planned',
    );
    u.phases.add(ph);
    return SimResult.success(ph, 'Planned ${ph.title} for "${u.name}" ($targetYear).');
  }

  static SimResult<StoryEvent> recordStoryEvent(
    WorldState state,
    int universeId, {
    required String title,
    required String timelineTag, // main, prequel, alternate, reboot
    String mediaKind = 'movie',
    int mediaId = 0,
    double continuityImpact = 0.0,
  }) {
    final u = universeById(state, universeId);
    if (u == null) return const SimResult.failure('Universe not found.');
    final ev = StoryEvent(
      id: state.ids.next(),
      title: title.trim().isEmpty ? 'Canon Event' : title.trim(),
      timelineTag: timelineTag,
      mediaKind: mediaKind,
      mediaId: mediaId,
      continuityImpact: continuityImpact,
      dayIndex: state.calendar.dayIndex,
    );
    u.events.insert(0, ev);
    if (u.events.length > 80) u.events.removeRange(80, u.events.length);
    if (timelineTag == 'alternate' || timelineTag == 'reboot') {
      u.saturationFatigue = SimMath.round2(SimMath.clamp(u.saturationFatigue * 0.72, 0, 1.5));
      u.continuityScore = SimMath.round1(SimMath.clamp(u.continuityScore - 4.0 + continuityImpact, 10, 99));
    } else {
      u.continuityScore = SimMath.round1(SimMath.clamp(u.continuityScore + continuityImpact, 10, 99));
      u.saturationFatigue = SimMath.round2(SimMath.clamp(u.saturationFatigue + 0.06, 0, 1.5));
    }
    return SimResult.success(ev, 'Recorded "${ev.title}" in ${u.name} ($timelineTag).');
  }

  /// Validates that all characters/franchises used in a crossover are owned
  /// by the same corporate group before permitting crossover canon!
  static SimResult<bool> validateCrossoverRights(
    WorldState state, {
    required String companyId,
    required List<int> franchiseIds,
    List<int> characterIds = const [],
  }) {
    final comp = state.companyById(companyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final root = comp.parentCompanyId.isEmpty ? comp.id : comp.parentCompanyId;
    bool sameGroup(String ownerId) {
      final oc = state.companyById(ownerId);
      if (oc == null) return false;
      return (oc.parentCompanyId.isEmpty ? oc.id : oc.parentCompanyId) == root;
    }

    for (final fid in franchiseIds) {
      final f = state.franchiseById(fid);
      if (f == null || !sameGroup(f.ownerCompanyId)) {
        return SimResult.failure('Missing rights to franchise #$fid for crossover.');
      }
    }
    for (final cid in characterIds) {
      final ch = state.v61.characters.where((x) => x.id == cid).firstOrNull;
      if (ch == null || !sameGroup(ch.ownerCompanyId)) {
        return SimResult.failure('Missing rights to character #$cid for crossover.');
      }
    }
    return const SimResult.success(true, 'All crossover rights verified.');
  }

  static void tickYearly(WorldState state) {
    for (final u in state.v61.universes) {
      final weakCount = u.franchiseIds
          .map((fid) => state.franchiseById(fid))
          .where((f) => f != null && f.continuityScore < 60)
          .length;
      u.saturationFatigue = SimMath.round2(SimMath.clamp(u.saturationFatigue - 0.12, 0.0, 1.5));
      u.satisfactionScore = SimMath.round1(
        SimMath.clamp(u.continuityScore * 0.6 + 38.0 - u.saturationFatigue * 18.0 - weakCount * 5.0, 15, 98),
      );
      // Advance dependent phases whose predecessor is active/completed.
      for (final ph in u.phases) {
        if (ph.status == 'planned' && ph.targetYear <= state.calendar.year) {
          ph.status = 'active';
        }
        if (ph.status == 'active' && ph.plannedMovieIds.isNotEmpty) {
          final allDone = ph.plannedMovieIds.every((mid) {
            final m = state.movieById(mid);
            return m == null || m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled;
          });
          if (allDone) ph.status = 'completed';
        }
      }
    }
  }
}
