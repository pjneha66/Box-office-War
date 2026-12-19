/// Safe numeric helpers that prevent NaN, Infinity, negative zeros, and
/// floating-point drift across 50+ simulated years.
library;

import 'dart:math' as math;

class SimMath {
  SimMath._();

  static double finiteOr(double v, [double fallback = 0.0]) =>
      v.isFinite ? v : fallback;

  static double clamp(double v, double lo, double hi) {
    final x = finiteOr(v, lo);
    if (x < lo) return lo;
    if (x > hi) return hi;
    return x;
  }

  static int clampInt(int v, int lo, int hi) =>
      v < lo ? lo : (v > hi ? hi : v);

  static double min(num a, num b) =>
      a <= b ? a.toDouble() : b.toDouble();

  static double max(num a, num b) =>
      a >= b ? a.toDouble() : b.toDouble();

  static double round1(double v) {
    if (!v.isFinite) return 0.0;
    final r = (v * 10.0).roundToDouble() / 10.0;
    return r == 0.0 ? 0.0 : r;
  }

  static double round2(double v) {
    if (!v.isFinite) return 0.0;
    final r = (v * 100.0).roundToDouble() / 100.0;
    return r == 0.0 ? 0.0 : r;
  }

  static double round4(double v) {
    if (!v.isFinite) return 0.0;
    final r = (v * 10000.0).roundToDouble() / 10000.0;
    return r == 0.0 ? 0.0 : r;
  }

  static double safeDiv(double num, double den, [double fallback = 0.0]) {
    if (!num.isFinite || !den.isFinite || den == 0.0) return fallback;
    final res = num / den;
    return res.isFinite ? res : fallback;
  }

  static double powSafe(double base, num exp) {
    if (!base.isFinite || !exp.isFinite) return 0.0;
    if (base < 0 && exp != exp.round()) return 0.0;
    final r = math.pow(base, exp).toDouble();
    return r.isFinite ? r : 0.0;
  }

  static double log10(double x) {
    if (!x.isFinite || x <= 0) return 0.0;
    return math.log(x) / math.ln10;
  }

  /// Smooth diminishing-returns curve: linear up to [knee], then log-tapered.
  static double saturate(double value, double knee, double slope) {
    final v = finiteOr(value, 0.0);
    if (v <= 0) return 0.0;
    if (v <= knee) return v;
    return knee + log10(1.0 + (v - knee)) * slope;
  }

  /// Logistic curve mapping x into (0, 1).
  static double sigmoid(double x) {
    final c = clamp(x, -20.0, 20.0);
    return 1.0 / (1.0 + math.exp(-c));
  }

  /// Linearly interpolates [a] → [b] by clamped [t] in [0, 1].
  static double lerp(double a, double b, double t) =>
      a + (b - a) * clamp(t, 0.0, 1.0);

  /// Formats money (stored in $millions) cleanly for human logs and reports.
  static String formatMoney(double m) {
    final v = finiteOr(m, 0.0);
    final abs = v.abs();
    final sign = v < -0.005 ? '-' : '';
    if (abs >= 1000.0) {
      return '$sign\$${(abs / 1000.0).toStringAsFixed(2)}B';
    }
    if (abs >= 100.0) {
      return '$sign\$${abs.toStringAsFixed(1)}M';
    }
    return '$sign\$${abs.toStringAsFixed(2)}M';
  }

  /// Formats subscriber / viewer counts stored in millions.
  static String formatMillions(double m) {
    final v = finiteOr(m, 0.0);
    final abs = v.abs();
    if (abs >= 1000.0) return '${(v / 1000.0).toStringAsFixed(2)}B';
    if (abs >= 1.0) return '${v.toStringAsFixed(2)}M';
    final k = v * 1000.0;
    if (k.abs() >= 1.0) return '${k.toStringAsFixed(0)}K';
    return '${(v * 1000000.0).round()}';
  }

  /// Lightweight deterministic FNV-1a 32-bit checksum for save corruption checks.
  static String fnv1aHex(String input) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
