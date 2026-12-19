/// Reusable, accessible (>=44dp touch targets), overflow-safe UI primitives:
/// cards, metric tiles, horizontal section rails, interactive line charts, and
/// reduced-motion-aware GLSL shader backdrops.
library;

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor ?? c.line, width: 0.9),
          ),
          child: child,
        ),
      ),
    );
  }
}

class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.valueColor,
    this.accent,
  });

  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label.toUpperCase(), style: t.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: valueColor ?? accent ?? c.text,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (sub != null && sub!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(sub!, style: t.bodySmall?.copyWith(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }
}

class SubTabRail extends StatelessWidget {
  const SubTabRail({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.accentColor,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final active = accentColor ?? c.accent;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sel = i == selectedIndex;
          return Material(
            color: sel ? active : c.surface,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelected(i),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: sel ? Colors.transparent : c.line, width: 0.9),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: sel ? Colors.white : c.text,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.outlined = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool outlined;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final tone = color ?? c.accent;
    final lbl = Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: outlined
          ? (icon != null
              ? OutlinedButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon, size: 17),
                  label: lbl,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tone,
                    side: BorderSide(color: tone),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                )
              : OutlinedButton(
                  onPressed: onPressed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tone,
                    side: BorderSide(color: tone),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  child: lbl,
                ))
          : (icon != null
              ? FilledButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon, size: 17),
                  label: lbl,
                  style: FilledButton.styleFrom(
                    backgroundColor: tone,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                )
              : FilledButton(
                  onPressed: onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: tone,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  child: lbl,
                )),
    );
  }
}

class MiniLineChart extends StatefulWidget {
  const MiniLineChart({
    super.key,
    required this.values,
    required this.color,
    this.height = 88,
    this.label = '',
    this.labels = const [],
    this.unitPrefix = '',
    this.unitSuffix = '',
  });

  final List<double> values;
  final Color color;
  final double height;
  final String label;
  final List<String> labels;
  final String unitPrefix;
  final String unitSuffix;

  @override
  State<MiniLineChart> createState() => _MiniLineChartState();
}

class _MiniLineChartState extends State<MiniLineChart> {
  int? _hoverIdx;

  void _updateHover(Offset local, double width) {
    if (widget.values.length < 2 || width <= 0) return;
    final frac = (local.dx / width).clamp(0.0, 1.0);
    setState(() => _hoverIdx = (frac * (widget.values.length - 1)).round());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final idx = _hoverIdx;
    final hasSel = idx != null && idx >= 0 && idx < widget.values.length;
    return Container(
      height: widget.height,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line, width: 0.7),
      ),
      child: widget.values.length < 2
          ? Center(
              child: Text(
                widget.label.isEmpty ? 'Advance time to generate chart data' : widget.label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : LayoutBuilder(
              builder: (_, box) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _updateHover(d.localPosition, box.maxWidth),
                onHorizontalDragUpdate: (d) => _updateHover(d.localPosition, box.maxWidth),
                child: Stack(
                  children: [
                    CustomPaint(
                      size: Size.infinite,
                      painter: _LinePainter(
                        values: widget.values,
                        color: widget.color,
                        gridColor: c.line,
                        selectedIndex: _hoverIdx,
                      ),
                    ),
                    if (hasSel)
                      Positioned(
                        right: 2,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: widget.color, width: 0.8),
                          ),
                          child: Text(
                            '${idx < widget.labels.length ? widget.labels[idx] : '#${idx + 1}'}: ${widget.unitPrefix}${widget.values[idx].toStringAsFixed(1)}${widget.unitSuffix}',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: c.text),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.values, required this.color, required this.gridColor, this.selectedIndex});
  final List<double> values;
  final Color color;
  final Color gridColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.5)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), gridPaint);

    final path = Path();
    Offset? selPt;
    for (var i = 0; i < values.length; i++) {
      final x = i / (values.length - 1) * size.width;
      final norm = (values[i] - minV) / span;
      final y = size.height - norm * (size.height - 8) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      if (selectedIndex == i) selPt = Offset(x, y);
    }
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke);
    if (selPt != null) {
      canvas.drawCircle(selPt, 4.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.values != values || old.color != color || old.selectedIndex != selectedIndex;
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 6),
      child: Row(
        children: [
          Expanded(child: Text(title.toUpperCase(), style: t.labelMedium?.copyWith(color: context.bow.accent))),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                trailing!,
                style: t.labelSmall,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Optional lightweight GLSL backdrop that respects `reducedMotion` and falls
/// back gracefully on devices without shader support.
class ShaderBackdrop extends StatefulWidget {
  const ShaderBackdrop({
    super.key,
    required this.asset,
    required this.reducedMotion,
    this.warmth = 1.0,
  });

  final String asset;
  final bool reducedMotion;
  final double warmth;

  @override
  State<ShaderBackdrop> createState() => _ShaderBackdropState();
}

class _ShaderBackdropState extends State<ShaderBackdrop> {
  ui.FragmentProgram? _program;
  Timer? _timer;
  double _time = 0;

  @override
  void initState() {
    super.initState();
    ui.FragmentProgram.fromAsset(widget.asset).then((prog) {
      if (!mounted) return;
      setState(() => _program = prog);
      if (!widget.reducedMotion) {
        _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
          if (mounted) setState(() => _time += 0.05);
        });
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prog = _program;
    if (prog == null) return const SizedBox.shrink();
    return RepaintBoundary(
      child: CustomPaint(
        painter: _ShaderPaint(program: prog, time: _time, warmth: widget.warmth),
        size: Size.infinite,
      ),
    );
  }
}

class _ShaderPaint extends CustomPainter {
  _ShaderPaint({required this.program, required this.time, required this.warmth});
  final ui.FragmentProgram program;
  final double time;
  final double warmth;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, time);
    shader.setFloat(3, warmth);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _ShaderPaint old) => old.time != time || old.warmth != warmth;
}

class StatChip extends StatelessWidget {
  const StatChip({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: t.labelSmall),
        Text(
          value,
          style: t.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color ?? c.text,
          ),
        ),
      ],
    );
  }
}

void showFeedback(BuildContext context, String message, {bool error = false}) {
  final c = context.bow;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      backgroundColor: error ? c.bad : c.good,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
