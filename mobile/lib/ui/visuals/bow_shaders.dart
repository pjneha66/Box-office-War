/// Lightweight GLSL backdrop host wiring all 4 bundled FragmentShaders:
/// - `title_rays.frag`: CEO masthead & Start hero sunburst
/// - `studio_lot.frag`: Golden-hour studio backlot (Start / Movie Production)
/// - `boxoffice_glow.frag`: Market / Box Office Wars / Streaming hero bars
/// - `print_ink.frag`: Trade publication headlines & release result sheets
///
/// Honors `reducedMotion` and gracefully falls back to a multi-stop cinematic
/// gradient when shaders are unavailable (e.g. headless widget tests).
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
    this.opacity = 1.0,
    this.child,
  });

  final BowShaderKind kind;
  final double warmth; // 0=cool teal, 1=ember/frontpage, 2=gold rush
  final bool reducedMotion;
  final double opacity;
  final Widget? child;

  @override
  State<BowShaderBackdrop> createState() => _BowShaderBackdropState();
}

class _BowShaderBackdropState extends State<BowShaderBackdrop>
    with SingleTickerProviderStateMixin {
  ui.FragmentProgram? _program;
  late final AnimationController _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    );
    _loadProgram();
  }

  @override
  void didUpdateWidget(covariant BowShaderBackdrop old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) _loadProgram();
    if (old.reducedMotion != widget.reducedMotion) {
      if (widget.reducedMotion || _program == null) {
        _ticker.stop();
      } else {
        _ticker.repeat();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.of(context);
    if (_program != null && !widget.reducedMotion && enabled) {
      if (!_ticker.isAnimating) _ticker.repeat();
    } else if (_ticker.isAnimating) {
      _ticker.stop();
    }
  }

  Future<void> _loadProgram() async {
    final p = await _ShaderCache.load(widget.kind);
    if (!mounted) return;
    setState(() => _program = p);
    final enabled = TickerMode.of(context);
    if (p != null && !widget.reducedMotion && enabled) {
      _ticker.repeat();
    } else {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<Color> _fallbackColors() {
    if (widget.warmth < 0.5) {
      return const [Color(0xFF0A1B2A), Color(0xFF12324A), Color(0xFF08121B)];
    }
    if (widget.warmth > 1.4) {
      return const [Color(0xFF281808), Color(0xFF4A2B0E), Color(0xFF140B06)];
    }
    return const [Color(0xFF1E100C), Color(0xFF3A1A12), Color(0xFF0E0908)];
  }

  @override
  Widget build(BuildContext context) {
    final prog = _program;
    final bg = prog == null
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _fallbackColors(),
              ),
            ),
          )
        : Opacity(
            opacity: widget.opacity,
            child: AnimatedBuilder(
              animation: _ticker,
              builder: (_, __) => CustomPaint(
                painter: _BowShaderPainter(
                  program: prog,
                  timeSec: widget.reducedMotion ? 8.0 : _ticker.value * 60.0,
                  warmth: widget.warmth,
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
    required this.program,
    required this.timeSec,
    required this.warmth,
  });

  final ui.FragmentProgram program;
  final double timeSec;
  final double warmth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final shader = program.fragmentShader();
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, timeSec);
    shader.setFloat(3, warmth.clamp(0.0, 2.0));
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _BowShaderPainter old) =>
      old.timeSec != timeSec || old.warmth != warmth || old.program != program;
}
