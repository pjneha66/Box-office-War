/// Premium Cinematic Design System (v52.1).
///
/// Deep charcoal studio dark theme + refined editorial light theme, restrained
/// gold / cinema-blue / ember accents, high-contrast readable typography with
/// tabular numerals for statistics, and clean surface layering (fewer noisy
/// heavy borders).
library;

import 'package:flutter/material.dart';

@immutable
class BowColors extends ThemeExtension<BowColors> {
  const BowColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.ottAccent,
    required this.gold,
    required this.good,
    required this.warn,
    required this.bad,
    required this.isDark,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color line;
  final Color text;
  final Color muted;
  final Color accent;
  final Color ottAccent;
  final Color gold;
  final Color good;
  final Color warn;
  final Color bad;
  final bool isDark;

  /// Deep charcoal cinematic dark palette (Apple TV+ / Criterion / studio screening room).
  static const dark = BowColors(
    bg: Color(0xFF0A0A0E),
    surface: Color(0xFF13141B),
    surfaceAlt: Color(0xFF1C1E27),
    line: Color(0xFF282B36),
    text: Color(0xFFF3F0E9),
    muted: Color(0xFF9EA2B0),
    accent: Color(0xFFE56742),
    ottAccent: Color(0xFF4CA6FF),
    gold: Color(0xFFD8B064),
    good: Color(0xFF4BC088),
    warn: Color(0xFFEBB04E),
    bad: Color(0xFFE55B61),
    isDark: true,
  );

  /// Refined editorial light palette (trade magazine print edition).
  static const light = BowColors(
    bg: Color(0xFFF4F1EC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEAE5DC),
    line: Color(0xFFD4CCC0),
    text: Color(0xFF181920),
    muted: Color(0xFF606472),
    accent: Color(0xFFC44624),
    ottAccent: Color(0xFF1468B5),
    gold: Color(0xFF9A6B16),
    good: Color(0xFF1E7E53),
    warn: Color(0xFF9C5F0B),
    bad: Color(0xFFB72D32),
    isDark: false,
  );

  @override
  BowColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? line,
    Color? text,
    Color? muted,
    Color? accent,
    Color? ottAccent,
    Color? gold,
    Color? good,
    Color? warn,
    Color? bad,
    bool? isDark,
  }) =>
      BowColors(
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        line: line ?? this.line,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        accent: accent ?? this.accent,
        ottAccent: ottAccent ?? this.ottAccent,
        gold: gold ?? this.gold,
        good: good ?? this.good,
        warn: warn ?? this.warn,
        bad: bad ?? this.bad,
        isDark: isDark ?? this.isDark,
      );

  @override
  BowColors lerp(ThemeExtension<BowColors>? other, double t) {
    if (other is! BowColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BowColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      line: l(line, other.line),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      accent: l(accent, other.accent),
      ottAccent: l(ottAccent, other.ottAccent),
      gold: l(gold, other.gold),
      good: l(good, other.good),
      warn: l(warn, other.warn),
      bad: l(bad, other.bad),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension BowColorsX on BuildContext {
  BowColors get bow => Theme.of(this).extension<BowColors>() ?? BowColors.dark;
}

ThemeData buildAppTheme(BowColors c) {
  final brightness = c.isDark ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: Colors.white,
      secondary: c.ottAccent,
      onSecondary: Colors.white,
      error: c.bad,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.text,
    ),
    extensions: [c],
    dividerColor: c.line,
  );
  const tabular = [FontFeature.tabularFigures()];
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text).copyWith(
      headlineSmall: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: c.text),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: c.text),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.4, color: c.text, fontFeatures: tabular),
      bodySmall: TextStyle(fontSize: 12.2, height: 1.35, color: c.muted, fontFeatures: tabular),
      labelMedium: TextStyle(fontSize: 11.0, fontWeight: FontWeight.w700, letterSpacing: 0.45, color: c.muted, fontFeatures: tabular),
      labelSmall: TextStyle(fontSize: 10.2, fontWeight: FontWeight.w600, letterSpacing: 0.35, color: c.muted, fontFeatures: tabular),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surfaceAlt,
      selectedColor: c.accent.withValues(alpha: 0.22),
      side: BorderSide(color: c.line.withValues(alpha: 0.65), width: 0.7),
      labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.accent, width: 1.4)),
    ),
  );
}
