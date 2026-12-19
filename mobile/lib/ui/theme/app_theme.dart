/// Dual cinematic editorial themes (Dark & Light) with clear hierarchy,
/// high-contrast typography, and reduced-motion support.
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
  final Color accent; // Movie/theatrical ember
  final Color ottAccent; // OTT streaming teal/indigo
  final Color gold;
  final Color good;
  final Color warn;
  final Color bad;
  final bool isDark;

  static const dark = BowColors(
    bg: Color(0xFF0B0908),
    surface: Color(0xFF161210),
    surfaceAlt: Color(0xFF211A16),
    line: Color(0xFF342922),
    text: Color(0xFFF4ECE0),
    muted: Color(0xFFA89886),
    accent: Color(0xFFE8663F),
    ottAccent: Color(0xFF3FA9F5),
    gold: Color(0xFFD9A952),
    good: Color(0xFF52B788),
    warn: Color(0xFFE9A84C),
    bad: Color(0xFFE05A5A),
    isDark: true,
  );

  static const light = BowColors(
    bg: Color(0xFFF6F1E9),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFECE4D7),
    line: Color(0xFFD5C8B5),
    text: Color(0xFF1E1712),
    muted: Color(0xFF6B5D4E),
    accent: Color(0xFFC84620),
    ottAccent: Color(0xFF116DB2),
    gold: Color(0xFF9F6E16),
    good: Color(0xFF237B54),
    warn: Color(0xFF9E620D),
    bad: Color(0xFFB72F2F),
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
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text).copyWith(
      headlineSmall: TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.w700, color: c.text),
      titleLarge: TextStyle(fontFamily: 'serif', fontSize: 18, fontWeight: FontWeight.w700, color: c.text),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.38, color: c.text),
      bodySmall: TextStyle(fontSize: 12, height: 1.35, color: c.muted),
      labelMedium: TextStyle(fontFamily: 'monospace', fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: c.muted),
      labelSmall: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: c.muted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.accent, width: 1.5)),
    ),
  );
}
