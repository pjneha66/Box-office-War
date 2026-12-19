/// Modular Hybrid Cinematic ArtworkEngine (v52.1).
///
/// Architecture:
/// 1. [NeuralArtworkProvider] — Pluggable stub interface (0 MB weights / 0 MB ML
///    runtime bundled after evaluating TinyGAN, Welmia, mini-pixel-art & pxg-tiny;
///    see docs/V52.1-ARTWORK-BENCHMARK.md).
/// 2. [OriginalArtworkLibraryProvider] — Maps all 17 genres to 13 dedicated
///    original, text-free, watermark-free bundled key-art JPEG plates + 4
///    tonally graded hybrid plates (`drama`, `historical`, `crime`, `family`).
/// 3. [CinematicCompositor] — Deterministic visual grading, secondary genre
///    accents, focal crops (`2:3`, `16:9`, `21:9`), marketing stage styling,
///    and franchise palette locks using crisp Flutter typography.
/// 4. [CelebrityIdentity] — Persistent visual traits keyed solely to talent ID.
/// 5. [FranchiseIdentity] — Recognizable crest, color lock, and reboot reset.
/// 6. [ArtworkDeviceManager] & [ArtworkCache] — Battery Saver / Standard /
///    Cinematic tiers + bounded LRU cache + eviction counters.
/// 7. [ArtworkBackgroundQueue] — Bounded async queue preventing UI stalls.
///
/// RNG ISOLATION: Uses FNV-1a 32-bit hashing purely on visual metadata. Never
/// touches `bow_sim` `SeededRng`. Regenerating artwork can NEVER affect gameplay.
library;

import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';

enum ArtworkQualityTier {
  battery('battery', 'Battery Saver'),
  standard('standard', 'Standard'),
  cinematic('cinematic', 'Cinematic');

  const ArtworkQualityTier(this.id, this.label);
  final String id;
  final String label;

  static ArtworkQualityTier fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ArtworkQualityTier.standard,
      );
}

enum ArtworkFormat { poster2x3, thumb16x9, hero21x9 }

class ArtworkEngine {
  ArtworkEngine._();

  static const int bundledNeuralModelBytes = 0;
  static const int bundledMlRuntimeBytes = 0;

  static final NeuralArtworkProvider neuralProvider = NeuralArtworkProvider();
  static final OriginalArtworkLibraryProvider libraryProvider =
      OriginalArtworkLibraryProvider();
  static final ArtworkCache cache = ArtworkCache(maxEntries: 180);
  static final ArtworkDeviceManager deviceManager = ArtworkDeviceManager();
  static final ArtworkBackgroundQueue queue = ArtworkBackgroundQueue(maxConcurrent: 2);

  /// Pure deterministic FNV-1a 32-bit visual hash (completely isolated from sim RNG).
  static int visualSeedFor(String key) {
    var h = 2166136261;
    for (var i = 0; i < key.length; i++) {
      h ^= key.codeUnitAt(i);
      h = (h * 16777619) & 0x7FFFFFFF;
    }
    return h;
  }

