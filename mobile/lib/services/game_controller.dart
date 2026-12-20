/// Reactive Flutter controller wrapping the pure Dart `bow_sim` engine.
/// Owns lifecycle, autosave, slots, migrations, auto-play, Isolate fast-forward,
/// multi-platform OTT selection, and Kotlin native edge cues.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/foundation.dart';
import '../services/game_io.dart';
import '../ui/visuals/artwork_engine.dart';

class GameController extends ChangeNotifier {
  WorldState? state;
  WorldSimulation? sim;
  SaveRepository? repo;

  bool ready = false;
  bool autoPlay = false;
  bool advancing = false;
  int careerEpoch = 0;
  int activeOttPlatformId = 0;
  int focusMovieId = 0;
  bool pendingWizardDirectOtt = false;
  String pendingWizardGenre = '';
  String lastMigrationNotice = '';
  Map<String, dynamic> vaultHealth = const {};
  List<SlotSummary> slots = const [];
  final ValueNotifier<String?> shortcut = ValueNotifier<String?>(null);
  Timer? _autoTimer;

  bool get hasGame => state != null && sim != null;
  bool get isDarkTheme => (state?.themeMode ?? 'dark') != 'light';
  bool get reducedMotion => state?.reducedMotion ?? false;
  bool get batterySaver => state?.batterySaver ?? false;
  String get artworkQuality => state?.artworkQuality ?? 'standard';
  Map<String, dynamic> deviceInfo = const {};

  OttPlatform? get activeOttPlatform {
    final w = state;
    if (w == null) return null;
    final owned = w.platformsOwnedBy(w.playerCompanyId);
    if (owned.isEmpty) return null;
    for (final p in owned) {
      if (p.id == activeOttPlatformId) return p;
    }
    return owned.first;
  }

  void selectOttPlatform(int platformId) {
    activeOttPlatformId = platformId;
    notifyListeners();
  }

  void dismissMigrationNotice() {
    if (lastMigrationNotice.isEmpty) return;
    lastMigrationNotice = '';
    notifyListeners();
  }

  void setFocusMovie(int movieId) {
    focusMovieId = movieId;
    notifyListeners();
  }

  void requestMovieWizard({bool directToOtt = false, String genreId = ''}) {
    pendingWizardDirectOtt = directToOtt;
    pendingWizardGenre = genreId;
  }

  /// Mutates state silently on intermediate slider frames without hammering disk saves.
  void notifyUiOnly() => notifyListeners();

  Future<void> persistAndNotify() async {
    await _persist();
    notifyListeners();
  }

