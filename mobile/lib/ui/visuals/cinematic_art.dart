/// Original, offline, deterministic procedural cinema artwork library:
/// - `MoviePosterCard`: 2:3 theatrical poster art seeded by title/genre/ID
/// - `SeriesArtworkCard`: 16:9 streaming key art for series & OTT catalog
/// - `CelebrityPortrait`: studio-lit stylized fictional celebrity avatars
/// - `CompanyLogoMark`: geometric studio/streamer/agency emblem + monogram
/// - `InteractiveBarChart`: labeled tap/drag bar chart for daily collections & drop-offs
/// - `MilestoneCelebration`: animated celebratory gold laurel/confetti banner
///
/// Zero external network requests, zero copyrighted images, minimal APK footprint.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

int _stableHash(String s) {
  var h = 2166136261;
  for (var i = 0; i < s.length; i++) {
    h ^= s.codeUnitAt(i);
    h = (h * 16777619) & 0x7FFFFFFF;
  }
  return h;
}

({Color top, Color mid, Color bot, Color glow}) _genrePalette(String genreId) {
  return switch (genreId) {
    'action' => (
        top: const Color(0xFF1F110B),
        mid: const Color(0xFF6B2414),
        bot: const Color(0xFF120906),
        glow: const Color(0xFFFF8C42),
      ),
    'scifi' => (
        top: const Color(0xFF061024),
        mid: const Color(0xFF163D6E),
        bot: const Color(0xFF040914),
        glow: const Color(0xFF4FD1FF),
      ),
    'horror' => (
        top: const Color(0xFF140608),
        mid: const Color(0xFF4A0D16),
        bot: const Color(0xFF090304),
        glow: const Color(0xFFE03E52),
      ),
    'thriller' => (
        top: const Color(0xFF0B161C),
        mid: const Color(0xFF1E3B42),
        bot: const Color(0xFF070E12),
        glow: const Color(0xFFE6B055),
      ),
    'romance' => (
        top: const Color(0xFF220E18),
        mid: const Color(0xFF702C49),
        bot: const Color(0xFF14070D),
        glow: const Color(0xFFFF9AB3),
      ),
    'comedy' => (
        top: const Color(0xFF241606),
        mid: const Color(0xFF8C4E12),
        bot: const Color(0xFF160D04),
        glow: const Color(0xFFFFCE5C),
      ),
    'animation' || 'family' => (
        top: const Color(0xFF0D2036),
        mid: const Color(0xFF1F5D78),
        bot: const Color(0xFF0B1726),
        glow: const Color(0xFF7CE8A5),
      ),
    'fantasy' => (
        top: const Color(0xFF111A14),
        mid: const Color(0xFF264D3E),
        bot: const Color(0xFF090F0B),
        glow: const Color(0xFFD9B45A),
      ),
    'musical' => (
        top: const Color(0xFF1B0E2A),
        mid: const Color(0xFF5A2575),
        bot: const Color(0xFF0F0817),
        glow: const Color(0xFFF68BFF),
      ),
    _ => (
        top: const Color(0xFF191512),
        mid: const Color(0xFF473729),
        bot: const Color(0xFF0E0B09),
        glow: const Color(0xFFDDB061),
      ),
  };
}

class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.title,
    required this.genreId,
    this.subtitle = '',
    this.badge = '',
    this.rating = '',
    this.score,
    this.seed = 0,
    this.width = 104,
    this.height = 152,
    this.onTap,
  });

  final String title;
  final String genreId;
  final String subtitle;
  final String badge;
  final String rating;
  final double? score;
  final int seed;
  final double width;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = _genrePalette(genreId);
    final h = _stableHash('$title|$genreId|$seed');
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _PosterPainter(palette: pal, seed: h, genreId: genreId),
            ),
            Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (badge.isNotEmpty)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.58),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: pal.glow.withValues(alpha: 0.7), width: 0.6),
                            ),
                            child: Text(
                              badge.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                                color: pal.glow,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      if (score != null && score! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${score!.round()}',
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    title.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: width < 85 ? 10.0 : 12.2,
                      height: 1.08,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: const Color(0xFFF9F1E4),
                      shadows: [Shadow(color: Colors.black.withValues(alpha: 0.9), blurRadius: 6)],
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
                        color: pal.glow.withValues(alpha: 0.95),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (rating.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white54, width: 0.6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(rating, style: const TextStyle(fontSize: 6.5, color: Colors.white70)),
                        ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 1.2,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ],
                  ),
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
      child: InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: card),
    );
  }
}

