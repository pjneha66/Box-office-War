/// Shared UI primitives: cards, pills, buttons, sheets, toasts and the live
/// GLSL backdrops. All colours come from the active [BowPalette].
library;

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

// ── Glassless editorial cards ───────────────────────────────────────────────
class BowCard extends StatelessWidget {
  const BowCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.highlight = false, this.color, this.radius = 18});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlight;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: color ?? p.card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: highlight ? p.ember.withValues(alpha: 0.65) : p.line, width: highlight ? 1.2 : 0.8),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.color});
  final String text;
  final String? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(text.toUpperCase(), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color ?? p.ember))),
          if (trailing != null) Text(trailing!, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.selected = false, this.onTap, this.icon, this.tone, this.dense = false});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? icon;
  final Color? tone;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = selected ? (tone ?? p.bone) : p.card;
    final fg = selected ? p.ink : p.bone;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: dense ? 40 : 44),
          padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 14, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: selected ? Colors.transparent : p.line, width: 0.9)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Text(icon!, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6)],
              Text(label, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.1)),
            ],
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, this.onTap, this.icon, this.trailing, this.color, this.foreground, this.height = 54, this.busy = false, this.enabled = true});
  final String label;
  final VoidCallback? onTap;
  final String? icon, trailing;
  final Color? color, foreground;
  final double height;
  final bool busy, enabled;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = color ?? p.bone;
    final fg = foreground ?? p.ink;
    final active = enabled && !busy && onTap != null;
    return Opacity(
      opacity: active ? 1 : 0.45,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? onTap : null,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                if (busy) ...[SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg)), const SizedBox(width: 10)],
                if (icon != null && !busy) ...[Text(icon!, style: const TextStyle(fontSize: 17)), const SizedBox(width: 8)],
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.1))),
                if (trailing != null) Text(trailing!, style: TextStyle(color: fg.withValues(alpha: 0.7), fontSize: 13, fontWeight: FontWeight.w600)),
                if (trailing == null) Icon(Icons.arrow_forward, size: 18, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, this.onTap, this.icon, this.color});
  final String label;
  final VoidCallback? onTap;
  final String? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: color ?? p.line)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Text(icon!, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6)],
              Text(label, style: TextStyle(color: color ?? p.bone, fontSize: 13, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.sub, this.valueColor, this.glyph});
  final String label, value;
  final String? sub, glyph;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return BowCard(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      radius: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label.toUpperCase(), style: t.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (glyph != null) Text(glyph!, style: const TextStyle(fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          Text(value, style: t.titleLarge?.copyWith(fontSize: 20, color: valueColor ?? p.bone, fontWeight: FontWeight.w700), maxLines: 1),
          if (sub != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sub!, style: t.bodySmall?.copyWith(fontSize: 11.5), maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class Meter extends StatelessWidget {
  const Meter({super.key, required this.value, this.color, this.height = 5, this.background});
  final double value;
  final Color? color;
  final double height;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(value: value.clamp(0.0, 1.0), minHeight: height, color: color ?? p.ember, backgroundColor: background ?? p.line),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = color ?? p.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7), border: Border.all(color: c.withValues(alpha: 0.3), width: 0.7)),
      child: Text(text, style: TextStyle(color: c, fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.glyph, required this.title, required this.body, this.action, this.actionLabel});
  final String glyph, title, body;
  final String? actionLabel;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return BowCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        children: [
          Text(glyph, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: t.headlineSmall),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: p.muted)),
          if (action != null) ...[
            const SizedBox(height: 18),
            PrimaryButton(label: actionLabel ?? 'Continue', onTap: action, height: 48),
          ],
        ],
      ),
    );
  }
}

/// Wraps a horizontally scrolling row of pills / filters with comfortable gaps.
class PillRail extends StatelessWidget {
  const PillRail({super.key, required this.children, this.padding = EdgeInsets.zero});
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      clipBehavior: Clip.none,
      child: Row(children: [for (var i = 0; i < children.length; i++) Padding(padding: EdgeInsets.only(right: i == children.length - 1 ? 0 : 8), child: children[i])]),
    );
  }
}

