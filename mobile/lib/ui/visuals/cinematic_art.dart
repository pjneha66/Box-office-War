/// Premium Hybrid Cinematic Artwork Widgets (v52.1).
///
/// Powered by [ArtworkEngine] + 13 bundled original key-art plates + 4 graded
/// hybrid plates + persistent [CelebrityIdentity] portraits + [FranchiseIdentity]
/// crests + geometric [CompanyLogoMark] emblems.
///
/// Zero external network requests, zero copyrighted posters, zero real faces,
/// crisp Flutter typography (never baked into raster images), and RNG isolation.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'artwork_engine.dart';

/// Shared composited plate renderer with focal crop, tonal grading, optional
/// 35mm grain, and clean fallback gradient for headless tests.
class _CompositedPlate extends StatelessWidget {
  const _CompositedPlate({
    required this.recipe,
    required this.format,
    this.batterySaver = false,
  });

  final ArtworkRecipe recipe;
  final ArtworkFormat format;
  final bool batterySaver;

  @override
  Widget build(BuildContext context) {
    final decodeW = ArtworkEngine.deviceManager.decodeWidthFor(
      format,
      batterySaver: batterySaver,
    );
    final showGrain = !batterySaver && ArtworkEngine.deviceManager.allowGrain(batterySaver: batterySaver);

    Widget img = Image.asset(
      recipe.assetPath,
      fit: BoxFit.cover,
      alignment: recipe.alignment,
      cacheWidth: decodeW,
      filterQuality: batterySaver ? FilterQuality.low : FilterQuality.medium,
      errorBuilder: (_, __, ___) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [recipe.palette.top, recipe.palette.mid, recipe.palette.bot],
          ),
        ),
      ),
    );
    if (recipe.flipHorizontal) {
      img = Transform.flip(flipX: true, child: img);
    }
    if (recipe.zoomScale > 1.005) {
      img = Transform.scale(scale: recipe.zoomScale, alignment: recipe.alignment, child: img);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        img,
        // Deterministic genre / franchise tonal color grade
        DecoratedBox(
          decoration: BoxDecoration(
            color: recipe.tintColor.withValues(alpha: recipe.tintAlpha),
          ),
        ),
        // Subtle atmospheric rim highlight + deep bottom readability scrim
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.22),
                Colors.transparent,
                Colors.black.withValues(alpha: 0.35),
                Colors.black.withValues(alpha: 0.88),
              ],
              stops: const [0.0, 0.36, 0.65, 1.0],
            ),
          ),
        ),
        if (showGrain)
          IgnorePointer(
            child: CustomPaint(painter: _FilmGrainPainter(seed: recipe.seed)),
          ),
      ],
    );
  }
}

class _FilmGrainPainter extends CustomPainter {
  const _FilmGrainPainter({required this.seed});
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed ^ 0x5A3C);
    final p = Paint()..color = Colors.white.withValues(alpha: 0.045);
    for (var i = 0; i < 65; i++) {
      final dx = rng.nextDouble() * size.width;
      final dy = rng.nextDouble() * size.height;
      canvas.drawRect(Rect.fromLTWH(dx, dy, 1.2, 1.2), p);
    }
  }

  @override
  bool shouldRepaint(covariant _FilmGrainPainter old) => old.seed != seed;
}

