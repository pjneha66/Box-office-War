/// Visual language: "Front Page" by default, with Midnight, Noir and Emerald
/// skins available in Settings. Every colour comes from [BowPalette] so a
/// theme change re-skins the whole app live.
library;

import 'package:flutter/material.dart';

@immutable
class BowPalette extends ThemeExtension<BowPalette> {
  const BowPalette({
    required this.ink, required this.ink2, required this.card, required this.card2, required this.line,
    required this.bone, required this.muted, required this.ember, required this.gold, required this.green,
    required this.blue, required this.red, required this.name,
  });

  final Color ink, ink2, card, card2, line, bone, muted, ember, gold, green, blue, red;
  final String name;

  static const frontpage = BowPalette(
    name: 'Front Page', ink: Color(0xFF0C0907), ink2: Color(0xFF120E0B), card: Color(0xFF1B1511), card2: Color(0xFF241C17),
    line: Color(0xFF3B2E25), bone: Color(0xFFF3E8D5), muted: Color(0xFFAD9B86), ember: Color(0xFFE9653D), gold: Color(0xFFD8A657),
    green: Color(0xFF58B58A), blue: Color(0xFF74A2D8), red: Color(0xFFE05B5B),
  );

  static const midnight = BowPalette(
    name: 'Midnight', ink: Color(0xFF070A12), ink2: Color(0xFF0B1020), card: Color(0xFF121A2E), card2: Color(0xFF1A2440),
    line: Color(0xFF2B3A5C), bone: Color(0xFFF1E7CF), muted: Color(0xFF95A3C2), ember: Color(0xFFE6B45A), gold: Color(0xFFF0C978),
    green: Color(0xFF59C3A5), blue: Color(0xFF77A9FF), red: Color(0xFFF06A7A),
  );

  static const noir = BowPalette(
    name: 'Noir', ink: Color(0xFF050505), ink2: Color(0xFF0B0B0B), card: Color(0xFF151515), card2: Color(0xFF1F1F1F),
    line: Color(0xFF3A3A3A), bone: Color(0xFFF5F0E6), muted: Color(0xFFA7A196), ember: Color(0xFFE03B2F), gold: Color(0xFFC9B27C),
    green: Color(0xFF65B88A), blue: Color(0xFF8BA7C7), red: Color(0xFFE03B2F),
  );

  static const emerald = BowPalette(
    name: 'Emerald', ink: Color(0xFF06100C), ink2: Color(0xFF0A1812), card: Color(0xFF11241C), card2: Color(0xFF183329),
    line: Color(0xFF2C5141), bone: Color(0xFFF0E9D8), muted: Color(0xFF9CB5A6), ember: Color(0xFFE7B45B), gold: Color(0xFFE7C36F),
    green: Color(0xFF73D6A3), blue: Color(0xFF7EB7D9), red: Color(0xFFE26F62),
  );

  static BowPalette byId(String id) => switch (id) { 'midnight' => midnight, 'noir' => noir, 'emerald' => emerald, _ => frontpage };

  @override
  BowPalette copyWith({Color? ink, Color? ink2, Color? card, Color? card2, Color? line, Color? bone, Color? muted, Color? ember, Color? gold, Color? green, Color? blue, Color? red, String? name}) {
    return BowPalette(
      ink: ink ?? this.ink, ink2: ink2 ?? this.ink2, card: card ?? this.card, card2: card2 ?? this.card2, line: line ?? this.line,
      bone: bone ?? this.bone, muted: muted ?? this.muted, ember: ember ?? this.ember, gold: gold ?? this.gold, green: green ?? this.green,
      blue: blue ?? this.blue, red: red ?? this.red, name: name ?? this.name,
    );
  }

  @override
  BowPalette lerp(ThemeExtension<BowPalette>? other, double t) {
    if (other is! BowPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return BowPalette(
      ink: c(ink, other.ink), ink2: c(ink2, other.ink2), card: c(card, other.card), card2: c(card2, other.card2), line: c(line, other.line),
      bone: c(bone, other.bone), muted: c(muted, other.muted), ember: c(ember, other.ember), gold: c(gold, other.gold), green: c(green, other.green),
      blue: c(blue, other.blue), red: c(red, other.red), name: t < 0.5 ? name : other.name,
    );
  }
}

extension BowThemeX on BuildContext {
  BowPalette get pal => Theme.of(this).extension<BowPalette>() ?? BowPalette.frontpage;
}

ThemeData buildBowTheme(BowPalette p) {
  const serif = 'serif';
  const mono = 'monospace';
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: p.ink,
    canvasColor: p.ink,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: ColorScheme.dark(
      primary: p.ember, onPrimary: p.ink, secondary: p.gold, onSecondary: p.ink, surface: p.card, onSurface: p.bone,
      error: p.red, outline: p.line, surfaceContainerHighest: p.card2,
    ),
    extensions: [p],
    dividerColor: p.line,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.ember, selectionColor: p.ember.withValues(alpha: 0.3)),
  );
  final text = base.textTheme.apply(bodyColor: p.bone, displayColor: p.bone).copyWith(
    displayLarge: TextStyle(fontFamily: serif, fontSize: 38, height: 1.02, fontWeight: FontWeight.w600, color: p.bone, letterSpacing: -0.6),
    displayMedium: TextStyle(fontFamily: serif, fontSize: 30, height: 1.05, fontWeight: FontWeight.w600, color: p.bone, letterSpacing: -0.4),
    headlineMedium: TextStyle(fontFamily: serif, fontSize: 24, height: 1.12, fontWeight: FontWeight.w600, color: p.bone),
    headlineSmall: TextStyle(fontFamily: serif, fontSize: 20, height: 1.15, fontWeight: FontWeight.w600, color: p.bone),
    titleLarge: TextStyle(fontFamily: serif, fontSize: 18, height: 1.2, fontWeight: FontWeight.w600, color: p.bone),
    titleMedium: TextStyle(fontSize: 15, height: 1.25, fontWeight: FontWeight.w700, color: p.bone),
    titleSmall: TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w700, color: p.bone, letterSpacing: 0.2),
    bodyLarge: TextStyle(fontSize: 15, height: 1.42, color: p.bone),
    bodyMedium: TextStyle(fontSize: 13.5, height: 1.42, color: p.bone),
    bodySmall: TextStyle(fontSize: 12, height: 1.38, color: p.muted),
    labelLarge: TextStyle(fontSize: 13, height: 1.1, fontWeight: FontWeight.w700, color: p.bone, letterSpacing: 0.2),
    labelMedium: TextStyle(fontFamily: mono, fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: p.muted, letterSpacing: 0.8),
    labelSmall: TextStyle(fontFamily: mono, fontSize: 10, height: 1.2, fontWeight: FontWeight.w600, color: p.muted, letterSpacing: 0.9),
  );
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, foregroundColor: p.bone, titleTextStyle: text.titleLarge),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.card, modalBackgroundColor: p.card, surfaceTintColor: Colors.transparent, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
    dialogTheme: DialogThemeData(backgroundColor: p.card, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    snackBarTheme: SnackBarThemeData(backgroundColor: p.bone, contentTextStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 13.5), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: p.ink2, hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.65)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ember, width: 1.6)),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: p.ember, inactiveTrackColor: p.line, thumbColor: p.bone, overlayColor: p.ember.withValues(alpha: 0.15), trackHeight: 3, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9)),
    switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.ink : p.muted), trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.ember : p.card2), trackOutlineColor: WidgetStateProperty.all(p.line)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.ember, linearTrackColor: p.line, circularTrackColor: p.line),
  );
}