class _PosterPainter extends CustomPainter {
  _PosterPainter({required this.palette, required this.seed, required this.genreId});
  final ({Color top, Color mid, Color bot, Color glow}) palette;
  final int seed;
  final String genreId;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rng = math.Random(seed);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.top, palette.mid, palette.bot],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect),
    );

    // Focal cinematic glow orb
    final cx = size.width * (0.28 + rng.nextDouble() * 0.44);
    final cy = size.height * (0.26 + rng.nextDouble() * 0.24);
    canvas.drawCircle(
      Offset(cx, cy),
      size.width * 0.58,
      Paint()
        ..shader = RadialGradient(
          colors: [palette.glow.withValues(alpha: 0.48), palette.glow.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: size.width * 0.58)),
    );

    // Minimalist genre motif
    final motif = Paint()..color = Colors.black.withValues(alpha: 0.32);
    if (genreId == 'scifi' || genreId == 'fantasy') {
      canvas.drawCircle(
        Offset(cx, cy),
        size.width * 0.26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = palette.glow.withValues(alpha: 0.55),
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy), width: size.width * 0.72, height: size.width * 0.22),
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = palette.glow.withValues(alpha: 0.38),
      );
    } else if (genreId == 'horror' || genreId == 'thriller') {
      // Noir door / searchlight slash
      final path = Path()
        ..moveTo(size.width * 0.15, size.height)
        ..lineTo(cx - 10, cy - 12)
        ..lineTo(cx + 10, cy - 12)
        ..lineTo(size.width * 0.85, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = palette.glow.withValues(alpha: 0.14));
      canvas.drawRect(
        Rect.fromLTWH(size.width * 0.38, size.height * 0.28, size.width * 0.24, size.height * 0.46),
        motif,
      );
    } else if (genreId == 'action' || genreId == 'sports') {
      // Diagonal kinetic streaks + horizon silhouette
      for (var i = 0; i < 3; i++) {
        final y0 = size.height * (0.18 + i * 0.14);
        canvas.drawLine(
          Offset(0, y0 + 22),
          Offset(size.width, y0 - 18),
          Paint()
            ..color = palette.glow.withValues(alpha: 0.22 - i * 0.05)
            ..strokeWidth = 2.2,
        );
      }
    } else {
      // Skyline / theater horizon silhouette
      final base = size.height * 0.62;
      final p = Path()..moveTo(0, size.height);
      for (var i = 0; i <= 6; i++) {
        final bx = size.width * (i / 6.0);
        final bh = base - rng.nextDouble() * size.height * 0.16;
        p.lineTo(bx, bh);
      }
      p.lineTo(size.width, size.height);
      p.close();
      canvas.drawPath(p, motif);
    }

    // Fine cinema grain & bottom scrim for title legibility
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.04);
    for (var i = 0; i < 24; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.7 + rng.nextDouble() * 0.8,
        dot,
      );
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.82)],
          stops: const [0.46, 1.0],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.6), const Radius.circular(12)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = palette.glow.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _PosterPainter old) =>
      old.seed != seed || old.genreId != genreId;
}

class SeriesArtworkCard extends StatelessWidget {
  const SeriesArtworkCard({
    super.key,
    required this.title,
    required this.genreId,
    required this.meta,
    this.isOriginal = true,
    this.progress,
    this.badge = '',
    this.width = 166,
    this.height = 104,
    this.onTap,
  });