class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.title,
    required this.genreId,
    this.secondaryGenreId = '',
    this.subtitle = '',
    this.badge = '',
    this.rating = '',
    this.marketingStage = '',
    this.franchiseSeed = 0,
    this.franchiseRebootIndex = 0,
    this.score,
    this.seed = 0,
    this.width = 104,
    this.height = 152,
    this.batterySaver = false,
    this.onTap,
  });

  final String title;
  final String genreId;
  final String secondaryGenreId;
  final String subtitle;
  final String badge;
  final String rating;
  final String marketingStage;
  final int franchiseSeed;
  final int franchiseRebootIndex;
  final double? score;
  final int seed;
  final double width;
  final double height;
  final bool batterySaver;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final recipe = ArtworkEngine.resolveRecipe(
      title: title,
      genreId: genreId,
      secondaryGenreId: secondaryGenreId,
      explicitSeed: seed,
      franchiseSeed: franchiseSeed,
      franchiseRebootIndex: franchiseRebootIndex,
      marketingStage: marketingStage,
      qualityScore: score ?? 65.0,
      format: ArtworkFormat.poster2x3,
    );
    final displayBadge = badge.isNotEmpty ? badge : recipe.stageLabel;

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CompositedPlate(
              recipe: recipe,
              format: ArtworkFormat.poster2x3,
              batterySaver: batterySaver,
            ),
            // Thin gold/accent edge sheen
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.7,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (displayBadge.isNotEmpty)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              displayBadge.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 7.4,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: recipe.accentTint,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      if (score != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${score!.round()}',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: score! >= 72
                                  ? const Color(0xFF5EE09E)
                                  : (score! >= 52 ? const Color(0xFFFFCF6E) : const Color(0xFFFF7A7A)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (rating.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        rating,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: (width * 0.118).clamp(10.0, 16.5),
                      height: 1.06,
                      fontWeight: FontWeight.w800,
                      letterSpacing: recipe.palette.typographySpacing * 0.2,
                      color: const Color(0xFFF7F4EE),
                      shadows: const [Shadow(color: Colors.black87, blurRadius: 5)],
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 8.2,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: card),
    );
  }
}

/// True 16:9 widescreen streaming key-art card (focal-cropped plate + horizontal scrim).
class SeriesArtworkCard extends StatelessWidget {
  const SeriesArtworkCard({
    super.key,
    required this.title,
    required this.genreId,
    required this.meta,
    this.isOriginal = false,
    this.badge = '',
    this.progress,
    this.seed = 0,
    this.width = 216,
    this.height = 122,
    this.batterySaver = false,
    this.onTap,
  });

  final String title;
  final String genreId;
  final String meta;
  final bool isOriginal;
  final String badge;
  final double? progress;
  final int seed;
  final double width;
  final double height;
  final bool batterySaver;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final recipe = ArtworkEngine.resolveRecipe(
      title: title,
      genreId: genreId,
      explicitSeed: seed,
      format: ArtworkFormat.thumb16x9,
    );
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _CompositedPlate(
                  recipe: recipe,
                  format: ArtworkFormat.thumb16x9,
                  batterySaver: batterySaver,
                ),
                // Left-to-right readability vignette for widescreen titles
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: isOriginal ? recipe.accentTint : Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isOriginal ? 'ORIGINAL' : 'LICENSED',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: isOriginal ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                          if (badge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.60),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: recipe.accentTint),
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFF9F6F0),
                          shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.8, color: Colors.white.withValues(alpha: 0.80)),
                      ),
                      if (progress != null) ...[
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress!.clamp(0.0, 1.0),
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            color: recipe.accentTint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-bleed 21:9 / tall cinematic Hero Banner replacing chart shaders on OTT & Detail views.
class HeroBannerArtwork extends StatelessWidget {
  const HeroBannerArtwork({
    super.key,
    required this.title,
    required this.genreId,
    this.seed = 0,
    this.height = 220,
    this.batterySaver = false,
    this.child,
  });

  final String title;
  final String genreId;
  final int seed;
  final double height;
  final bool batterySaver;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final recipe = ArtworkEngine.resolveRecipe(
      title: title,
      genreId: genreId,
      explicitSeed: seed,
      format: ArtworkFormat.hero21x9,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CompositedPlate(
              recipe: recipe,
              format: ArtworkFormat.hero21x9,
              batterySaver: batterySaver,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.86),
                  ],
                ),
              ),
            ),
            if (child != null) child!,
          ],
        ),
      ),
    );
  }
}

/// Layered persistent fictional celebrity portrait driven strictly by [CelebrityIdentity].
class CelebrityPortrait extends StatelessWidget {
  const CelebrityPortrait({
    super.key,
    required this.name,
    required this.id,
    this.age = 34,
    this.starPower = 2.0,
    this.awards = 0,
    this.size = 44,
  });

