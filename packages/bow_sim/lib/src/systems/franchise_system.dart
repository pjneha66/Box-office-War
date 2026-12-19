/// Franchise & Shared Cinematic Universe manager.
/// Tracks canon, continuity, fanbase growth, oversaturation fatigue, dormancy
/// recovery, sequels, prequels, spin-offs, reboots, and crossovers.
library;

import '../core/math_utils.dart';
import '../models/franchise.dart';
import '../models/movie.dart';
import '../models/world_state.dart';

class FranchiseSystem {
  FranchiseSystem._();

  static FranchiseEntity createFromHit(WorldState state, MovieEntity movie) {
    final f = FranchiseEntity(
      id: state.ids.next(),
      name: '${movie.title} Saga',
      ownerCompanyId: movie.ownerCompanyId,
      primaryGenreId: movie.genreId,
      fanbaseScore: SimMath.clamp(45 + movie.audienceScore * 0.35, 35, 92),
      continuityScore: 85,
      fatigue: 0.08,
      commercialValueM: SimMath.round2((movie.worldwideGrossM * 0.35).clamp(20, 900)),
      lastReleaseDay: state.calendar.dayIndex,
      entriesCount: 1,
      totalGrossM: movie.worldwideGrossM,
      canonContentIds: [movie.id],
    );
    movie.franchiseId = f.id;
    state.registerFranchise(f);
    return f;
  }

  static void recordEntry(WorldState state, MovieEntity movie) {
    if (movie.franchiseId <= 0) return;
    final f = state.franchiseById(movie.franchiseId);
    if (f == null) return;
    final daysSinceLast = state.calendar.dayIndex - f.lastReleaseDay;
    // Rapid releases cause oversaturation fatigue!
    if (f.entriesCount > 0 && daysSinceLast < 320) {
      f.fatigue = SimMath.clamp(f.fatigue + 0.24, 0, 1.5);
    } else {
      f.fatigue = SimMath.clamp(f.fatigue + 0.08, 0, 1.5);
    }
    f.entriesCount++;
    f.totalGrossM = SimMath.round2(f.totalGrossM + movie.worldwideGrossM);
    f.lastReleaseDay = state.calendar.dayIndex;
    if (!f.canonContentIds.contains(movie.id)) {
      f.canonContentIds.add(movie.id);
    }
    if (movie.qualityOverall >= 72) {
      f.fanbaseScore = SimMath.clamp(f.fanbaseScore + 5.5, 0, 100);
      f.continuityScore = SimMath.clamp(f.continuityScore + 2.5, 0, 100);
    } else if (movie.qualityOverall < 50) {
      f.fanbaseScore = SimMath.clamp(f.fanbaseScore - 6.0, 0, 100);
      f.continuityScore = SimMath.clamp(f.continuityScore - 5.0, 0, 100);
    }
  }

  /// Annual dormancy recovery & commercial valuation update.
  static void tickYearly(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final f in state.franchises) {
      final dormantYears = (today - f.lastReleaseDay) / 365.0;
      if (dormantYears >= 1.0) {
        // Resting a franchise heals fatigue and slowly primes nostalgia!
        f.fatigue = SimMath.clamp(f.fatigue - 0.16 * dormantYears.clamp(1.0, 2.5), 0.0, 1.5);
        if (dormantYears >= 3.0) {
          f.fanbaseScore = SimMath.clamp(f.fanbaseScore + 2.5, 0, 100);
        }
      }
      f.commercialValueM = SimMath.round2(
        SimMath.clamp(
          f.fanbaseScore * 3.8 * f.boxOfficeMultiplier + f.totalGrossM * 0.12,
          10,
          4500,
        ),
      );
    }
  }
}
