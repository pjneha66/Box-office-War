/// Real simulated Box Office & Streaming charts derived strictly from actual
/// movie ticket receipts and content viewership — zero fake random rankings.
library;

import '../models/enums.dart';
import '../models/events_awards.dart';
import '../models/rights.dart';
import '../models/world_state.dart';

class ChartsSystem {
  ChartsSystem._();

  static List<ChartEntry> boxOfficeTop10(WorldState state, {bool lifetime = false}) {
    final pool = lifetime
        ? state.movies.where((m) => m.worldwideGrossM > 0).toList()
        : state.movies.where((m) => m.inTheaters).toList();
    pool.sort((a, b) => lifetime
        ? b.worldwideGrossM.compareTo(a.worldwideGrossM)
        : (b.openingWeekendGrossM > 0 ? b.openingWeekendGrossM : b.worldwideGrossM)
            .compareTo(a.openingWeekendGrossM > 0 ? a.openingWeekendGrossM : a.worldwideGrossM));
    return [
      for (var i = 0; i < pool.length && i < 10; i++)
        ChartEntry(
          rank: i + 1,
          titleId: pool[i].id,
          title: pool[i].title,
          ownerName: state.companyById(pool[i].ownerCompanyId)?.name ?? 'Studio',
          metricValue: pool[i].worldwideGrossM,
          secondaryValue: pool[i].netProfitM,
          isPlayer: pool[i].ownerCompanyId == state.playerCompanyId,
          contentType: 'Movie',
        ),
    ];
  }

  /// Streaming Global Top 10 (movies / series / trending / completion / premiere / original / licensed).
  static List<ChartEntry> streamingChart(
    WorldState state, {
    required String chartType, // movies, series, trending, completion, premiere, original, licensed, most_watched
    String? territoryMarketId,
  }) {
    final pool = state.titles.where((t) {
      if (territoryMarketId != null && territoryMarketId.isNotEmpty) {
        if (!t.availableTerritories.contains('ALL') &&
            !t.availableTerritories.contains(territoryMarketId)) {
          return false;
        }
      }
      return switch (chartType) {
        'movies' => t.contentType == ContentType.movie,
        'series' => t.contentType == ContentType.webSeries || t.contentType == ContentType.tvShow,
        'original' => t.isOriginal,
        'licensed' => !t.isOriginal,
        _ => true,
      };
    }).toList();

    double metricOf(ContentTitle t) => switch (chartType) {
          'trending' => t.trendingScore,
          'completion' => t.completionRate * 100.0,
          'premiere' => t.everPremierePeakM,
          'licensed' => t.catalogValueM,
          'most_watched' => t.totalWatchHoursM,
          _ => t.weeklyViewsM > 0 ? t.weeklyViewsM : t.totalViewsM,
        };

    pool.sort((a, b) => metricOf(b).compareTo(metricOf(a)));
    return [
      for (var i = 0; i < pool.length && i < 10; i++)
        ChartEntry(
          rank: i + 1,
          titleId: pool[i].id,
          title: pool[i].title,
          ownerName: state.companyById(pool[i].ownerCompanyId)?.name ?? 'Company',
          metricValue: metricOf(pool[i]),
          secondaryValue: pool[i].completionRate * 100.0,
          isPlayer: pool[i].ownerCompanyId == state.playerCompanyId,
          contentType: pool[i].contentType.label,
        ),
    ];
  }

  /// Resets period counters cleanly at week/month/year boundaries.
  static void resetPeriod(WorldState state, {bool weekly = false, bool monthly = false, bool yearly = false}) {
    for (final t in state.titles) {
      if (weekly) t.weeklyViewsM = 0;
      if (monthly) t.monthlyViewsM = 0;
      if (yearly) t.yearlyViewsM = 0;
    }
  }
}