  final String name;
  final int id;
  final int age;
  final double starPower;
  final int awards;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isElite = starPower >= 5.5 || awards > 0;
    final identity = CelebrityIdentity.derive(
      id: id,
      name: name,
      age: age,
      isElite: isElite,
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isElite ? const Color(0xFFD8B064) : Colors.white.withValues(alpha: 0.20),
          width: isElite ? 1.8 : 0.9,
        ),
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _CelebrityPainter(identity: identity, age: age, isElite: isElite),
        ),
      ),
    );
  }
}

class _CelebrityPainter extends CustomPainter {
  const _CelebrityPainter({
    required this.identity,
    required this.age,
    required this.isElite,
  });

  final CelebrityIdentity identity;
  final int age;
  final bool isElite;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Studio key/fill radial backdrop
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.32, -0.35),
          radius: 1.05,
          colors: [identity.bgTop, identity.bgBot],
        ).createShader(rect),
    );

    // Subtle rim-light halo
    canvas.drawCircle(
      Offset(w * 0.56, h * 0.42),
      w * 0.36,
      Paint()..color = identity.rimColor.withValues(alpha: isElite ? 0.24 : 0.12),
    );

    // Shoulders & wardrobe cut
    final shoulderRect = Rect.fromCenter(center: Offset(w * 0.5, h * 0.96), width: w * 0.86, height: h * 0.56);
    canvas.drawOval(shoulderRect, Paint()..color = identity.attireColor);
    // Shirt collar / lapel V
    final collarPath = Path()
      ..moveTo(w * 0.38, h * 0.72)
      ..lineTo(w * 0.5, h * 0.92)
      ..lineTo(w * 0.62, h * 0.72)
      ..close();
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = (identity.attireStyle % 2 == 0)
            ? const Color(0xFFEAE7E1).withValues(alpha: 0.85)
            : Color.lerp(identity.attireColor, Colors.white, 0.18)!,
    );

    // Neck + chin shadow
    canvas.drawRect(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.69), width: w * 0.16, height: h * 0.15),
      Paint()..color = identity.skinShadow,
    );

    // Ears
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.30, h * 0.48), width: w * 0.08, height: h * 0.12),
      Paint()..color = identity.skinShadow,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.70, h * 0.48), width: w * 0.08, height: h * 0.12),
      Paint()..color = identity.skinShadow,
    );

    // Head with directional skin key light
    final fw = identity.faceWidthFactor;
    final headRect = Rect.fromCenter(center: Offset(w * 0.5, h * 0.46), width: w * fw, height: h * 0.46);
    canvas.drawOval(
      headRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [identity.skinColor, identity.skinShadow],
        ).createShader(headRect),
    );

    // Hair styles (0..11 silhouette family)
    final hp = Paint()..color = identity.hairColor;
    switch (identity.hairStyle % 6) {
      case 0: // classic swept cap
        canvas.drawArc(headRect.inflate(w * 0.03), math.pi * 0.96, math.pi * 1.08, true, hp);
        break;
      case 1: // shoulder length / layered
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.30), width: w * 0.48, height: h * 0.24), hp);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.30, h * 0.50), width: w * 0.12, height: h * 0.34), hp);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.70, h * 0.50), width: w * 0.12, height: h * 0.34), hp);
        break;
      case 2: // cropped modern
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.27), width: w * 0.42, height: h * 0.18), hp);
        break;
      case 3: // side part volume
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.47, h * 0.28), width: w * 0.46, height: h * 0.22), hp);
        canvas.drawCircle(Offset(w * 0.63, h * 0.30), w * 0.10, hp);
        break;
      case 4: // curly/afro halo
        canvas.drawCircle(Offset(w * 0.5, h * 0.36), w * 0.25, hp);
        canvas.drawOval(headRect, Paint()..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [identity.skinColor, identity.skinShadow],
        ).createShader(headRect));
        break;
      default: // slicked back / mature hairline
        canvas.drawArc(headRect.deflate(w * 0.005), math.pi * 1.06, math.pi * 0.88, true, hp);
        break;
    }

    // Subtle beard / stubble / mustache
    if (identity.facialHair == 2 || identity.facialHair == 4) {
      final fp = Paint()..color = identity.hairColor.withValues(alpha: identity.facialHair == 2 ? 0.72 : 0.50);
      canvas.drawArc(headRect.shift(Offset(0, h * 0.03)), 0.18 * math.pi, 0.64 * math.pi, false, fp);
    } else if (identity.facialHair == 1) {
      canvas.drawArc(
        headRect.shift(Offset(0, h * 0.02)),
        0.22 * math.pi,
        0.56 * math.pi,
        false,
        Paint()..color = identity.hairColor.withValues(alpha: 0.24),
      );
    } else if (identity.facialHair == 3) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.555), width: w * 0.14, height: h * 0.03),
        Paint()..color = identity.hairColor.withValues(alpha: 0.80),
      );
    }

    // Brows, eyes, specular iris catchlight, nose shadow, lips
    final darkInk = Paint()..color = const Color(0xFF1B1412);
    final browP = Paint()
      ..color = identity.hairColor.withValues(alpha: 0.85)
      ..strokeWidth = (w * 0.024).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.38, h * 0.415), Offset(w * 0.455, h * 0.410), browP);
    canvas.drawLine(Offset(w * 0.545, h * 0.410), Offset(w * 0.62, h * 0.415), browP);

    canvas.drawCircle(Offset(w * 0.42, h * 0.46), w * 0.026, darkInk);
    canvas.drawCircle(Offset(w * 0.58, h * 0.46), w * 0.026, darkInk);
    canvas.drawCircle(Offset(w * 0.428, h * 0.452), w * 0.008, Paint()..color = Colors.white70);
    canvas.drawCircle(Offset(w * 0.588, h * 0.452), w * 0.008, Paint()..color = Colors.white70);

    // Nose bridge subtle shadow
    canvas.drawLine(
      Offset(w * 0.5, h * 0.465),
      Offset(w * 0.495, h * 0.525),
      Paint()
        ..color = identity.skinShadow.withValues(alpha: 0.65)
        ..strokeWidth = (w * 0.018).clamp(0.8, 1.8)
        ..strokeCap = StrokeCap.round,
    );

    // Mouth / slight confident expression
    canvas.drawLine(
      Offset(w * 0.45, h * 0.585),
      Offset(w * 0.55, h * 0.582),
      Paint()
        ..color = Color.lerp(identity.skinShadow, const Color(0xFF8B3E3E), 0.55)!
        ..strokeWidth = (w * 0.02).clamp(0.9, 1.8)
        ..strokeCap = StrokeCap.round,
    );

    if (identity.hasGlasses) {
      final gp = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.022).clamp(0.9, 1.6)
        ..color = const Color(0xFFD8B064).withValues(alpha: 0.85);
      canvas.drawCircle(Offset(w * 0.42, h * 0.46), w * 0.068, gp);
      canvas.drawCircle(Offset(w * 0.58, h * 0.46), w * 0.068, gp);
      canvas.drawLine(Offset(w * 0.488, h * 0.46), Offset(w * 0.512, h * 0.46), gp);
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrityPainter old) =>
      old.identity.seed != identity.seed || old.age != age || old.isElite != isElite;
}