  /// Resolves cached compositing recipe for any movie, series, or banner.
  static ArtworkRecipe resolveRecipe({
    required String title,
    required String genreId,
    String secondaryGenreId = '',
    int explicitSeed = 0,
    int franchiseSeed = 0,
    int franchiseRebootIndex = 0,
    String marketingStage = '',
    double qualityScore = 65.0,
    ArtworkFormat format = ArtworkFormat.poster2x3,
  }) {
    final key = '$title|$genreId|$secondaryGenreId|$explicitSeed|$franchiseSeed|$franchiseRebootIndex|$marketingStage|${format.name}';
    final cached = cache.get(key);
    if (cached != null) return cached;

    final seed = explicitSeed != 0 ? (explicitSeed & 0x7FFFFFFF) : visualSeedFor(key);
    final plate = libraryProvider.resolvePlate(genreId, seed: seed);
    final pal = libraryProvider.paletteFor(genreId);
    final secPal = secondaryGenreId.isNotEmpty
        ? libraryProvider.paletteFor(secondaryGenreId)
        : pal;

    // Slight deterministic framing & hue shift so two films of the same genre look distinct!
    final alignX = ((seed % 7) - 3) * 0.08;
    final alignY = switch (format) {
      ArtworkFormat.poster2x3 => -0.15 + ((seed >> 3) % 5 - 2) * 0.06,
      ArtworkFormat.thumb16x9 => -0.25 + ((seed >> 3) % 5 - 2) * 0.08,
      ArtworkFormat.hero21x9 => -0.28 + ((seed >> 4) % 5 - 2) * 0.07,
    };
    final tintAlpha = ((seed >> 6) % 10) / 100.0 + (plate.isHybridFallback ? 0.24 : 0.08);
    final accentTint = franchiseSeed != 0
        ? FranchiseIdentity.fromSeed(franchiseSeed, genreId: genreId, rebootIndex: franchiseRebootIndex).accent
        : Color.lerp(pal.glow, secPal.glow, ((seed >> 8) % 5) * 0.14)!;

    final recipe = ArtworkRecipe(
      cacheKey: key,
      seed: seed,
      assetPath: plate.assetPath,
      isHybridFallback: plate.isHybridFallback,
      palette: pal,
      accentTint: accentTint,
      alignment: Alignment(alignX.clamp(-0.35, 0.35), alignY.clamp(-0.45, 0.25)),
      tintColor: plate.fallbackTint,
      tintAlpha: tintAlpha.clamp(0.06, 0.42),
      flipHorizontal: plate.allowMirror && (seed & 1) == 1,
      zoomScale: 1.0 + ((seed >> 9) % 4) * 0.045,
      stageLabel: _normalizeStageLabel(marketingStage),
      qualityTierScore: qualityScore,
    );
    cache.put(key, recipe);
    return recipe;
  }

  static String _normalizeStageLabel(String s) => switch (s) {
        'project_announcement' => 'ANNOUNCEMENT',
        'casting_announcement' => 'CAST REVEAL',
        'first_look' => 'FIRST LOOK',
        'character_posters' => 'CHARACTER',
        'teaser' => 'TEASER',
        'trailer' => 'TRAILER',
        'final_trailer' => 'FINAL CUT',
        'premiere' => 'PREMIERE',
        'festival_campaign' => 'FESTIVAL',
        'awards' => 'AWARDS',
        _ => '',
      };
}

class NeuralArtworkProvider {
  const NeuralArtworkProvider();
  bool get isAvailable => false;
  String get statusSummary =>
      'Disabled (0 MB): TinyGAN unlicensed/~73MB, Welmia CC-BY-NC-SA/unconditional, '
      'mini-pixel-art & pxg-tiny are 16x16 sprites. Using Hybrid Cinematic Library.';
  Future<String?> generateAsset(String prompt, int seed) async => null;
}

class GenrePalette {
  const GenrePalette({
    required this.top,
    required this.mid,
    required this.bot,
    required this.glow,
    required this.typographySpacing,
  });

  final Color top;
  final Color mid;
  final Color bot;
  final Color glow;
  final double typographySpacing;
}

class GenrePlateSpec {
  const GenrePlateSpec({
    required this.assetPath,
    required this.isHybridFallback,
    required this.fallbackTint,
    this.allowMirror = true,
  });

  final String assetPath;
  final bool isHybridFallback;
  final Color fallbackTint;
  final bool allowMirror;
}

