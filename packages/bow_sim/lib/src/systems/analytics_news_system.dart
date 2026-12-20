/// v61 Historical Analytics Snapshots, Interactive Trade News Network &
/// Smart Multi-Division Rival Empire Moves.
library;

import '../core/math_utils.dart';
import '../models/empire_models.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';
import 'era_system.dart';
import 'game_studio_system.dart';
import 'rules_finance.dart';

class AnalyticsNewsSystem {
  AnalyticsNewsSystem._();

  static const int maxSnapshots = 120; // 10 years monthly, bounded
  static const int maxArticles = 60;

  static void emitArticle(
    WorldState state, {
    required String section,
    required String headline,
    required String body,
    String entityType = '',
    String entityId = '',
    bool isRumor = false,
  }) {
    final dup = state.v61.articles.any((a) => a.headline == headline && (state.calendar.dayIndex - a.day) < 30);
    if (dup) return;
    state.v61.articles.insert(
      0,
      IndustryArticle(
        id: state.ids.next(),
        day: state.calendar.dayIndex,
        section: section,
        headline: headline,
        body: body,
        entityType: entityType,
        entityId: entityId,
        isRumor: isRumor,
      ),
    );
    if (state.v61.articles.length > maxArticles) {
      state.v61.articles.removeRange(maxArticles, state.v61.articles.length);
    }
  }

  /// Records a true historical snapshot (never reconstructed retroactively).
  static AnalyticsSnapshot recordMonthlySnapshot(WorldState state) {
    final pc = state.playerCompany;
    final wwBo = state.companies.fold(0.0, (s, c) => s + c.ytdBoxOfficeM);
    final ottPlats = state.platformsOwnedBy(pc.id);
    final ottSubs = ottPlats.fold(0.0, (s, p) => s + p.totalPaidSubscribersM);
    final ottWatch = ottPlats.fold(0.0, (s, p) => s + p.lastDailyWatchHoursM * 30.0);
    final gameRev = state.empire.gameProjects
        .where((g) => g.ownerCompanyId == pc.id)
        .fold(0.0, (s, g) => s + g.revenueThisMonthM);
    final gameMau = state.empire.gameProjects
        .where((g) => g.ownerCompanyId == pc.id && g.stage.isLive)
        .fold(0.0, (s, g) => s + g.mauM);
    final socMau = state.empire.socialPlatforms
        .where((p) => p.ownerCompanyId == pc.id && p.isLive)
        .fold(0.0, (s, p) => s + p.mauM);
    final myBookings = state.v61.cinemaBookings.where((b) => b.active).toList();
    final avgOcc = myBookings.isEmpty
        ? 0.0
        : myBookings.fold(0.0, (s, b) => s + (b.grossM > 0 ? 0.32 : 0.12)) / myBookings.length;
    final val = FinanceRules.companyValuationM(company: pc, ownedPlatforms: ottPlats);
    final franProfit = state.franchises
        .where((f) => f.ownerCompanyId == pc.id)
        .fold(0.0, (s, f) => s + f.totalGrossM * 0.25);
    final evals = state.v61.evaluations.take(8).toList();
    final astEff = evals.isEmpty
        ? 0.0
        : evals.fold(0.0, (s, e) => s + e.score) / evals.length;

    final snap = AnalyticsSnapshot(
      day: state.calendar.dayIndex,
      periodLabel: '${state.calendar.current.monthName.substring(0, 3)} ${state.calendar.year}',
      worldwideBoM: SimMath.round2(wwBo),
      playerBoShare: wwBo > 0.1 ? SimMath.round4(pc.ytdBoxOfficeM / wwBo) : 0.0,
      ottSubsM: SimMath.round2(ottSubs),
      ottWatchHoursM: SimMath.round2(ottWatch),
      gameRevenueM: SimMath.round2(gameRev),
      gameActivePlayersM: SimMath.round2(gameMau),
      socialMauM: SimMath.round2(socMau),
      cinemaOccupancy: SimMath.round4(SimMath.clamp(avgOcc, 0, 1)),
      groupValuationM: SimMath.round2(val),
      franchiseProfitM: SimMath.round2(franProfit),
      assistantEffectiveness: SimMath.round1(astEff),
    );
    state.v61.analyticsHistory.add(snap);
    if (state.v61.analyticsHistory.length > maxSnapshots) {
      state.v61.analyticsHistory.removeAt(0);
    }

    // Generate authentic interactive trade news from real milestones.
    final topMovie = state.movies.where((m) => m.inTheaters).toList()
      ..sort((a, b) => b.worldwideGrossM.compareTo(a.worldwideGrossM));
    if (topMovie.isNotEmpty) {
      final tm = topMovie.first;
      emitArticle(
        state,
        section: 'box_office',
        headline: '"${tm.title}" leads global box office at ${SimMath.formatMoney(tm.worldwideGrossM)}',
        body: 'Studio gross updates across ${tm.marketRuns.length} active territories.',
        entityType: 'movie',
        entityId: '${tm.id}',
      );
    }
    if (state.v61.trends.isNotEmpty) {
      final tr = state.v61.trends.first;
      emitArticle(
        state,
        section: 'social',
        headline: 'Social surge: "${tr.topic}" hits ${tr.heat.round()}/100 trend heat',
        body: 'Organic audience buzz at ${(tr.sentiment * 100).round()}% positive sentiment.',
        entityType: tr.kind,
        entityId: '${tr.entityId}',
      );
    }
    if (state.movies.isNotEmpty && state.rng.nextDouble() < 0.25) {
      final cand = state.movies.first;
      emitArticle(
        state,
        section: 'rumors',
        headline: 'Rumor: Sequel talks reportedly circling "${cand.title}"',
        body: 'Unconfirmed industry chatter — studio has made no formal announcement.',
        entityType: 'movie',
        entityId: '${cand.id}',
        isRumor: true,
      );
    }
    return snap;
  }

  /// Smart multi-division rival empires obeying the exact same cash & era rules!
  static void tickMonthlyRivalMoves(WorldState state) {
    if (!EraSystem.isAvailable(state, BusinessLine.gameStudio)) return;
    for (final rival in state.companies) {
      if (rival.isPlayer || !rival.isActive || rival.parentCompanyId.isNotEmpty) continue;
      if (rival.cashM < 180.0 || rival.weeksInDistress > 0) continue;
      final ownedStudios = state.empire.gameStudios.where((s) => s.ownerCompanyId == rival.id).toList();
      if (ownedStudios.isEmpty && state.rng.nextDouble() < 0.04) {
        final gs = GameStudioSystem.foundStudio(
          state,
          companyId: rival.id,
          name: '${rival.name} Games',
          tier: GameStudioTier.indie,
        );
        if (gs.ok) {
          emitArticle(
            state,
            section: 'games',
            headline: '${rival.name} launches "${gs.value!.name}" division',
            body: 'Rival enters video game production using standard capital requirements.',
            entityType: 'company',
            entityId: rival.id,
          );
        }
      }
    }
  }
}