// ── Sheets, toasts and dialogs ────────────────��─────────────────────────────
Future<T?> showBowSheet<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) {
  final p = context.pal;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.9),
        decoration: BoxDecoration(color: p.card, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), border: Border.all(color: p.line)),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(3))),
              ),
              Flexible(child: builder(ctx)),
            ],
          ),
        ),
      ),
    ),
  );
}

void showBowSnack(BuildContext context, String text, {bool error = false}) {
  if (text.trim().isEmpty) return;
  final p = context.pal;
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Row(children: [Text(error ? '⚠️ ' : '✓ ', style: TextStyle(color: error ? p.red : p.ink)), Expanded(child: Text(text))]),
    backgroundColor: error ? p.card2 : p.bone,
    duration: Duration(seconds: error ? 3 : 2),
    margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
  ));
}

Future<bool> showBowConfirm(BuildContext context, {required String title, required String body, String confirm = 'Confirm', String cancel = 'Cancel', bool destructive = false}) async {
  final p = context.pal;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: Theme.of(ctx).textTheme.headlineSmall),
      content: Text(body, style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: p.muted)),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        GhostButton(label: cancel, onTap: () => Navigator.pop(ctx, false)),
        PrimaryButton(label: confirm, height: 44, color: destructive ? p.red : p.bone, foreground: destructive ? Colors.white : p.ink, onTap: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return result ?? false;
}

Future<String?> showBowPrompt(BuildContext context, {required String title, String hint = '', String initial = '', int maxLines = 1, String confirm = 'Save', TextInputType? keyboard}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: Theme.of(ctx).textTheme.headlineSmall),
      content: TextField(controller: controller, autofocus: true, maxLines: maxLines, keyboardType: keyboard, decoration: InputDecoration(hintText: hint)),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        GhostButton(label: 'Cancel', onTap: () => Navigator.pop(ctx)),
        PrimaryButton(label: confirm, height: 44, onTap: () => Navigator.pop(ctx, controller.text)),
      ],
    ),
  );
}

// ── GLSL backdrop ───────────────────────────────────────────────────────────
class BowShader extends StatefulWidget {
  const BowShader({super.key, required this.asset, this.warmth = 0.0, this.opacity = 1.0, this.speed = 1.0, this.alignment = Alignment.center});
  final String asset;
  final double warmth, opacity, speed;
  final Alignment alignment;

  @override
  State<BowShader> createState() => _BowShaderState();
}

class _BowShaderState extends State<BowShader> with SingleTickerProviderStateMixin {
  static final Map<String, Future<ui.FragmentProgram>> _programs = {};
  late final AnimationController _controller;
  ui.FragmentProgram? _program;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 360))..repeat();
    _load();
  }

  Future<void> _load() async {
    final future = _programs.putIfAbsent(widget.asset, () => ui.FragmentProgram.fromAsset(widget.asset));
    try {
      final program = await future;
      if (mounted) setState(() => _program = program);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _program == null) {
      final p = context.pal;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.card2, p.ink, p.card], stops: const [0, 0.55, 1]),
        ),
      );
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return RepaintBoundary(
      child: Opacity(
        opacity: widget.opacity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _ShaderPainter(_program!, _controller.value * 360.0 * widget.speed, dpr, widget.warmth, alignment: widget.alignment),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _ShaderPainter extends CustomPainter {
  _ShaderPainter(this.program, this.time, this.dpr, this.warmth, {required this.alignment});
  final ui.FragmentProgram program;
  final double time, dpr, warmth;
  final Alignment alignment;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    shader.setFloat(0, size.width * dpr);
    shader.setFloat(1, size.height * dpr);
    shader.setFloat(2, time);
    shader.setFloat(3, warmth);
    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _ShaderPainter old) => old.time != time || old.warmth != warmth || old.dpr != dpr;
}

/// A full-bleed shader with a dark scrim, used behind desk heroes.
class ShaderHero extends StatelessWidget {
  const ShaderHero({super.key, required this.asset, required this.child, this.height = 190, this.warmth = 0.0, this.scrim = 0.5});
  final String asset;
  final Widget child;
  final double height, warmth, scrim;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            BowShader(asset: asset, warmth: warmth),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: scrim * 0.25), p.ink.withValues(alpha: scrim), p.ink.withValues(alpha: 0.96)], stops: const [0, 0.62, 1]),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
