/// Native I/O bridge plus slot persistence.
/// Files live in the app's private files directory through Kotlin's
/// `getFilesDir`; there is no network and no account.
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class SaveSummary {
  const SaveSummary({required this.slot, required this.exists, this.studio = '', this.week = 1, this.cash = 0, this.rep = 0, this.scenario = '', this.savedAt = 0});
  final int slot;
  final bool exists;
  final String studio, scenario;
  final int week, savedAt;
  final double cash, rep;
}

class GameIO {
  GameIO._();

  static const MethodChannel channel = MethodChannel('com.pjneha66.boxofficewar/native');
  static String? _dir;
  static bool _native = true;

  static Future<String> baseDir() async {
    if (_dir != null) return _dir!;
    String? nativeDir;
    try {
      nativeDir = await channel.invokeMethod<String>('getFilesDir');
    } catch (_) {
      nativeDir = null;
    }
    final dir = nativeDir ?? '${Directory.systemTemp.path}/box_office_war';
    await Directory('$dir/saves').create(recursive: true);
    _dir = dir;
    return dir;
  }

  static Future<File> _file(String name) async => File('${await baseDir()}/saves/$name');

  static String _slotName(int slot) => 'slot_$slot.json';
  static const String autosaveName = 'autosave.json';

  static Future<void> write(String name, String json) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    if (await f.exists()) await f.delete();
    await tmp.rename(f.path);
    // Keep a native backup copy with a checksum for recovery on the next launch.
    try {
      await channel.invokeMethod<bool>('backupSave', name);
    } catch (_) {}
  }

  static Future<String?> read(String name) async {
    try {
      final f = await _file(name);
      if (!await f.exists()) return null;
      return await f.readAsString();
    } catch (_) {
      return null;
    }
  }

  static Future<void> delete(String name) async {
    try {
      final f = await _file(name);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static Future<void> writeAutosave(String json) => write(autosaveName, json);
  static Future<String?> readAutosave() => read(autosaveName);

  static Future<SaveSummary> summarizeSlot(int slot) async {
    final raw = await read(_slotName(slot));
    if (raw == null) return SaveSummary(slot: slot, exists: false);
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return SaveSummary(
        slot: slot, exists: true, studio: (j['studioName'] ?? 'Studio').toString(), week: (j['week'] as num?)?.toInt() ?? 1,
        cash: (j['cash'] as num?)?.toDouble() ?? 0, rep: (j['rep'] as num?)?.toDouble() ?? 0,
        scenario: (j['scenario'] ?? 'standard').toString(), savedAt: (j['lastSavedAt'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return SaveSummary(slot: slot, exists: false);
    }
  }

  static Future<List<SaveSummary>> listSlots(int count) async {
    final out = <SaveSummary>[];
    for (var i = 1; i <= count; i++) {
      out.add(await summarizeSlot(i));
    }
    return out;
  }

  static Future<void> saveSlot(int slot, String json) => write(_slotName(slot), json);
  static Future<String?> loadSlot(int slot) => read(_slotName(slot));
  static Future<void> deleteSlot(int slot) => delete(_slotName(slot));

  // ── Native calls (best effort: the game still works without them) ────────
  static Future<bool> restoreBackup(String name) async {
    try {
      final ok = await channel.invokeMethod<bool>('restoreSave', name);
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> vaultHealth() async {
    try {
      return await channel.invokeMapMethod<String, dynamic>('vaultHealth') ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<String?> takeShortcut() async {
    try {
      return await channel.invokeMethod<String>('takeShortcut');
    } catch (_) {
      return null;
    }
  }

  static Future<void> ambient(bool on, String mood) async {
    if (!_native) return;
    try {
      await channel.invokeMethod<void>('ambient', {'on': on, 'mood': mood});
    } catch (_) {}
  }

  static Future<void> tone(String kind) async {
    if (!_native) return;
    try {
      await channel.invokeMethod<void>('tone', kind);
    } catch (_) {}
  }

  static Future<void> haptic(String kind) async {
    if (!_native) return;
    try {
      await channel.invokeMethod<void>('haptic', kind);
    } catch (_) {}
  }

  static Future<void> updateWidget(Map<String, dynamic> snapshot) async {
    if (!_native) return;
    try {
      await channel.invokeMethod<void>('updateWidget', snapshot);
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> deviceInfo() async {
    try {
      final result = await channel.invokeMapMethod<String, dynamic>('deviceInfo');
      return result ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{'platform': Platform.operatingSystem, 'native': false};
    }
  }

  static Future<void> setImmersive(bool on) async {
    try {
      await channel.invokeMethod<void>('immersive', on);
    } catch (_) {}
  }
}
