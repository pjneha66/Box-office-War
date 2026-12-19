/// Deterministic, persistable 32-bit seeded PRNG (Mulberry32).
///
/// Using pure 32-bit masked arithmetic ensures identical sequences across
/// 64-bit native ARM64, x86_64, and JavaScript targets, and allows exact
/// save/reload continuation without drifting random streams.
library;

import 'dart:math' as math;

class SeededRng {
  SeededRng({required int state, String? seedLabel})
      : _state = state & 0xffffffff,
        seedLabel = seedLabel ?? (state & 0xffffffff).toRadixString(36).toUpperCase();

  factory SeededRng.fromSeedString(String seed) {
    final clean = seed.trim().isEmpty ? 'BOW50' : seed.trim().toUpperCase();
    var h = 0x811c9dc5;
    for (var i = 0; i < clean.length; i++) {
      h ^= clean.codeUnitAt(i);
      h = (h * 0x01000193) & 0xffffffff;
    }
    // Mix once more so short similar seeds diverge sharply.
    h = (h ^ (h >>> 15)) & 0xffffffff;
    h = _imul32(h | 1, 0x2c1b3c6d);
    h = (h ^ (h >>> 12)) & 0xffffffff;
    if (h == 0) h = 0x6d2b79f5;
    return SeededRng(state: h, seedLabel: clean);
  }

  int _state;
  final String seedLabel;

  /// Current raw 32-bit state for serialization.
  int get state => _state & 0xffffffff;

  void restore(int newState) {
    _state = newState & 0xffffffff;
  }

  static int _imul32(int a, int b) {
    final ah = (a >>> 16) & 0xffff;
    final al = a & 0xffff;
    final bh = (b >>> 16) & 0xffff;
    final bl = b & 0xffff;
    return ((al * bl) + (((ah * bl + al * bh) & 0xffff) << 16)) & 0xffffffff;
  }

  /// Next unsigned 32-bit integer in [0, 0xFFFFFFFF].
  int nextUint32() {
    _state = (_state + 0x6d2b79f5) & 0xffffffff;
    var t = _state;
    t = _imul32(t ^ (t >>> 15), t | 1);
    t = (t ^ (t + _imul32(t ^ (t >>> 7), t | 61))) & 0xffffffff;
    return (t ^ (t >>> 14)) & 0xffffffff;
  }

  /// Uniform double in [0, 1).
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Uniform integer in [0, max - 1].
  int nextInt(int max) {
    if (max <= 1) return 0;
    return nextUint32() % max;
  }

  /// Uniform inclusive integer in [min, max].
  int rangeInt(int min, int max) {
    if (max <= min) return min;
    return min + nextInt(max - min + 1);
  }

  /// Uniform double in [min, max].
  double rangeDouble(double min, double max) =>
      min + (max - min) * nextDouble();

  /// Bernoulli trial with probability [probability] in [0, 1].
  bool chance(double probability) {
    if (probability <= 0) return false;
    if (probability >= 1) return true;
    return nextDouble() < probability;
  }

  /// Standard normal sample via Box-Muller transform.
  double gauss({double mean = 0.0, double stdDev = 1.0}) {
    var u1 = nextDouble();
    if (u1 < 1e-12) u1 = 1e-12;
    final u2 = nextDouble();
    final z = math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2);
    return mean + z * stdDev;
  }

  /// Picks a random element from a non-empty list.
  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Picks an item proportional to positive [weights].
  T pickWeighted<T>(List<T> items, List<double> weights) {
    var total = 0.0;
    for (final w in weights) {
      if (w.isFinite && w > 0) total += w;
    }
    if (total <= 0) return items.first;
    var r = nextDouble() * total;
    for (var i = 0; i < items.length; i++) {
      final w = (i < weights.length && weights[i].isFinite && weights[i] > 0)
          ? weights[i]
          : 0.0;
      r -= w;
      if (r <= 0) return items[i];
    }
    return items.last;
  }

  /// In-place Fisher-Yates shuffle.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }

  /// Forks an independent deterministic child stream without advancing this one.
  SeededRng fork(String salt) {
    var h = _state;
    for (var i = 0; i < salt.length; i++) {
      h ^= salt.codeUnitAt(i);
      h = _imul32(h | 1, 0x01000193);
    }
    return SeededRng(state: h == 0 ? 1 : h, seedLabel: '$seedLabel:$salt');
  }

  Map<String, dynamic> toJson() => {
        'label': seedLabel,
        'state': state,
      };

  factory SeededRng.fromJson(Map<String, dynamic> j) {
    final label = j['label'] is String ? j['label'] as String : 'BOW50';
    final rawState = j['state'];
    if (rawState is num) {
      return SeededRng(state: rawState.toInt(), seedLabel: label);
    }
    return SeededRng.fromSeedString(label);
  }
}
