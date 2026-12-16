/// UI-facing controller. It owns the engine, autosave, slots and auto-play.
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/engine.dart';
import '../core/models.dart';
import 'game_io.dart';

class GameController extends ChangeNotifier {
  GameState? game;
  GameEngine? engine;
  bool ready = false;
  bool autoPlay = false;
  bool busy = false;
  int slotCount = 6;
  List<SaveSummary> slots = const [];
  Timer? _autoTimer;
  String lastSaved = '';
  final ValueNotifier<String?> shortcut = ValueNotifier<String?>(null);

  bool get hasGame => game != null && engine != null;

  Future<void> init() async {
    await GameIO.baseDir();
    final raw = await GameIO.readAutosave();
    if (raw != null) {
      try {
        final g = GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        game = g;
        engine = GameEngine(g);
        lastSaved = _timeLabel(DateTime.fromMillisecondsSinceEpoch(g.lastSavedAt));
      } catch (_) {
        // The autosave could not be read. Ask the native vault for its backup.
        var recovered = false;
        if (await GameIO.restoreBackup(GameIO.autosaveName)) {
          final again = await GameIO.readAutosave();
          if (again != null) {
            try {
              final g = GameState.fromJson(jsonDecode(again) as Map<String, dynamic>);
              game = g;
              engine = GameEngine(g);
              recovered = true;
            } catch (_) {}
          }
        }
        if (!recovered) {
          game = null;
          engine = null;
        }
      }
    }
    slots = await GameIO.listSlots(slotCount);
    ready = true;
    _syncAmbient();
    notifyListeners();
  }

  /// Pick up a launcher shortcut code (home/create/market/studio/treasury/settings).
  Future<void> consumeShortcut() async {
    if (!hasGame) return;
    final code = await GameIO.takeShortcut();
    if (code != null && code.isNotEmpty) shortcut.value = code;
  }

  void _syncAmbient() {
    final g = game;
    if (g == null) {
      GameIO.ambient(false, 'frontpage');
    } else {
      GameIO.ambient(g.sound, g.themeId);
    }
  }

  void _cue(String kind) {
    final g = game;
    if (g != null && g.sound) GameIO.tone(kind);
  }

  Future<void> startNew({
    required String name,
    required String archId,
    required String scenario,
    required String difficulty,
    bool sandbox = false,
  }) async {
    final g = GameEngine.createGame(name: name, archId: archId, scenarioId: scenario, difficultyId: difficulty, sandbox: sandbox);
    g.sound = game?.sound ?? true;
    g.haptics = game?.haptics ?? true;
    g.themeId = game?.themeId ?? 'frontpage';
    game = g;
    engine = GameEngine(g);
    stopAuto();
    await _persist();
    _syncAmbient();
    if (g.haptics) GameIO.haptic('success');
    if (g.sound) GameIO.tone('greenlight');
    notifyListeners();
  }

  /// Run a synchronous engine action, then persist and notify. The engine
  /// methods return '' on success or a short reason when the action is refused.
  String run(String Function(GameEngine e) action) {
    final e = engine;
    if (e == null) return 'Start a studio first.';
    final result = action(e);
    if (result.isEmpty) {
      _tap();
      _cue('tap');
      _persist();
    } else {
      if (e.g.haptics) GameIO.haptic('error');
      _cue('error');
    }
    notifyListeners();
    return result;
  }

  /// Use when the UI mutates state directly (settings, inbox, etc.).
  void commit() {
    _persist();
    notifyListeners();
  }

  Future<String?> advance([int weeks = 1]) async {
    final e = engine;
    if (e == null || e.g.isOver) return null;
    e.advanceWeeks(weeks);
    if (e.g.haptics) GameIO.haptic('advance');
    _cue('advance');
    if (e.g.pendingCrisis != null) stopAuto();
    await _persist();
    notifyListeners();
    return e.g.pendingCrisis == null ? null : e.currentCrisis?.title;
  }

