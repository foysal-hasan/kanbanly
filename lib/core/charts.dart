import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class ChartPoint {
  const ChartPoint(this.label, this.value, {this.color});

  final String label;
  final double value;
  final Color? color;
}

/// Animated vertical bars with labels. [highlight] emphasises one bar.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.points,
    this.height = 160,
    this.color,
    this.highlight,
    this.format,
  });

  final List<ChartPoint> points;
  final double height;
  final Color? color;
  final int? highlight;

  /// Formats value labels above the bars; omitted when null.
  final String Function(double value)? format;

  @override
  Widget build(BuildContext context) {
    final max = points.fold<double>(0, (m, p) => math.max(m, p.value));
    final tone = color ?? context.colors.primary;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, p) in points.indexed)
            Expanded(
              child: Semantics(
                label: '${p.label}: ${format?.call(p.value) ?? p.value}',
                child: Column(
                  children: [
                    if (format != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          format!(p.value),
                          style: context.text.labelSmall,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0,
                            end: max <= 0 ? 0 : p.value / max,
                          ),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (_, t, _) => FractionallySizedBox(
                            heightFactor: t.clamp(0.02, 1.0),
                            widthFactor: 0.58,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: (p.color ?? tone).withValues(
                                  alpha: highlight == null || highlight == i
                                      ? 1
                                      : 0.28,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Smooth line with gradient fill. Also works as a sparkline.
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.values,
    this.height = 160,
    this.color,
    this.fill = true,
    this.strokeWidth = 2.5,
    this.labels = const [],
  });

  final List<double> values;
  final double height;
  final Color? color;
  final bool fill;
  final double strokeWidth;

  /// Evenly spaced labels under the axis.
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TweenAnimationBuilder<double>(
        key: ValueKey(Object.hashAll(values)),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => CustomPaint(
          size: Size(double.infinity, height),
          painter: _LinePainter(
            values,
            color ?? context.colors.primary,
            fill,
            strokeWidth,
            t,
          ),
        ),
      ),
      if (labels.isNotEmpty) ...[
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ],
    ],
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(
    this.values,
    this.color,
    this.fill,
    this.strokeWidth,
    this.progress,
  );

  final List<double> values;
  final Color color;
  final bool fill;
  final double strokeWidth;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final min = values.reduce(math.min);
    final max = values.reduce(math.max);
    final range = max == min ? 1.0 : max - min;
    final pad = strokeWidth + 2;
    Offset at(int i) => Offset(
      size.width * i / (values.length - 1),
      size.height - pad - (values[i] - min) / range * (size.height - pad * 2),
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1);
      final b = at(i);
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    if (fill) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.values != values || old.color != color;
}

/// Segmented ring with optional centre content.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.points,
    this.size = 160,
    this.thickness = 22,
    this.center,
  });

  final List<ChartPoint> points;
  final double size;
  final double thickness;
  final Widget? center;

  /// Fallback colours for points without one.
  static const palette = [
    Color(0xFF4F6BED),
    Color(0xFF12A594),
    Color(0xFFF5A524),
    Color(0xFFE5484D),
    Color(0xFF8E4EC6),
    Color(0xFF0091FF),
    Color(0xFF7D8590),
  ];

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _DonutPainter(points, thickness, context.colors.outlineVariant),
      child: Center(child: center),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.points, this.thickness, this.track);

  final List<ChartPoint> points;
  final double thickness;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    final total = points.fold<double>(0, (s, p) => s + p.value);
    if (total <= 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
      return;
    }
    final gap = points.where((p) => p.value > 0).length > 1 ? 0.035 : 0.0;
    var start = -math.pi / 2;
    for (final (i, p) in points.indexed) {
      final sweep = p.value / total * math.pi * 2;
      if (sweep > gap) {
        canvas.drawArc(
          rect,
          start + gap / 2,
          sweep - gap,
          false,
          paint
            ..color =
                p.color ?? DonutChart.palette[i % DonutChart.palette.length],
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}

/// Animated circular progress with centre content. [value] is 0 to 1.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.thickness = 12,
    this.color,
    this.child,
  });

  final double value;
  final double size;
  final double thickness;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => Padding(
            padding: EdgeInsets.all(thickness / 2),
            child: CircularProgressIndicator(
              value: t,
              strokeWidth: thickness,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: (color ?? context.colors.primary).withValues(
                alpha: 0.14,
              ),
            ),
          ),
        ),
        Center(child: child),
      ],
    ),
  );
}
