/// Optimized GLSL backdrop host (v52.1).
///
/// Key optimizations:
/// - Wrapped in [RepaintBoundary] so shader repaints don't dirty sibling layers.
/// - Reuses a single cached [ui.FragmentShader] instance instead of allocating
///   `program.fragmentShader()` on every frame.
/// - Stops ticking automatically when hidden (`TickerMode.of(context) == false`),
///   when `reducedMotion` is enabled, or when `batterySaver` is active.
/// - Falls back smoothly to a refined cinematic gradient when shaders are off
///   or unavailable (e.g., headless tests or low-tier Battery Saver mode).
library;

import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum BowShaderKind {
  titleRays('shaders/title_rays.frag'),
  studioLot('shaders/studio_lot.frag'),
  boxOfficeGlow('shaders/boxoffice_glow.frag'),
  printInk('shaders/print_ink.frag');

  const BowShaderKind(this.assetPath);
  final String assetPath;
}

class _ShaderCache {
  static final Map<BowShaderKind, ui.FragmentProgram?> programs = {};
  static final Set<BowShaderKind> loading = {};

  static Future<ui.FragmentProgram?> load(BowShaderKind kind) async {
    if (programs.containsKey(kind)) return programs[kind];
    if (loading.contains(kind)) return null;
    loading.add(kind);
    try {
      final p = await ui.FragmentProgram.fromAsset(kind.assetPath);
      programs[kind] = p;
      return p;
    } catch (_) {
      programs[kind] = null;
      return null;
    } finally {
      loading.remove(kind);
    }
  }
}

class BowShaderBackdrop extends StatefulWidget {
  const BowShaderBackdrop({
    super.key,
    required this.kind,
    this.warmth = 1.0,
    this.reducedMotion = false,
    this.batterySaver = false,
    this.opacity = 1.0,
    this.child,
  });

  final BowShaderKind kind;
  final double warmth;
  final bool reducedMotion;
  final bool batterySaver;
  final double opacity;
  final Widget? child;

  @override
  State<BowShaderBackdrop> createState() => _BowShaderBackdropState();
}

class _BowShaderBackdropState extends State<BowShaderBackdrop>
    with SingleTickerProviderStateMixin {
  ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;
  late final AnimationController _ticker;

  bool get _shouldAnimate =>
      _shader != null &&
      !widget.reducedMotion &&
      !widget.batterySaver &&
      TickerMode.of(context);

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    );
    if (!widget.batterySaver) _loadProgram();
  }

  @override
  void didUpdateWidget(covariant BowShaderBackdrop old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind && !widget.batterySaver) {
      _shader = null;
      _loadProgram();
    } else if (old.batterySaver != widget.batterySaver) {
      if (widget.batterySaver) {
        _ticker.stop();
      } else if (_program == null) {
        _loadProgram();
      } else {
        _syncTicker();
      }
    } else if (old.reducedMotion != widget.reducedMotion) {
      _syncTicker();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  void _syncTicker() {
    if (_shouldAnimate) {
      if (!_ticker.isAnimating) _ticker.repeat();
    } else if (_ticker.isAnimating) {
      _ticker.stop();
    }
  }

  Future<void> _loadProgram() async {
    final p = await _ShaderCache.load(widget.kind);
    if (!mounted) return;
    setState(() {
      _program = p;
      _shader = p?.fragmentShader();
    });
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<Color> _fallbackColors() {
    if (widget.warmth < 0.5) {
      return const [Color(0xFF0A1624), Color(0xFF13293E), Color(0xFF070D14)];
    }
    if (widget.warmth > 1.4) {
      return const [Color(0xFF21160A), Color(0xFF3E2912), Color(0xFF100B06)];
    }
    return const [Color(0xFF151214), Color(0xFF251A18), Color(0xFF0B0A0C)];
  }

  @override
  Widget build(BuildContext context) {
    final sh = widget.batterySaver ? null : _shader;
    final bg = sh == null
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _fallbackColors(),
              ),
            ),
          )
        : RepaintBoundary(
            child: Opacity(
              opacity: widget.opacity,
              child: AnimatedBuilder(
                animation: _ticker,
                builder: (_, __) => CustomPaint(
                  painter: _BowShaderPainter(
                    shader: sh,
                    timeSec: widget.reducedMotion ? 8.0 : _ticker.value * 60.0,
                    warmth: widget.warmth,
                  ),
                ),
              ),
            ),
          );

    if (widget.child == null) return bg;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: bg),
        widget.child!,
      ],
    );
  }
}

class _BowShaderPainter extends CustomPainter {
  _BowShaderPainter({
    required this.shader,
    required this.timeSec,
    required this.warmth,
  });

  final ui.FragmentShader shader;
  final double timeSec;
  final double warmth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, timeSec);
    shader.setFloat(3, warmth.clamp(0.0, 2.0));
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _BowShaderPainter old) =>
      old.timeSec != timeSec || old.warmth != warmth || old.shader != shader;
}