class OriginalArtworkLibraryProvider {
  static const Map<String, String> _dedicatedPlates = {
    'action': 'assets/artwork/genres/action.jpg',
    'adventure': 'assets/artwork/genres/adventure.jpg',
    'animation': 'assets/artwork/genres/animation.jpg',
    'comedy': 'assets/artwork/genres/comedy.jpg',
    'documentary': 'assets/artwork/genres/documentary.jpg',
    'fantasy': 'assets/artwork/genres/fantasy.jpg',
    'horror': 'assets/artwork/genres/horror.jpg',
    'musical': 'assets/artwork/genres/musical.jpg',
    'mystery': 'assets/artwork/genres/mystery.jpg',
    'romance': 'assets/artwork/genres/romance.jpg',
    'scifi': 'assets/artwork/genres/scifi.jpg',
    'sports': 'assets/artwork/genres/sports.jpg',
    'thriller': 'assets/artwork/genres/thriller.jpg',
  };

  /// Maps 13 dedicated plates + 4 tonally graded hybrid fallback plates
  /// (`drama`, `historical`, `crime`, `family`).
  GenrePlateSpec resolvePlate(String genreId, {required int seed}) {
    final g = genreId.toLowerCase();
    final direct = _dedicatedPlates[g];
    if (direct != null) {
      return GenrePlateSpec(
        assetPath: direct,
        isHybridFallback: false,
        fallbackTint: paletteFor(g).mid,
      );
    }
    return switch (g) {
      'drama' => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/romance.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF1A2238),
        ),
      'historical' || 'war' => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/adventure.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF5A3418),
        ),
      'crime' => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/thriller.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF0E2922),
        ),
      'family' => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/animation.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF2B2240),
        ),
      'anime' => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/animation.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF122C4E),
        ),
      _ => const GenrePlateSpec(
          assetPath: 'assets/artwork/genres/documentary.jpg',
          isHybridFallback: true,
          fallbackTint: Color(0xFF1B1917),
        ),
    };
  }

  GenrePalette paletteFor(String genreId) => switch (genreId.toLowerCase()) {
        'action' => const GenrePalette(top: Color(0xFF140D0B), mid: Color(0xFF5E2616), bot: Color(0xFF090707), glow: Color(0xFFFF934D), typographySpacing: 1.4),
        'adventure' => const GenrePalette(top: Color(0xFF11191B), mid: Color(0xFF5C4321), bot: Color(0xFF0A0C0C), glow: Color(0xFFE8B86D), typographySpacing: 1.6),
        'scifi' => const GenrePalette(top: Color(0xFF060E1C), mid: Color(0xFF15385A), bot: Color(0xFF04070E), glow: Color(0xFF63D0FF), typographySpacing: 2.0),
        'horror' => const GenrePalette(top: Color(0xFF0A0E0E), mid: Color(0xFF1F302D), bot: Color(0xFF060708), glow: Color(0xFFD94A56), typographySpacing: 1.8),
        'thriller' => const GenrePalette(top: Color(0xFF071117), mid: Color(0xFF1A3440), bot: Color(0xFF05090D), glow: Color(0xFFE8B45B), typographySpacing: 1.5),
        'romance' => const GenrePalette(top: Color(0xFF1D1014), mid: Color(0xFF5E313C), bot: Color(0xFF0D080A), glow: Color(0xFFFFA5B8), typographySpacing: 0.9),
        'drama' => const GenrePalette(top: Color(0xFF0D111C), mid: Color(0xFF28324C), bot: Color(0xFF080A10), glow: Color(0xFFDAB773), typographySpacing: 1.0),
        'comedy' => const GenrePalette(top: Color(0xFF1F160C), mid: Color(0xFF6C461B), bot: Color(0xFF0E0B07), glow: Color(0xFFFFD166), typographySpacing: 0.7),
        'fantasy' => const GenrePalette(top: Color(0xFF0B1222), mid: Color(0xFF23385A), bot: Color(0xFF070A12), glow: Color(0xFFE0BE6B), typographySpacing: 1.7),
        'animation' || 'anime' => const GenrePalette(top: Color(0xFF0D1D2C), mid: Color(0xFF2C506B), bot: Color(0xFF070F17), glow: Color(0xFFFFB86C), typographySpacing: 1.1),
        'historical' || 'war' => const GenrePalette(top: Color(0xFF1B120C), mid: Color(0xFF57361C), bot: Color(0xFF0B0806), glow: Color(0xFFE3A85E), typographySpacing: 1.9),
        'crime' => const GenrePalette(top: Color(0xFF08100E), mid: Color(0xFF1A302B), bot: Color(0xFF050807), glow: Color(0xFFD99E4E), typographySpacing: 1.5),
        'mystery' => const GenrePalette(top: Color(0xFF0A1118), mid: Color(0xFF203344), bot: Color(0xFF05080C), glow: Color(0xFF8AB8D4), typographySpacing: 1.6),
        'musical' => const GenrePalette(top: Color(0xFF160E24), mid: Color(0xFF472761), bot: Color(0xFF0A0710), glow: Color(0xFFF0C674), typographySpacing: 1.3),
        'sports' => const GenrePalette(top: Color(0xFF080F1D), mid: Color(0xFF1F3862), bot: Color(0xFF05080F), glow: Color(0xFF66B8FF), typographySpacing: 1.8),
        'documentary' => const GenrePalette(top: Color(0xFF0B141A), mid: Color(0xFF284252), bot: Color(0xFF060A0E), glow: Color(0xFFA2C9DC), typographySpacing: 1.1),
        'family' => const GenrePalette(top: Color(0xFF121828), mid: Color(0xFF2D4361), bot: Color(0xFF090D16), glow: Color(0xFFFFCA6D), typographySpacing: 0.9),
        _ => const GenrePalette(top: Color(0xFF121318), mid: Color(0xFF2E313D), bot: Color(0xFF090A0D), glow: Color(0xFFD8B064), typographySpacing: 1.1),
      };
}

