/// Reactive Flutter controller wrapping the pure Dart `bow_sim` engine.
/// Owns lifecycle, autosave, slots, migrations, auto-play, and native cues.
library;

import 'dart:async';
import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/foundation.dart';
import '../services/game_io.dart';

class GameController extends ChangeNotifier {
  WorldState? state;
  WorldSimulation? sim;
  SaveRepository? repo;

  bool ready = false;
  bool autoPlay = false;
  bool advancing = false;
  String lastMigrationNotice = '';
  List<SlotSummary> slots = const [];
  Timer? _autoTimer;

  bool get hasGame => state != null && sim != null;
  bool get isDarkTheme => (state?.themeMode ?? 'dark') != 'light';
  bool get reducedMotion => state?.reducedMotion ?? false;

  Future<void> init() async {
    final dir = await GameIO.baseDir();
    repo = SaveRepository(FileSaveStorage('$dir/saves'));
    final loaded = await repo!.loadAutosave();
    if (loaded != null) {
      state = loaded.state;
      sim = WorldSimulation(loaded.state);
      if (loaded.sourceEdition != 'v50') {
        lastMigrationNotice = loaded.notes.join('\n');
        await repo!.saveAutosave(loaded.state);
      }
    }
    slots = await repo!.listSlots();
    ready = true;
    notifyListeners();
  }

  Future<void> startNewCareer({
    required String companyName,
    required CareerOrigin origin,
    required DifficultyLevel difficulty,
    required int startYear,
    required String primaryMarketId,
    required String seed,
    String ottName = '',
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
    );
    state = w;
    sim = WorldSimulation(w);
    lastMigrationNotice = '';
    await _persist();
    if (w.hapticsEnabled) GameIO.haptic('success');
    notifyListeners();
  }

  /// Runs any typed simulation action, persists on success, and notifies UI.
  SimResult<T> perform<T>(SimResult<T> Function(WorldState w) action) {
    final w = state;
    if (w == null) return const SimResult.failure('No active career.');
    final res = action(w);
    if (res.ok) {
      if (w.hapticsEnabled) GameIO.haptic('tap');
      _persist();
    } else {
      if (w.hapticsEnabled) GameIO.haptic('error');
    }
    notifyListeners();
    return res;
  }

  Future<AdvanceReport?> advanceDays(int days) async {
    final s = sim;
    final w = state;
    if (s == null || w == null || advancing || w.gameOver) return null;
    advancing = true;
    notifyListeners();
    final report = s.advanceDays(days, respectAutoPause: w.autoPauseOnDecisions);
    advancing = false;
    if (report.pausedForDecision || report.gameOver) stopAuto();
    if (w.hapticsEnabled) GameIO.haptic(report.pausedForDecision ? 'warning' : 'advance');
    await _persist();
    notifyListeners();
    return report;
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
    slots = await repo!.listSlots();
    notifyListeners();
  }

  Future<String> loadSlot(int slot) async {
    if (repo == null) return 'Storage unavailable.';
    final loaded = await repo!.loadSlot(slot);
    if (loaded == null) return 'Slot $slot is empty or unrecoverable.';
    stopAuto();
    state = loaded.state;
    sim = WorldSimulation(loaded.state);
    lastMigrationNotice = loaded.notes.join('\n');
    await _persist();
    notifyListeners();
    return '';
  }

  Future<void> deleteSlot(int slot) async {
    if (repo == null) return;
    await repo!.deleteSlot(slot);
    slots = await repo!.listSlots();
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
      lastMigrationNotice = 'Imported ${report.sourceEdition} (v${report.sourceVersion}):\n${report.notes.join('\n')}';
      await _persist();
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
    repo?.backend.deleteKey(SaveRepository.autosaveKey);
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
    await repo!.saveAutosave(w);
    // Keep Kotlin NativeVault SHA-256 backup mirrored!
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
      'next': w.playerPrimaryPlatform != null
          ? '${w.playerPrimaryPlatform!.name}: ${SimMath.formatMillions(w.playerPrimaryPlatform!.totalPaidSubscribersM)} subs'
          : 'Build your slate',
      'cashLabel': SimMath.formatMoney(pc.cashM),
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }
}