/// Geometric studio / streaming platform emblem + monogram (no flat plain squares).
class CompanyLogoMark extends StatelessWidget {
  const CompanyLogoMark({
    super.key,
    required this.name,
    required this.id,
    this.isStreamer = false,
    this.size = 38,
  });

  final String name;
  final String id;
  final bool isStreamer;
  final double size;

  @override
  Widget build(BuildContext context) {
    final h = ArtworkEngine.visualSeedFor('$id|$name');
    final colors = isStreamer
        ? const [Color(0xFF1474C4), Color(0xFF6B2EB8), Color(0xFF0E8F80), Color(0xFFC23069)]
        : const [Color(0xFFC94B2D), Color(0xFFB5862A), Color(0xFF28695B), Color(0xFF425478)];
    final base = colors[h % colors.length];
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final mono = words.length >= 2
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : (name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase());

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, Color.lerp(base, Colors.black, 0.56)!],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 0.8),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _EmblemPainter(seed: h, isStreamer: isStreamer)),
          Center(
            child: Text(
              mono,
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
                color: const Color(0xFFFBF8F2),
                shadows: const [Shadow(color: Colors.black54, blurRadius: 3)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter({required this.seed, required this.isStreamer});
  final int seed;
  final bool isStreamer;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.24);
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    if (isStreamer) {
      // Subtle play-aperture arc
      canvas.drawCircle(Offset(cx, cy), size.width * 0.38, p);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: size.width * 0.45),
        -0.7 + (seed % 3) * 0.4,
        1.9,
        false,
        p,
      );
    } else {
      // Subtle geometric studio frame/starburst ring
      final r = size.width * 0.38;
      canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: r * 1.9, height: r * 1.9), p);
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter old) =>
      old.seed != seed || old.isStreamer != isStreamer;
}