class ArtworkRecipe {
  const ArtworkRecipe({
    required this.cacheKey,
    required this.seed,
    required this.assetPath,
    required this.isHybridFallback,
    required this.palette,
    required this.accentTint,
    required this.alignment,
    required this.tintColor,
    required this.tintAlpha,
    required this.flipHorizontal,
    required this.zoomScale,
    required this.stageLabel,
    required this.qualityTierScore,
  });

  final String cacheKey;
  final int seed;
  final String assetPath;
  final bool isHybridFallback;
  final GenrePalette palette;
  final Color accentTint;
  final Alignment alignment;
  final Color tintColor;
  final double tintAlpha;
  final bool flipHorizontal;
  final double zoomScale;
  final String stageLabel;
  final double qualityTierScore;
}

class ArtworkCache {
  ArtworkCache({this.maxEntries = 180});

  final int maxEntries;
  final LinkedHashMap<String, ArtworkRecipe> _map = LinkedHashMap();
  int hits = 0;
  int misses = 0;
  int evictions = 0;

  int get length => _map.length;

  ArtworkRecipe? get(String key) {
    final v = _map.remove(key);
    if (v == null) {
      misses++;
      return null;
    }
    hits++;
    _map[key] = v; // refresh LRU position
    return v;
  }

  void put(String key, ArtworkRecipe value) {
    _map.remove(key);
    while (_map.length >= maxEntries) {
      _map.remove(_map.keys.first);
      evictions++;
    }
    _map[key] = value;
  }

  void clear() {
    _map.clear();
  }
}

class ArtworkDeviceManager {
  String tier = 'mid';
  bool lowRam = false;
  double shaderScale = 0.75;
  int refreshHz = 60;
  ArtworkQualityTier preferred = ArtworkQualityTier.standard;

  void updateFromNative(Map<String, dynamic> info) {
    tier = info['tier'] is String ? info['tier'] as String : tier;
    lowRam = info['lowRam'] == true;
    shaderScale = info['shaderScale'] is num ? (info['shaderScale'] as num).toDouble().clamp(0.4, 1.0) : shaderScale;
    refreshHz = info['refreshHz'] is num ? (info['refreshHz'] as num).toInt() : refreshHz;
    if (lowRam && preferred == ArtworkQualityTier.cinematic) {
      preferred = ArtworkQualityTier.standard;
    }
  }

