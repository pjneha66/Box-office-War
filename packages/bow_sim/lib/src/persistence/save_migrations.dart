/// Explicit save migration pathway from BOTH legacy editions into v50:
///   1. Native v49.0.0 Dart save (`"v": 1`, flat studio fields)
///   2. Web v48.4.0 JS save (`"v": 1..15`, nested `studio: { ... }`)
///
/// Re-indexes colliding IDs, sanitizes NaN/Inf values, converts owned
/// `streamer` upgrades/objects into a real v50 `OttPlatform`, and returns a
/// transparent [MigrationReport] documenting what migrated and what did not.
library;

import '../core/math_utils.dart';
import '../models/content_lifecycle_models.dart';
import '../models/enums.dart';
import '../models/franchise.dart';
import '../models/movie.dart';
import '../models/ott.dart';
import '../models/rights.dart';
import '../models/series.dart';
import '../models/world_state.dart';
import '../systems/world_factory.dart';
import 'save_schema.dart';
import 'save_validator.dart';

class MigrationReport {
  MigrationReport({
    required this.sourceEdition,
    required this.sourceVersion,
    required this.state,
    required this.notes,
  });

  final String sourceEdition;
  final int sourceVersion;
  final WorldState state;
  final List<String> notes;
}

class SaveMigrations {
  SaveMigrations._();

  static double _d(dynamic v, [double fallback = 0.0]) {
    if (v is num && v.isFinite) return v.toDouble();
    if (v is String) {
      final parsed = double.tryParse(v);
      if (parsed != null && parsed.isFinite) return parsed;
    }
    return fallback;
  }

  static int _i(dynamic v, [int fallback = 0]) =>
      v is num && v.isFinite ? v.toInt() : fallback;

  static String _s(dynamic v, [String fallback = '']) =>
      v is String ? v : fallback;

  static MigrationReport loadOrMigrate(String rawInput) {
    final env = SaveEnvelope.decodeRaw(rawInput);
    final data = env.data;

    // Already v50, v51, or v52 (v51.1)
    if (env.version >= 50 && data.containsKey('comps')) {
      final state = WorldState.fromJson(data);
      final notes = <String>[];
      if (!env.checksumOk) {
        notes.add('Checksum mismatch detected; please verify latest backup.');
      }
      if (env.version <= 51) {
        notes.addAll(_migrateLegacySlotsToV52(state));
        final errs = SaveValidator.validate(state).where((i) => i.severity == 'error').length;
        notes.add('Upgraded v${env.version} save cleanly to v52.1 (schema ${WorldState.currentSchemaVersion}, $errs error(s)).');
      } else if (env.version == 52) {
        notes.add('Upgraded v51.1 save cleanly to v52.1 (cohorts, rival profiles, artwork seeds & talent contracts initialized).');
      } else if (env.version == 53) {
        notes.add('Upgraded v52.0 save cleanly to v52.1 (additive artwork, cohort & contract fields defaulted).');
      } else if (env.version < 60) {
        notes.add('Upgraded v${env.version} save cleanly to v61 (schema ${WorldState.currentSchemaVersion}): '
            'assistants default OFF, entertainment-empire and v61 intelligent-empire state initialized without new permissions.');
      } else if (env.version == 60) {
        notes.add('Upgraded v60 save cleanly to v62 (schema ${WorldState.currentSchemaVersion}): '
            'existing assistants preserved; no new autonomous permissions auto-enabled.');
      } else if (env.version == 61) {
        notes.add('Upgraded v61 save cleanly to v70 (schema ${WorldState.currentSchemaVersion}): '
            'existing assistants and budgets preserved; granular permissions initialized without auto-enabling new authority.');
      } else if (env.version < 70) {
        notes.add('Upgraded v${env.version} save cleanly to v70 (schema ${WorldState.currentSchemaVersion}): '
            'streaming empire accounting, 8-segment subscriber economy, sponsorships & leaderboard initialized with zero auto-enabled permissions.');
      } else {
        notes.add('Loaded native v70 save cleanly.');
      }
      return MigrationReport(
        sourceEdition: env.version >= 70
            ? 'v70'
            : (env.version >= 62
                ? 'v62'
                : (env.version == 61
                    ? 'v61'
                    : (env.version == 60
                        ? 'v60'
                        : (env.version >= 54
                            ? 'v52.1'
                            : (env.version == 53 ? 'v52' : (env.version == 52 ? 'v51.1' : (env.version == 51 ? 'v51' : 'v50'))))))),
        sourceVersion: env.version,
        state: state,
        notes: notes,
      );
    }

    // Detect Web v48.4.0 JS save (has nested `studio` map)
    if (data['studio'] is Map) {
      return _migrateWebV48(env.version, data);
    }

    // Detect Native v49.0.0 Dart save (has `studioName` & `week`)
    if (data.containsKey('studioName') && data.containsKey('week')) {
      return _migrateNativeV49(env.version, data);
    }

    throw FormatException('Unrecognized save schema (version=${env.version}).');
  }

