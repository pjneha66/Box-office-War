/// Versioned save schema encoder/decoder with checksum integrity and
/// base64url export/import codes. Always places `"v"` within the first 24 bytes
/// so Android's Kotlin `NativeVault.looksLikeSave()` accepts every save.
library;

import 'dart:convert';
import '../core/math_utils.dart';
import '../models/world_state.dart';

class SaveEnvelope {
  const SaveEnvelope({
    required this.version,
    required this.checksum,
    required this.payloadJson,
  });

  final int version;
  final String checksum;
  final String payloadJson;

  /// Encodes a [WorldState] into canonical v50 JSON with an integrity checksum.
  static String encodeWorld(WorldState state) {
    final map = state.toJson();
    final rawPayload = jsonEncode(map);
    final hash = SimMath.fnv1aHex(rawPayload);
    // Keep `"v"` as the very first key so NativeVault detects it immediately.
    final envelope = <String, dynamic>{
      'v': WorldState.currentSchemaVersion,
      'chk': hash,
      'payload': map,
    };
    return jsonEncode(envelope);
  }

  /// Exports a portable offline save code (base64url) for manual backup/sharing.
  static String exportCode(WorldState state) =>
      base64Url.encode(utf8.encode(encodeWorld(state)));

  /// Decodes raw JSON or a base64url export code into `{version, data, checksumOk}`.
  static ({int version, Map<String, dynamic> data, bool checksumOk, bool isEnvelope}) decodeRaw(
      String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty save data.');
    }
    String jsonText;
    if (trimmed.startsWith('{')) {
      jsonText = trimmed;
    } else {
      try {
        jsonText = utf8.decode(base64Url.decode(trimmed));
      } catch (_) {
        throw const FormatException('Invalid save export code encoding.');
      }
    }
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) {
      throw const FormatException('Save root is not a JSON object.');
    }
    final root = decoded.map((k, v) => MapEntry(k.toString(), v));
    final ver = root['v'] is num ? (root['v'] as num).toInt() : 0;

    // v50 checksummed envelope
    if (root.containsKey('payload') && root['payload'] is Map) {
      final payload = (root['payload'] as Map<dynamic, dynamic>)
          .map((k, v) => MapEntry(k.toString(), v));
      final storedChk = root['chk'] is String ? root['chk'] as String : '';
      final computedChk = SimMath.fnv1aHex(jsonEncode(payload));
      return (
        version: ver,
        data: payload,
        checksumOk: storedChk.isNotEmpty && storedChk == computedChk,
        isEnvelope: true,
      );
    }

    // Direct legacy save (native v49.0.0 v:1 or web v48.4.0 v:1..15)
    return (
      version: ver,
      data: root,
      checksumOk: true,
      isEnvelope: false,
    );
  }
}