  void toggleAuto() {
    if (engine == null) return;
    if (autoPlay) {
      stopAuto();
    } else {
      autoPlay = true;
      _autoTimer?.cancel();
      _autoTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) async {
        final e = engine;
        if (e == null || e.g.isOver) {
          stopAuto();
          return;
        }
        if (e.g.pendingCrisis != null) {
          stopAuto();
          return;
        }
        e.advanceWeeks(1);
        if (e.g.haptics) GameIO.haptic('tick');
        if (e.g.pendingCrisis != null) stopAuto();
        await _persist();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void stopAuto() {
    _autoTimer?.cancel();
    _autoTimer = null;
    autoPlay = false;
  }

  Future<void> _persist() async {
    final g = game;
    if (g == null) return;
    g.lastSavedAt = DateTime.now().millisecondsSinceEpoch;
    lastSaved = _timeLabel(DateTime.now());
    await GameIO.writeAutosave(g.toJsonString());
    await GameIO.updateWidget({
      'studio': g.studioName,
      'week': g.week,
      'weekLabel': g.weekLabel(g.week),
      'cash': g.cash,
      'rep': g.rep.round(),
      'running': g.runningFilms.length,
      'next': g.runningFilms.isNotEmpty ? g.runningFilms.first.title : (g.activeProjects.isNotEmpty ? g.activeProjects.first.title : 'Open a new picture'),
      'cashLabel': g.cash < -0.05 ? '−\$${g.cash.abs().toStringAsFixed(1)}M' : '\$${g.cash.toStringAsFixed(1)}M',
    });
  }

  void _tap() {
    final g = game;
    if (g != null && g.haptics) GameIO.haptic('tap');
  }

  Future<void> refreshSlots() async {
    slots = await GameIO.listSlots(slotCount);
    notifyListeners();
  }

  Future<String> saveToSlot(int slot) async {
    final g = game;
    if (g == null) return 'Nothing to save yet.';
    g.lastSavedAt = DateTime.now().millisecondsSinceEpoch;
    await GameIO.saveSlot(slot, g.toJsonString());
    await GameIO.writeAutosave(g.toJsonString());
    slots = await GameIO.listSlots(slotCount);
    notifyListeners();
    return '';
  }

  Future<String> loadSlot(int slot) async {
    final raw = await GameIO.loadSlot(slot);
    if (raw == null) return 'Slot $slot is empty.';
    try {
      final g = GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      game = g;
      engine = GameEngine(g);
      stopAuto();
      await GameIO.writeAutosave(raw);
      lastSaved = _timeLabel(DateTime.now());
      _syncAmbient();
      notifyListeners();
      return '';
    } catch (_) {
      return 'That save could not be read. The file is unchanged.';
    }
  }

  Future<void> deleteSlot(int slot) async {
    await GameIO.deleteSlot(slot);
    slots = await GameIO.listSlots(slotCount);
    notifyListeners();
  }

  String exportSave() {
    final g = game;
    if (g == null) return '';
    return base64Url.encode(utf8.encode(g.toJsonString()));
  }

  String importSave(String text) {
    try {
      final trimmed = text.trim();
      final json = trimmed.startsWith('{') ? trimmed : utf8.decode(base64Url.decode(trimmed));
      final g = GameState.fromJson(jsonDecode(json) as Map<String, dynamic>);
      game = g;
      engine = GameEngine(g);
      stopAuto();
      _persist();
      _syncAmbient();
      notifyListeners();
      return '';
    } catch (_) {
      return 'That save code is not valid.';
    }
  }

  void markInboxSeen() {
    final g = game;
    if (g == null) return;
    g.lastSeenWeek = g.week;
    commit();
  }

  void openGame(GameState saved) {
    game = saved;
    engine = GameEngine(saved);
    _syncAmbient();
    notifyListeners();
  }

  void closeGame() {
    stopAuto();
    game = null;
    engine = null;
    _persistEmpty();
    GameIO.ambient(false, 'frontpage');
    notifyListeners();
  }

  Future<void> _persistEmpty() async {
    await GameIO.delete(GameIO.autosaveName);
  }

  String _timeLabel(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }
}
