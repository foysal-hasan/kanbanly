import 'package:kanbanly/core/core.dart';

/// Stacked areas showing how many cards sat in each column over time.
class CumulativeFlowChart extends StatelessWidget {
  const CumulativeFlowChart({
    super.key,
    required this.series,
    required this.colors,
    this.height = 170,
  });

  /// One list per column, bottom layer last.
  final List<List<int>> series;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(
      painter: _FlowPainter(series, colors, context.colors.outlineVariant),
    ),
  );
}

class _FlowPainter extends CustomPainter {
  const _FlowPainter(this.series, this.colors, this.grid);

  final List<List<int>> series;
  final List<Color> colors;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final days = series.first.length;
    final totals = [
      for (var d = 0; d < days; d++) series.fold(0, (sum, s) => sum + s[d]),
    ];
    final max = totals.fold(1, (m, t) => t > m ? t : m);
    double x(int day) => size.width * day / (days - 1);
    double y(num value) => size.height * (1 - value / max);
    var floor = List.filled(days, 0);
    for (var layer = series.length - 1; layer >= 0; layer--) {
      final top = [for (var d = 0; d < days; d++) floor[d] + series[layer][d]];
      final path = Path()..moveTo(0, y(floor[0]));
      for (var d = 0; d < days; d++) {
        path.lineTo(x(d), y(top[d]));
      }
      for (var d = days - 1; d >= 0; d--) {
        path.lineTo(x(d), y(floor[d]));
      }
      canvas.drawPath(path..close(), Paint()..color = colors[layer]);
      floor = top;
    }
    final line = Paint()
      ..color = grid.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final at = size.height * i / 4;
      canvas.drawLine(Offset(0, at), Offset(size.width, at), line);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.series != series || old.colors != colors || old.grid != grid;
}