/// Persistent visual identity badge & locked accent bar for Franchises.
class FranchiseEmblem extends StatelessWidget {
  const FranchiseEmblem({
    super.key,
    required this.name,
    required this.genreId,
    required this.seed,
    this.rebootIndex = 0,
    this.entriesCount = 0,
  });

  final String name;
  final String genreId;
  final int seed;
  final int rebootIndex;
  final int entriesCount;

  @override
  Widget build(BuildContext context) {
    final fid = FranchiseIdentity.fromSeed(seed, genreId: genreId, rebootIndex: rebootIndex);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: fid.accent.withValues(alpha: 0.16),
            border: Border.all(color: fid.accent.withValues(alpha: 0.65), width: 1.0),
          ),
          child: Icon(fid.icon, color: fid.accent, size: 18),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: fid.letterSpacing,
                  color: fid.accent,
                ),
              ),
              Text(
                '${entriesCount} film(s)${fid.isRebootEra ? ' · REBOOT ERA' : ''}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class InteractiveBarChart extends StatefulWidget {
  const InteractiveBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.color,
    this.height = 128,
    this.unitPrefix = '',
    this.unitSuffix = '',
    this.emptyText = 'No chart data yet',
  });

  final List<double> values;
  final List<String> labels;
  final Color color;
  final double height;
  final String unitPrefix;
  final String unitSuffix;
  final String emptyText;

  @override
  State<InteractiveBarChart> createState() => _InteractiveBarChartState();
}

class _InteractiveBarChartState extends State<InteractiveBarChart> {
  int? _sel;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final vals = widget.values;
    if (vals.isEmpty) {
      return Container(
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(widget.emptyText, style: Theme.of(context).textTheme.bodySmall),
      );
    }
    final maxV = vals.reduce(math.max).clamp(0.01, double.infinity);
    final selIdx = _sel != null && _sel! < vals.length ? _sel! : null;
    return Container(
      height: widget.height,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              selIdx != null
                  ? '${selIdx < widget.labels.length ? widget.labels[selIdx] : '#${selIdx + 1}'}: ${widget.unitPrefix}${vals[selIdx].toStringAsFixed(1)}${widget.unitSuffix}'
                  : 'Peak: ${widget.unitPrefix}${maxV.toStringAsFixed(1)}${widget.unitSuffix}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: selIdx != null ? widget.color : c.muted),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  final i = ((d.localPosition.dx / box.maxWidth) * vals.length).floor().clamp(0, vals.length - 1);
                  setState(() => _sel = i);
                },
                onHorizontalDragUpdate: (d) {
                  final i = ((d.localPosition.dx / box.maxWidth) * vals.length).floor().clamp(0, vals.length - 1);
                  setState(() => _sel = i);
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < vals.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: FractionallySizedBox(
                            heightFactor: (vals[i] / maxV).clamp(0.04, 1.0),
                            alignment: Alignment.bottomCenter,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: selIdx == i
                                    ? c.gold
                                    : widget.color.withValues(alpha: selIdx == null ? 0.85 : 0.45),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MilestoneCelebration extends StatelessWidget {
  const MilestoneCelebration({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.emoji_events_rounded,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [c.gold.withValues(alpha: 0.22), c.accent.withValues(alpha: 0.14)],
        ),
        border: Border.all(color: c.gold.withValues(alpha: 0.72), width: 1.0),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.gold, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: c.gold)),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
