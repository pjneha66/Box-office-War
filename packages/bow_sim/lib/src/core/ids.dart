/// Persisted monotonic entity ID generator.
/// Eliminates the legacy `nid()` collision bug when saves are reloaded.
library;

class IdGenerator {
  IdGenerator({int startAt = 1000}) : _next = startAt < 1 ? 1 : startAt;

  int _next;

  int get nextValue => _next;

  int next() => _next++;

  /// Guarantees subsequent IDs never collide with imported/migrated entities.
  void ensureAbove(int existingId) {
    if (existingId >= _next) {
      _next = existingId + 1;
    }
  }

  int toJson() => _next;

  factory IdGenerator.fromJson(dynamic value, {int fallback = 1000}) {
    if (value is num && value.isFinite && value.toInt() > 0) {
      return IdGenerator(startAt: value.toInt());
    }
    return IdGenerator(startAt: fallback);
  }
}