  static MigrationReport _migrateNativeV49(int version, Map<String, dynamic> d) {
    final notes = <String>[];
    final studioName = _s(d['studioName'], 'Migrated Studio');
    final cash = SimMath.clamp(_d(d['cash'], 100), -5000, 50000);
    final debt = SimMath.clamp(_d(d['debt'], 0), 0, 50000);
    final rep = SimMath.clamp(_d(d['rep'], 35), 5, 100);
    final overhead = SimMath.clamp(_d(d['overhead'], 0.9), 0.2, 20);
    final week = _i(d['week'], 1).clamp(1, 5000);
    final seed = _s(d['seed'], 'MIGRATED49');
    final diff = DifficultyLevel.fromId(_s(d['difficulty'], 'normal'));
    final sandbox = d['sandbox'] == true;

    final assetsRaw = d['assets'] is Map ? d['assets'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final streamerLvl = _i(assetsRaw['streamer'], 0);
    final hasOtt = streamerLvl > 0;

    final world = WorldFactory.createWorld(
      companyName: studioName,
      origin: sandbox
          ? CareerOrigin.sandbox
          : (hasOtt ? CareerOrigin.conglomerate : CareerOrigin.establishedStudio),
      difficulty: diff,
      startYear: 2025,
      primaryMarketId: 'us_ca',
      seed: seed,
      customCashM: cash,
      customDebtM: debt,
      customRep: rep,
    );
    world.playerCompany.weeklyOverheadM = overhead;
    while (world.calendar.dayIndex < week * 7) {
      world.calendar.advanceOneDay();
    }
    world.sandboxMode = sandbox;

    // Migrate released films
    final filmsRaw = d['films'] is List ? d['films'] as List<dynamic> : const <dynamic>[];
    var filmCount = 0;
    for (final raw in filmsRaw.whereType<Map<dynamic, dynamic>>()) {
      final f = raw.map((k, v) => MapEntry(k.toString(), v));
      final id = world.ids.next();
      final m = MovieEntity(
        id: id,
        ownerCompanyId: world.playerCompanyId,
        title: _s(f['title'], 'Legacy Film'),
        genreId: _s(f['genre'], 'drama'),
        scale: MovieScale.fromId(_s(f['scale'], 'mid')),
        phase: ProductionPhase.released,
        budgetM: SimMath.clamp(_d(f['budget'], 20), 0.5, 400),
        budgetBaselineM: SimMath.clamp(_d(f['budget'], 20), 0.5, 400),
        spentM: SimMath.clamp(_d(f['budget'], 20), 0, 500),
        qualityOverall: SimMath.clamp(_d(f['quality'], 60), 5, 99),
        criticScore: SimMath.clamp(_d(f['critic'], 60), 5, 99),
        audienceScore: SimMath.clamp(_d(f['audience'], 60), 5, 99),
        domesticGrossM: SimMath.clamp(_d(f['dom'], 0), 0, 5000),
        intlGrossM: SimMath.clamp(_d(f['intl'], 0), 0, 8000),
        studioRentalsTotalM: SimMath.clamp(_d(f['studioRev'], 0), 0, 5000),
        openingWeekendGrossM: SimMath.clamp(_d(f['opening'], 0), 0, 600),
        inTheaters: false,
        releaseYear: 2025 + ((_i(f['releaseWeek'], 1) - 1) ~/ 52),
      );
      m.marketing.spendM = SimMath.clamp(_d(f['marketing'], 0), 0, 300);
      world.registerMovie(m);
      world.registerTitle(ContentTitle(
        id: world.ids.next(),
        title: m.title,
        contentType: ContentType.movie,
        ownerCompanyId: world.playerCompanyId,
        productionCompanyId: world.playerCompanyId,
        releaseDay: 1,
        genreId: m.genreId,
        language: 'English',
        availableTerritories: const ['ALL'],
        quality: m.qualityOverall,
        audienceDemand: (m.audienceScore * 0.7).clamp(10, 95),
        catalogValueM: SimMath.round2((m.worldwideGrossM * 0.08).clamp(1.0, 120.0)),
        sourceMovieId: m.id,
      ));
      filmCount++;
    }

    // Convert v49 legacy `streamer` passive upgrade into a real v50 OTT platform.
    if (hasOtt && world.playerPrimaryPlatform == null) {
      final initSubs = SimMath.clamp(streamerLvl * 3.5, 1.5, 40.0);
      world.registerPlatform(WorldFactory.buildDefaultPlatform(
        id: world.ids.next(),
        ownerCompanyId: world.playerCompanyId,
        name: '$studioName+',
        brandIdentity: 'mass_market',
        primaryMarketId: 'us_ca',
        initialPaidSubsM: initSubs,
        launchedDay: world.calendar.dayIndex,
      ));
      notes.add('Converted v49 streamer asset (lvl $streamerLvl) into live "$studioName+" OTT platform with ${initSubs.toStringAsFixed(1)}M subscribers.');
    }

    // Migrate franchises
    final franRaw = d['franchises'] is List ? d['franchises'] as List<dynamic> : const <dynamic>[];
    for (final raw in franRaw.whereType<Map<dynamic, dynamic>>()) {
      final f = raw.map((k, v) => MapEntry(k.toString(), v));
      world.registerFranchise(FranchiseEntity(
        id: world.ids.next(),
        name: _s(f['name'], 'Legacy Franchise'),
        ownerCompanyId: world.playerCompanyId,
        primaryGenreId: _s(f['genre'], 'action'),
        entriesCount: _i(f['entries'], 1),
        fatigue: SimMath.clamp(_d(f['fatigue'], 0), 0, 1.2),
        totalGrossM: SimMath.clamp(_d(f['bestGross'], 0), 0, 5000),
      ));
    }

    notes.add('Migrated native v49.0.0 save: $filmCount films, ${world.franchises.length} franchises, cash \$${cash.toStringAsFixed(1)}M, debt \$${debt.toStringAsFixed(1)}M.');
    notes.add('Legacy game-studio minigame items are re-initialized inside Company → Expansions.');
    return MigrationReport(
      sourceEdition: 'native-v49',
      sourceVersion: version,
      state: world,
      notes: notes,
    );
  }

  static MigrationReport _migrateWebV48(int version, Map<String, dynamic> d) {
    final notes = <String>[];
    final st = (d['studio'] as Map<dynamic, dynamic>)
        .map((k, v) => MapEntry(k.toString(), v));
    final studioName = _s(st['name'], 'Legacy Web Studio');
    final cash = SimMath.clamp(_d(st['cash'], 100), -5000, 50000);
    final debt = SimMath.clamp(_d(st['debt'], 0), 0, 50000);
    final rep = SimMath.clamp(_d(st['rep'], 35), 5, 100);
    final overhead = SimMath.clamp(_d(st['overhead'], 0.9), 0.2, 25);
    final week = _i(d['week'], 1).clamp(1, 5000);
    final seed = _s(d['seed'], 'WEB484');
    final diff = DifficultyLevel.fromId(_s(d['difficulty'], 'normal'));
    final sandbox = d['sandbox'] == true;
    final streamerObj = d['streamer'] is Map
        ? (d['streamer'] as Map<dynamic, dynamic>).map((k, v) => MapEntry(k.toString(), v))
        : null;
    final hasOtt = streamerObj != null;

    final world = WorldFactory.createWorld(
      companyName: studioName,
      origin: sandbox
          ? CareerOrigin.sandbox
          : (hasOtt ? CareerOrigin.conglomerate : CareerOrigin.establishedStudio),
      difficulty: diff,
      startYear: 2025,
      primaryMarketId: 'us_ca',
      seed: seed,
      customCashM: cash,
      customDebtM: debt,
      customRep: rep,
    );
    world.playerCompany.weeklyOverheadM = overhead;
    while (world.calendar.dayIndex < week * 7) {
      world.calendar.advanceOneDay();
    }
    world.sandboxMode = sandbox;

    // Migrate films (re-indexing IDs to eliminate legacy nid() collisions)
    final filmsRaw = d['films'] is List ? d['films'] as List<dynamic> : const <dynamic>[];
    var filmCount = 0;
    for (final raw in filmsRaw.whereType<Map<dynamic, dynamic>>()) {
      final f = raw.map((k, v) => MapEntry(k.toString(), v));
      final q = f['quality'] is Map
          ? _d((f['quality'] as Map)['overall'], 60)
          : _d(f['quality'], 60);
      final cr = f['quality'] is Map ? _d((f['quality'] as Map)['critic'], q) : q;
      final au = f['quality'] is Map ? _d((f['quality'] as Map)['audience'], q) : q;
      final m = MovieEntity(
        id: world.ids.next(),
        ownerCompanyId: world.playerCompanyId,
        title: _s(f['title'], 'Legacy Film'),
        genreId: _s(f['genre'], 'drama'),
        scale: MovieScale.fromId(_s(f['scale'], 'mid')),
        phase: ProductionPhase.released,
        budgetM: SimMath.clamp(_d(f['budget'], 20), 0.5, 400),
        budgetBaselineM: SimMath.clamp(_d(f['budget'], 20), 0.5, 400),
        spentM: SimMath.clamp(_d(f['budget'], 20), 0, 500),
        qualityOverall: SimMath.clamp(q, 5, 99),
        criticScore: SimMath.clamp(cr, 5, 99),
        audienceScore: SimMath.clamp(au, 5, 99),
        domesticGrossM: SimMath.clamp(_d(f['dom'], 0), 0, 5000),
        intlGrossM: SimMath.clamp(_d(f['intl'], 0), 0, 8000),
        studioRentalsTotalM: SimMath.clamp(_d(f['studioRev'], 0), 0, 5000),
        inTheaters: false,
      );
      world.registerMovie(m);
      world.registerTitle(ContentTitle(
        id: world.ids.next(),
        title: m.title,
        contentType: ContentType.movie,
        ownerCompanyId: world.playerCompanyId,
        productionCompanyId: world.playerCompanyId,
        releaseDay: 1,
        genreId: m.genreId,
        language: 'English',
        availableTerritories: const ['ALL'],
        quality: m.qualityOverall,
        audienceDemand: (m.audienceScore * 0.7).clamp(10, 95),
        catalogValueM: SimMath.round2((m.worldwideGrossM * 0.08).clamp(1.0, 120.0)),
        sourceMovieId: m.id,
      ));
      filmCount++;
    }

    // Migrate web streamer state if owned
    if (streamerObj != null) {
      final subs = SimMath.clamp(_d(streamerObj['subs'], 4.5), 0.2, 200.0);
      final name = _s(streamerObj['name'], '$studioName+');
      if (world.playerPrimaryPlatform != null) {
        final p = world.playerPrimaryPlatform!;
        p.name = name;
        // Clear seeded territory counts first so subs are not double-counted!
        for (final ts in p.territories.values) {
          ts.paidSubscribersM = 0.0;
          ts.freeUsersM = 0.0;
        }
        p.territories['us_ca'] = OttTerritoryState(
          marketId: 'us_ca',
          launched: true,
          paidSubscribersM: subs,
          priceIndex: 1.0,
          localizationScore: 0.9,
          marketingBudgetMonthlyM: 3.0,
        );
      } else {
        world.registerPlatform(WorldFactory.buildDefaultPlatform(
          id: world.ids.next(),
          ownerCompanyId: world.playerCompanyId,
          name: name,
          brandIdentity: 'mass_market',
          primaryMarketId: 'us_ca',
          initialPaidSubsM: subs,
          launchedDay: world.calendar.dayIndex,
        ));
      }
      notes.add('Migrated web v48.4 streamer "$name" with ${subs.toStringAsFixed(1)}M subscribers.');
    }

    // Migrate series
    final serRaw = d['series'] is List ? d['series'] as List<dynamic> : const <dynamic>[];
    var serCount = 0;
    for (final raw in serRaw.whereType<Map<dynamic, dynamic>>()) {
      final s = raw.map((k, v) => MapEntry(k.toString(), v));
      final eps = _i(s['eps'], 8).clamp(2, 24);
      world.registerSeries(SeriesEntity(
        id: world.ids.next(),
        ownerCompanyId: world.playerCompanyId,
        title: _s(s['title'], 'Migrated Series'),
        genreId: _s(s['genre'], 'drama'),
        format: SeriesFormat.multiSeason,
        status: 'ended',
        seasons: [
          SeasonRecord(
            seasonNumber: 1,
            episodeCount: eps,
            totalBudgetM: SimMath.clamp(_d(s['epCost'], 3.0) * eps, 2, 250),
            writersRoomSkill: SimMath.clamp(_d(s['quality'], 65), 25, 95),
            showrunnerId: 0,
            releaseStrategy: SeriesReleaseStrategy.weekly,
            phase: ProductionPhase.released,
            productionDaysLeft: 0,
            quality: SimMath.clamp(_d(s['quality'], 65), 25, 95),
          ),
        ],
      ));
      serCount++;
    }

    notes.add('Imported web v48.4 save (v$version): $filmCount films, $serCount series, re-indexed IDs, sanitized NaN/Inf.');
    notes.add('Legacy JS extensions (2D Studio Lot canvas layout, Stage Division, mini-games) require fresh setup inside v50.');
    return MigrationReport(
      sourceEdition: 'web-v48.4',
      sourceVersion: version,
      state: world,
      notes: notes,
    );
  }

  /// Explicit v51.0.0 -> v51.1.0 migration (§18):
  /// - Preserves already-released legacy programming slots with ZERO re-granted subscribers.
  /// - Converts unfinished legacy slots into clearly identified pending projects.
  /// - Preserves previously paid costs inside `state.legacyCreditsM` (never double-charged).
  static List<String> _migrateLegacySlotsToV52(WorldState state) {
    final notes = <String>[];
    var releasedArchived = 0;
    var pendingConverted = 0;
    var creditTotal = 0.0;

    // Mark already-released existing titles delivered & premiered so they don't double-fire
    for (final t in state.titles) {
      t.isDelivered = true;
      if (t.releaseDay <= state.calendar.dayIndex) {
        t.premiereExecuted = true;
      }
    }

    for (final s in state.programmingSlots) {
      if (s.contentId > 0 || s.productionId > 0 || s.isLegacyPending) continue;
      if (s.launched) {
        s.deliveryStatus = DeliveryStatus.delivered;
        s.premiereStatus = PremiereStatus.premiered;
        if (s.actualPremiereDay <= 0) s.actualPremiereDay = s.scheduledDay;
        releasedArchived++;
      } else {
        s.isLegacyPending = true;
        s.deliveryStatus = DeliveryStatus.pending;
        s.premiereStatus = PremiereStatus.tentative;
        if (s.costM > 0 && s.legacyPaidCreditM <= 0) {
          s.legacyPaidCreditM = s.costM;
          creditTotal += s.costM;
        }
        s.failureReason =
            'Migrated from v51.0.0: attach a real movie, series, commission, or license to premiere.';
        pendingConverted++;
      }
    }

    if (creditTotal > 0) {
      state.legacyCreditsM = SimMath.round2(state.legacyCreditsM + creditTotal);
    }
    if (releasedArchived > 0 || pendingConverted > 0) {
      notes.add(
        'Migrated programming calendar: $releasedArchived released slot(s) archived (no re-granted subs), $pendingConverted unfinished slot(s) flagged pending (${SimMath.formatMoney(creditTotal)} credit preserved).',
      );
    }
    return notes;
  }
}
