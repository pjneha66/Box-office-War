/// Abstract save storage + in-memory test storage + atomic file repository
/// supporting autosave, manual slots, rolling backups, and corruption recovery.
library;

import 'dart:io';
import '../models/world_state.dart';
import 'save_migrations.dart';
import 'save_schema.dart';
import 'save_validator.dart';

class SlotSummary {
  const SlotSummary({
    required this.slot,
    required this.exists,
    this.companyName = '',
    this.dateLabel = '',
    this.cashM = 0.0,
    this.paidSubsM = 0.0,
    this.originId = '',
    this.corrupted = false,
  });

  final int slot;
  final bool exists;
  final String companyName;
  final String dateLabel;
  final double cashM;
  final double paidSubsM;
  final String originId;
  final bool corrupted;
}

abstract class SaveStorageBackend {
  Future<void> writeText(String key, String content);
  Future<String?> readText(String key);
  Future<void> deleteKey(String key);
}

class InMemorySaveStorage implements SaveStorageBackend {
  final Map<String, String> _store = {};

  @override
  Future<void> writeText(String key, String content) async {
    _store[key] = content;
  }

  @override
  Future<String?> readText(String key) async => _store[key];

  @override
  Future<void> deleteKey(String key) async {
    _store.remove(key);
  }

  void corruptForTest(String key, String garbage) => _store[key] = garbage;
}

class FileSaveStorage implements SaveStorageBackend {
  FileSaveStorage(this.directoryPath);
  final String directoryPath;

  Future<File> _resolve(String key) async {
    final dir = Directory(directoryPath);
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('$directoryPath/$key');
  }

  @override
  Future<void> writeText(String key, String content) async {
    final target = await _resolve(key);
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    if (await target.exists()) await target.delete();
    await tmp.rename(target.path);
  }

  @override
  Future<String?> readText(String key) async {
    final target = await _resolve(key);
    if (!await target.exists()) return null;
    return target.readAsString();
  }

  @override
  Future<void> deleteKey(String key) async {
    final target = await _resolve(key);
    if (await target.exists()) await target.delete();
  }
}

class SaveRepository {
  SaveRepository(this.backend, {this.slotCount = 6});

  final SaveStorageBackend backend;
  final int slotCount;

  static const String autosaveKey = 'autosave.json';
  static const String backupPrefix = 'backup_';
  static String slotKey(int slot) => 'slot_$slot.json';

  Future<bool> saveAutosave(WorldState state) async {
    if (!SaveValidator.isValid(state)) return false;
    final encoded = SaveEnvelope.encodeWorld(state);
    await backend.writeText(autosaveKey, encoded);
    await backend.writeText('$backupPrefix$autosaveKey', encoded);
    return true;
  }

  Future<bool> saveToSlot(int slot, WorldState state) async {
    if (slot < 1 || slot > slotCount) return false;
    if (!SaveValidator.isValid(state)) return false;
    final encoded = SaveEnvelope.encodeWorld(state);
    await backend.writeText(slotKey(slot), encoded);
    await backend.writeText('$backupPrefix${slotKey(slot)}', encoded);
    return true;
  }

  Future<MigrationReport?> loadWithRecovery(String key) async {
    final primary = await backend.readText(key);
    if (primary != null) {
      try {
        final env = SaveEnvelope.decodeRaw(primary);
        if (env.checksumOk) {
          final report = SaveMigrations.loadOrMigrate(primary);
          if (SaveValidator.isValid(report.state)) return report;
        }
      } catch (_) {
        // Fall through to backup recovery
      }
    }
    // Attempt backup recovery
    final backup = await backend.readText('$backupPrefix$key');
    if (backup != null) {
      try {
        final env = SaveEnvelope.decodeRaw(backup);
        if (env.checksumOk) {
          final report = SaveMigrations.loadOrMigrate(backup);
          if (SaveValidator.isValid(report.state)) {
            report.notes.add('Recovered from backup after primary corruption.');
            await backend.writeText(key, backup);
            return report;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Future<MigrationReport?> loadAutosave() => loadWithRecovery(autosaveKey);
  Future<MigrationReport?> loadSlot(int slot) => loadWithRecovery(slotKey(slot));

  Future<void> deleteSlot(int slot) async {
    await backend.deleteKey(slotKey(slot));
    await backend.deleteKey('$backupPrefix${slotKey(slot)}');
  }

  Future<List<SlotSummary>> listSlots() async {
    final out = <SlotSummary>[];
    for (var i = 1; i <= slotCount; i++) {
      final raw = await backend.readText(slotKey(i));
      if (raw == null) {
        out.add(SlotSummary(slot: i, exists: false));
        continue;
      }
      try {
        final report = SaveMigrations.loadOrMigrate(raw);
        final st = report.state;
        final pc = st.playerCompany;
        final subs = st.playerPrimaryPlatform?.totalPaidSubscribersM ?? 0.0;
        out.add(SlotSummary(
          slot: i,
          exists: true,
          companyName: pc.name,
          dateLabel: st.calendar.current.shortLabel,
          cashM: pc.cashM,
          paidSubsM: subs,
          originId: st.origin.id,
        ));
      } catch (_) {
        out.add(SlotSummary(slot: i, exists: true, corrupted: true));
      }
    }
    return out;
  }
}