  ArtworkQualityTier effectiveTier({required bool batterySaver}) {
    if (batterySaver) return ArtworkQualityTier.battery;
    if (lowRam && preferred == ArtworkQualityTier.cinematic) return ArtworkQualityTier.standard;
    return preferred;
  }

  bool allowGrain({required bool batterySaver}) =>
      effectiveTier(batterySaver: batterySaver) == ArtworkQualityTier.cinematic;

  int decodeWidthFor(ArtworkFormat format, {required bool batterySaver}) {
    final t = effectiveTier(batterySaver: batterySaver);
    return switch ((t, format)) {
      (ArtworkQualityTier.battery, ArtworkFormat.poster2x3) => 160,
      (ArtworkQualityTier.battery, ArtworkFormat.thumb16x9) => 220,
      (ArtworkQualityTier.battery, ArtworkFormat.hero21x9) => 360,
      (ArtworkQualityTier.standard, ArtworkFormat.poster2x3) => 280,
      (ArtworkQualityTier.standard, ArtworkFormat.thumb16x9) => 380,
      (ArtworkQualityTier.standard, ArtworkFormat.hero21x9) => 640,
      (ArtworkQualityTier.cinematic, ArtworkFormat.poster2x3) => 420,
      (ArtworkQualityTier.cinematic, ArtworkFormat.thumb16x9) => 560,
      (ArtworkQualityTier.cinematic, ArtworkFormat.hero21x9) => 832,
    };
  }
}

class ArtworkBackgroundQueue {
  ArtworkBackgroundQueue({this.maxConcurrent = 2});
  final int maxConcurrent;
  final Queue<Future<void> Function()> _pending = Queue();
  int _running = 0;

  void enqueue(Future<void> Function() task) {
    if (_pending.length > 32) return; // bounded queue protects memory during fast-forward
    _pending.add(task);
    _drain();
  }

  void _drain() {
    while (_running < maxConcurrent && _pending.isNotEmpty) {
      final job = _pending.removeFirst();
      _running++;
      scheduleMicrotask(() async {
        try {
          await job();
        } finally {
          _running--;
          _drain();
        }
      });
    }
  }
}

/// Persistent fictional celebrity visual identity independent of sim RNG.
class CelebrityIdentity {
  const CelebrityIdentity({
    required this.seed,
    required this.skinColor,
    required this.skinShadow,
    required this.hairColor,
    required this.hairStyle, // 0..11
    required this.faceWidthFactor,
    required this.faceShape, // 0=oval, 1=square, 2=heart, 3=long
    required this.facialHair, // 0=none, 1=stubble, 2=beard, 3=mustache, 4=goatee, 5=none
    required this.hasGlasses,
    required this.attireStyle, // 0..7
    required this.attireColor,
    required this.bgTop,
    required this.bgBot,
    required this.rimColor,
  });

  final int seed;
  final Color skinColor;
  final Color skinShadow;
  final Color hairColor;
  final int hairStyle;
  final double faceWidthFactor;
  final int faceShape;
  final int facialHair;
  final bool hasGlasses;
  final int attireStyle;
  final Color attireColor;
  final Color bgTop;
  final Color bgBot;
  final Color rimColor;