  Future<bool> restoreNativeBackup() async {
    final ok = await GameIO.restoreBackup(SaveRepository.autosaveKey);
    if (ok && repo != null) {
      final loaded = await repo!.loadAutosave();
      if (loaded != null) {
        stopAuto();
        state = loaded.state;
        sim = WorldSimulation(loaded.state);
        activeOttPlatformId = loaded.state.playerPrimaryPlatform?.id ?? 0;
        careerEpoch++;
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  Future<void> init() async {
    final dir = await GameIO.baseDir();
    try {
      deviceInfo = await GameIO.deviceInfo();
      ArtworkEngine.deviceManager.updateFromNative(deviceInfo);
    } catch (_) {}
    repo = SaveRepository(FileSaveStorage('$dir/saves'));
    final loaded = await repo!.loadAutosave();
    if (loaded != null) {
      state = loaded.state;
      sim = WorldSimulation(loaded.state);
      activeOttPlatformId = loaded.state.playerPrimaryPlatform?.id ?? 0;
      ArtworkEngine.deviceManager.preferred =
          ArtworkQualityTier.fromId(loaded.state.artworkQuality);
      if (loaded.sourceVersion < WorldState.currentSchemaVersion) {
        lastMigrationNotice = loaded.notes.join('\n');
        await repo!.saveAutosave(loaded.state);
      }
    }
    slots = await repo!.listSlots();
    vaultHealth = await GameIO.vaultHealth();
    _syncAmbient();
    ready = true;
    notifyListeners();
  }

  Future<void> consumeShortcut() async {
    if (!hasGame) return;
    final code = await GameIO.takeShortcut();
    if (code != null && code.isNotEmpty) shortcut.value = code;
  }

  Future<void> refreshVaultHealth() async {
    vaultHealth = await GameIO.vaultHealth();
    notifyListeners();
  }

  void _syncAmbient() {
    final w = state;
    if (w == null || !w.soundEnabled) {
      GameIO.ambient(false, 'frontpage');
    } else {
      GameIO.ambient(true, w.themeMode == 'light' ? 'emerald' : 'frontpage');
    }
  }

  void _cue(String kind) {
    final w = state;
    if (w != null && w.soundEnabled) GameIO.tone(kind);
  }

  Future<void> startNewCareer({
    required String companyName,
    required CareerOrigin origin,
    required DifficultyLevel difficulty,
    required int startYear,
    required String primaryMarketId,
    required String seed,
    String ottName = '',
    double? customCashM,
    double? customDebtM,
    double? customRep,
  }) async {
    stopAuto();
    final w = WorldFactory.createWorld(
      companyName: companyName,
      origin: origin,
      difficulty: difficulty,
      startYear: startYear,
      primaryMarketId: primaryMarketId,
      seed: seed,
      ottPlatformName: ottName,
      customCashM: customCashM,
      customDebtM: customDebtM,
      customRep: customRep,
    );
    state = w;
    sim = WorldSimulation(w);
    activeOttPlatformId = w.playerPrimaryPlatform?.id ?? 0;
    focusMovieId = 0;
    careerEpoch++;
    lastMigrationNotice = '';
    await _persist();
    _syncAmbient();
    _cue('greenlight');
    if (w.hapticsEnabled) GameIO.haptic('success');
    notifyListeners();
  }

  /// Runs any typed simulation action, persists on success, and notifies UI.
  SimResult<T> perform<T>(SimResult<T> Function(WorldState w) action) {
    final w = state;
    if (w == null) return const SimResult.failure('No active career.');
    final res = action(w);
    if (res.ok) {
      _cue('tap');
      if (w.hapticsEnabled) GameIO.haptic('tap');
      activeOttPlatformId = activeOttPlatform?.id ?? w.playerPrimaryPlatform?.id ?? 0;
      _persist();
    } else {
      _cue('error');
      if (w.hapticsEnabled) GameIO.haptic('error');
    }
    notifyListeners();
    return res;
  }

  /// Advances [days]; offloads multi-week runs (>=14 days) to a background
  /// Dart Isolate so the Flutter UI remains smooth at 60fps.
  Future<AdvanceReport?> advanceDays(int days) async {
    final s = sim;
    final w = state;
    if (s == null || w == null || advancing || w.gameOver) return null;
    advancing = true;
    notifyListeners();

    AdvanceReport report;
    if (days >= 14) {
      final rawJson = jsonEncode(w.toJson());
      final pause = w.autoPauseOnDecisions;
      final out = await Isolate.run(
        () => simulateDaysFromJson(rawJson, days, respectAutoPause: pause),
      );
      final updated = WorldState.fromJson(jsonDecode(out.json) as Map<String, dynamic>);
      state = updated;
      sim = WorldSimulation(updated);
      report = AdvanceReport(
        daysAdvanced: out.daysAdvanced,
        pausedForDecision: out.pausedForDecision,
        gameOver: out.gameOver,
        newNewsCount: out.newNewsCount,
      );
    } else {
      report = s.advanceDays(days, respectAutoPause: w.autoPauseOnDecisions);
    }

    advancing = false;
    final cur = state!;
    if (report.pausedForDecision || report.gameOver) stopAuto();
    _cue('advance');
    if (cur.hapticsEnabled) GameIO.haptic(report.pausedForDecision ? 'warning' : 'advance');
    await _persist();
    notifyListeners();
    return report;
  }

  /// v70 authoritative smart time-advance helper: steps day-by-day through
  /// [WorldSimulation.advanceDay] until [stopWhen] triggers (max [maxDays]).
  Future<AdvanceReport?> advanceUntil(
    bool Function(WorldState w) stopWhen, {
    int maxDays = 180,
  }) async {
    final s = sim;
    final w = state;
    if (s == null || w == null || advancing || w.gameOver) return null;
    advancing = true;
    notifyListeners();
    var days = 0;
    var paused = false;
    final startNews = w.news.isEmpty ? 0 : w.news.first.id;
    for (var i = 0; i < maxDays; i++) {
      if (!s.advanceDay()) break;
      days++;
      if (stopWhen(w)) {
        paused = true;
        break;
      }
      if (w.autoPauseOnDecisions && w.openDecisions.isNotEmpty) {
        paused = true;
        break;
      }
    }
    advancing = false;
    final newNews = w.news.where((n) => n.id > startNews).length;
    final report = AdvanceReport(
      daysAdvanced: days,
      pausedForDecision: paused,
      gameOver: w.gameOver,
      newNewsCount: newNews,
    );
    _cue('advance');
    await _persist();
    notifyListeners();
    return report;
  }

  Future<AdvanceReport?> advanceUntilNextPremiere(int platformId) {
    final startDay = state?.calendar.dayIndex ?? 0;
    return advanceUntil((w) => w.programmingSlots.any(
          (sl) => sl.platformId == platformId && sl.actualPremiereDay >= startDay && sl.actualPremiereDay == w.calendar.dayIndex,
        ));
  }

  Future<AdvanceReport?> advanceUntilProductionCompletes() {
    final activeIds = state?.movies
            .where((m) =>
                m.ownerCompanyId == state?.playerCompanyId &&
                m.phase != ProductionPhase.ready &&
                m.phase != ProductionPhase.released &&
                m.phase != ProductionPhase.cancelled)
            .map((m) => m.id)
            .toSet() ??
        <int>{};
    return advanceUntil(
      (w) => w.movies.any((m) => activeIds.contains(m.id) && m.phase == ProductionPhase.ready),
      maxDays: 240,
    );
  }

  Future<AdvanceReport?> advanceUntilApprovalNeeded() {
    final startPending = state?.empire.pendingApprovals.length ?? 0;
    return advanceUntil(
      (w) => w.empire.pendingApprovals.length > startPending || w.openDecisions.isNotEmpty,
      maxDays: 180,
    );
  }

  void toggleAutoPlay() {
    if (sim == null) return;
    if (autoPlay) {
      stopAuto();
    } else {
      autoPlay = true;
      _autoTimer?.cancel();
      _autoTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) async {
        final r = await advanceDays(7);
        if (r == null || r.pausedForDecision || r.gameOver) stopAuto();
      });
    }
    notifyListeners();
  }

  void stopAuto() {
    _autoTimer?.cancel();
    _autoTimer = null;
    autoPlay = false;
  }

  Future<void> saveSlot(int slot) async {
    if (state == null || repo == null) return;
    await repo!.saveToSlot(slot, state!);
    await repo!.saveAutosave(state!);
    try {
      await GameIO.channel.invokeMethod<bool>('backupSave', SaveRepository.slotKey(slot));
      await GameIO.channel.invokeMethod<bool>('backupSave', SaveRepository.autosaveKey);
    } catch (_) {}
    slots = await repo!.listSlots();
    vaultHealth = await GameIO.vaultHealth();
    notifyListeners();
  }

  Future<String> loadSlot(int slot) async {
    if (repo == null) return 'Storage unavailable.';
    final loaded = await repo!.loadSlot(slot);
    if (loaded == null) return 'Slot $slot is empty or unrecoverable.';
    stopAuto();
    state = loaded.state;
    sim = WorldSimulation(loaded.state);
    activeOttPlatformId = loaded.state.playerPrimaryPlatform?.id ?? 0;
    focusMovieId = 0;
    careerEpoch++;
    lastMigrationNotice = loaded.notes.join('\n');
    await _persist();
    _syncAmbient();
    notifyListeners();
    return '';
  }

  Future<void> deleteSlot(int slot) async {
    if (repo == null) return;
    await repo!.deleteSlot(slot);
    slots = await repo!.listSlots();
    vaultHealth = await GameIO.vaultHealth();
    notifyListeners();
  }

  String exportCurrentSave() {
    final w = state;
    if (w == null) return '';
    return SaveEnvelope.exportCode(w);
  }

  Future<String> importSaveOrLegacy(String text) async {
    try {
      final report = SaveMigrations.loadOrMigrate(text);
      if (!SaveValidator.isValid(report.state)) {
        return 'Save failed integrity validation.';
      }
      stopAuto();
      state = report.state;
      sim = WorldSimulation(report.state);
      activeOttPlatformId = report.state.playerPrimaryPlatform?.id ?? 0;
      focusMovieId = 0;
      careerEpoch++;
      lastMigrationNotice = 'Imported ${report.sourceEdition} (v${report.sourceVersion}):\n${report.notes.join('\n')}';
      await _persist();
      _syncAmbient();
      notifyListeners();
      return '';
    } catch (e) {
      return 'Could not import save: $e';
    }
  }

  void toggleTheme() {
    final w = state;
    if (w == null) return;
    w.themeMode = w.themeMode == 'dark' ? 'light' : 'dark';
    _syncAmbient();
    _persist();
    notifyListeners();
  }

  void toggleReducedMotion() {
    final w = state;
    if (w == null) return;
    w.reducedMotion = !w.reducedMotion;
    _persist();
    notifyListeners();
  }

  void toggleBatterySaver() {
    final w = state;
    if (w == null) return;
    w.batterySaver = !w.batterySaver;
    ArtworkEngine.cache.clear();
    _persist();
    notifyListeners();
  }

  void setArtworkQuality(String qualityId) {
    final w = state;
    if (w == null) return;
    w.artworkQuality = qualityId;
    ArtworkEngine.deviceManager.preferred = ArtworkQualityTier.fromId(qualityId);
    ArtworkEngine.cache.clear();
    _persist();
    notifyListeners();
  }

  void toggleSound() {
    final w = state;
    if (w == null) return;
    w.soundEnabled = !w.soundEnabled;
    _syncAmbient();
    _persist();
    notifyListeners();
  }

  void toggleHaptics() {
    final w = state;
    if (w == null) return;
    w.hapticsEnabled = !w.hapticsEnabled;
    _persist();
    notifyListeners();
  }

  void toggleAutoPause() {
    final w = state;
    if (w == null) return;
    w.autoPauseOnDecisions = !w.autoPauseOnDecisions;
    _persist();
    notifyListeners();
  }

  void closeCareer() {
    stopAuto();
    state = null;
    sim = null;
    activeOttPlatformId = 0;
    focusMovieId = 0;
    careerEpoch++;
    repo?.backend.deleteKey(SaveRepository.autosaveKey);
    GameIO.ambient(false, 'frontpage');
    notifyListeners();
  }

  void markNewsSeen() {
    final w = state;
    if (w == null) return;
    w.lastSeenNewsDay = w.calendar.dayIndex;
    _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final w = state;
    if (w == null || repo == null) return;
    w.savedAtEpochMs = DateTime.now().millisecondsSinceEpoch;
    await repo!.saveAutosave(w);
    try {
      await GameIO.channel.invokeMethod<bool>('backupSave', SaveRepository.autosaveKey);
    } catch (_) {}
    final pc = w.playerCompany;
    await GameIO.updateWidget({
      'studio': pc.name,
      'week': w.calendar.weekIndex,
      'weekLabel': w.calendar.current.shortLabel,
      'cash': pc.cashM,
      'rep': pc.reputation.round(),
      'running': w.movies.where((m) => m.ownerCompanyId == pc.id && m.inTheaters).length,
      'next': activeOttPlatform != null
          ? '${activeOttPlatform!.name}: ${SimMath.formatMillions(activeOttPlatform!.totalPaidSubscribersM)} subs'
          : 'Build your slate',
      'cashLabel': SimMath.formatMoney(pc.cashM),
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    shortcut.dispose();
    super.dispose();
  }
}