  final String title;
  final String genreId;
  final String meta;
  final bool isOriginal;
  final double? progress;
  final String badge;
  final double width;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = _genrePalette(genreId);
    final h = _stableHash('series|$title|$genreId');
    return InkWell(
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
              CustomPaint(painter: _PosterPainter(palette: pal, seed: h, genreId: genreId)),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: isOriginal ? pal.glow : Colors.black54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOriginal ? 'ORIGINAL' : 'LICENSED',
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                              color: isOriginal ? Colors.black : Colors.white,
                            ),
                          ),
                        ),
                        if (badge.isNotEmpty)
                          Text(
                            badge,
                            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: pal.glow),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 13.0,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF9F1E4),
                      ),
                    ),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9.2, color: Colors.white.withValues(alpha: 0.78)),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress!.clamp(0.0, 1.0),
                          minHeight: 3,
                          backgroundColor: Colors.white24,
                          color: pal.glow,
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
    );
  }
}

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
    final h = _stableHash('$id|$name');
    final isElite = starPower >= 5.5 || awards > 0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isElite ? const Color(0xFFD9A952) : Colors.white.withValues(alpha: 0.22),
          width: isElite ? 1.8 : 1.0,
        ),
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _PortraitPainter(seed: h, age: age, isElite: isElite),
        ),
      ),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  _PortraitPainter({required this.seed, required this.age, required this.isElite});
  final int seed;
  final int age;
  final bool isElite;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final bgs = [
      [const Color(0xFF1E2D3B), const Color(0xFF0E161E)],
      [const Color(0xFF3A1E1B), const Color(0xFF180C0B)],
      [const Color(0xFF232F25), const Color(0xFF0E140F)],
      [const Color(0xFF2B2038), const Color(0xFF120D1A)],
      [const Color(0xFF362A1B), const Color(0xFF16110B)],
    ];
    final bg = bgs[rng.nextInt(bgs.length)];
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.35, -0.35),
          colors: bg,
        ).createShader(rect),
    );

    final skins = [
      const Color(0xFFF0C6A2),
      const Color(0xFFDAA47C),
      const Color(0xFFC28358),
      const Color(0xFF9C6440),
      const Color(0xFF70462D),
      const Color(0xFFE6B691),
    ];
    final skin = skins[rng.nextInt(skins.length)];
    final hairs = age >= 56
        ? [const Color(0xFFD0CFCB), const Color(0xFF9E9B95), const Color(0xFF5D5954)]
        : [
            const Color(0xFF1D1815),
            const Color(0xFF3E291C),
            const Color(0xFF6B4829),
            const Color(0xFF8C5D32),
            const Color(0xFF2A2630),
          ];
    final hair = hairs[rng.nextInt(hairs.length)];
    final jacketColors = [
      const Color(0xFF1B1F27),
      const Color(0xFF3B2420),
      const Color(0xFF1F3038),
      const Color(0xFF2C2332),
      const Color(0xFF282824),
    ];
    final jacket = jacketColors[rng.nextInt(jacketColors.length)];

    final w = size.width;
    final h = size.height;

    // Rim light halo
    if (isElite) {
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.44),
        w * 0.36,
        Paint()..color = const Color(0xFFD9A952).withValues(alpha: 0.22),
      );
    }

    // Shoulders
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.96), width: w * 0.84, height: h * 0.54),
      Paint()..color = jacket,
    );
    // Neck + collar highlight
    canvas.drawRect(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.69), width: w * 0.16, height: h * 0.14),
      Paint()..color = skin,
    );
    // Head
    final headRect = Rect.fromCenter(center: Offset(w * 0.5, h * 0.46), width: w * 0.40, height: h * 0.46);
    canvas.drawOval(headRect, Paint()..color = skin);

    // Hair style variation
    final style = rng.nextInt(3);
    final hairPaint = Paint()..color = hair;
    if (style == 0) {
      canvas.drawArc(headRect.inflate(w * 0.03), math.pi, math.pi, true, hairPaint);
    } else if (style == 1) {
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.31), width: w * 0.48, height: h * 0.24), hairPaint);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.31, h * 0.48), width: w * 0.10, height: h * 0.28), hairPaint);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.69, h * 0.48), width: w * 0.10, height: h * 0.28), hairPaint);
    } else {
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.28), width: w * 0.46, height: h * 0.20), hairPaint);
    }

    // Subtle eyes & glasses variation
    final eyePaint = Paint()..color = const Color(0xFF1A1412);
    canvas.drawCircle(Offset(w * 0.42, h * 0.46), w * 0.025, eyePaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.46), w * 0.025, eyePaint);
    if (rng.nextInt(4) == 0) {
      final gp = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFFD9A952).withValues(alpha: 0.78);
      canvas.drawCircle(Offset(w * 0.42, h * 0.46), w * 0.068, gp);
      canvas.drawCircle(Offset(w * 0.58, h * 0.46), w * 0.068, gp);
      canvas.drawLine(Offset(w * 0.488, h * 0.46), Offset(w * 0.512, h * 0.46), gp);
    }
  }

  @override
  bool shouldRepaint(covariant _PortraitPainter old) =>
      old.seed != seed || old.age != age || old.isElite != isElite;
}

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
    final h = _stableHash('$id|$name');
    final colors = isStreamer
        ? const [Color(0xFF116DB2), Color(0xFF6B28B8), Color(0xFF0E8C7D), Color(0xFFC02863)]
        : const [Color(0xFFD04A2B), Color(0xFFB5862A), Color(0xFF2E6B5E), Color(0xFF6E352C)];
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
          colors: [base, Color.lerp(base, Colors.black, 0.48)!],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.9),
      ),
      child: Center(
        child: Text(
          mono,
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: size * 0.36,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: const Color(0xFFFDF5E6),
          ),
        ),
      ),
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
          border: Border.all(color: c.line, width: 0.7),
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
        border: Border.all(color: c.line, width: 0.7),
      ),
      child: Column(
        children: [
          if (selIdx != null)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${selIdx < widget.labels.length ? widget.labels[selIdx] : '#${selIdx + 1}'}: ${widget.unitPrefix}${vals[selIdx].toStringAsFixed(1)}${widget.unitSuffix}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: widget.color),
              ),
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Peak: ${widget.unitPrefix}${maxV.toStringAsFixed(1)}${widget.unitSuffix}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  final i = ((d.localPosition.dx / box.maxWidth) * vals.length)
                      .floor()
                      .clamp(0, vals.length - 1);
                  setState(() => _sel = i);
                },
                onHorizontalDragUpdate: (d) {
                  final i = ((d.localPosition.dx / box.maxWidth) * vals.length)
                      .floor()
                      .clamp(0, vals.length - 1);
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
          colors: [c.gold.withValues(alpha: 0.24), c.accent.withValues(alpha: 0.16)],
        ),
        border: Border.all(color: c.gold, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.gold, size: 32),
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