  static CelebrityIdentity derive({
    required int id,
    required String name,
    required int age,
    bool isElite = false,
  }) {
    final s = ArtworkEngine.visualSeedFor('celeb|$id|$name');
    const skins = [
      (Color(0xFFF3CCB0), Color(0xFFD09C7A)),
      (Color(0xFFE7B894), Color(0xFFBF8964)),
      (Color(0xFFD8A078), Color(0xFFAD744F)),
      (Color(0xFFC28358), Color(0xFF935A36)),
      (Color(0xFFA26741), Color(0xFF744226)),
      (Color(0xFF7C4B30), Color(0xFF54301C)),
      (Color(0xFF5F3A26), Color(0xFF3E2315)),
      (Color(0xFFEBC3A4), Color(0xFFC4926D)),
    ];
    final sk = skins[s % skins.length];
    final hairs = age >= 58
        ? const [Color(0xFFD5D4D0), Color(0xFFABA8A0), Color(0xFF706B64)]
        : (age >= 46
            ? const [Color(0xFF423E3A), Color(0xFF6B655E), Color(0xFF2E241E), Color(0xFF594433)]
            : const [
                Color(0xFF1A1513),
                Color(0xFF312016),
                Color(0xFF4E311E),
                Color(0xFF784E2C),
                Color(0xFF9A6D3C),
                Color(0xFF24212B),
              ]);
    const attires = [
      Color(0xFF161820), // tuxedo
      Color(0xFF2E1E1B), // leather / oxblood
      Color(0xFF1A2832), // slate suit
      Color(0xFF281F30), // plum velvet
      Color(0xFF242621), // olive coat
      Color(0xFF342B22), // camel wool
      Color(0xFF1C2C2A), // emerald blazer
      Color(0xFF261D22), // burgundy turtleneck
    ];
    const bgs = [
      (Color(0xFF1B2738), Color(0xFF0A0F18)),
      (Color(0xFF2E1B1E), Color(0xFF100A0C)),
      (Color(0xFF192622), Color(0xFF090F0D)),
      (Color(0xFF251E33), Color(0xFF0C0A14)),
      (Color(0xFF2D2316), Color(0xFF100C08)),
    ];
    final bg = bgs[(s >> 5) % bgs.length];
    return CelebrityIdentity(
      seed: s,
      skinColor: sk.$1,
      skinShadow: sk.$2,
      hairColor: hairs[(s >> 3) % hairs.length],
      hairStyle: (s >> 7) % 12,
      faceWidthFactor: 0.38 + ((s >> 9) % 5) * 0.015,
      faceShape: (s >> 11) % 4,
      facialHair: (s >> 13) % 6,
      hasGlasses: ((s >> 16) % 5) == 0,
      attireStyle: (s >> 18) % 8,
      attireColor: attires[(s >> 20) % attires.length],
      bgTop: bg.$1,
      bgBot: bg.$2,
      rimColor: isElite ? const Color(0xFFD9B061) : const Color(0xFF6FA8D8),
    );
  }
}

/// Consistent visual identity for a movie/series franchise (with reboot reset).
class FranchiseIdentity {
  const FranchiseIdentity({
    required this.seed,
    required this.accent,
    required this.icon,
    required this.letterSpacing,
    required this.isRebootEra,
  });

  final int seed;
  final Color accent;
  final IconData icon;
  final double letterSpacing;
  final bool isRebootEra;

  static FranchiseIdentity fromSeed(
    int franchiseSeed, {
    required String genreId,
    int rebootIndex = 0,
  }) {
    final s = ArtworkEngine.visualSeedFor('fran|$franchiseSeed|$rebootIndex|$genreId');
    const accents = [
      Color(0xFFD8B064),
      Color(0xFF63C5FF),
      Color(0xFFFF7A52),
      Color(0xFFB58CFF),
      Color(0xFF63D99C),
      Color(0xFFF26C86),
    ];
    const icons = [
      Icons.auto_awesome,
      Icons.shield_outlined,
      Icons.public,
      Icons.flare,
      Icons.diamond_outlined,
      Icons.hexagon_outlined,
    ];
    return FranchiseIdentity(
      seed: s,
      accent: accents[s % accents.length],
      icon: icons[(s >> 4) % icons.length],
      letterSpacing: 1.4 + ((s >> 7) % 4) * 0.25,
      isRebootEra: rebootIndex > 0,
    );
  }
}
