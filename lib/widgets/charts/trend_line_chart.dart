import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/workout_session.dart';

/// Smooth bezier area chart for speed/heart rate trends
class TrendLineChart extends StatelessWidget {
  final List<TimeSeriesPoint> data;
  final Color lineColor;
  final String yLabel;
  final double? minY;
  final double? maxY;

  const TrendLineChart({
    super.key,
    required this.data,
    required this.lineColor,
    this.yLabel = '',
    this.minY,
    this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox();
    return SizedBox(
      height: 120,
      child: CustomPaint(
        painter: _TrendLinePainter(
          data: data,
          lineColor: lineColor,
          minY: minY,
          maxY: maxY,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  final List<TimeSeriesPoint> data;
  final Color lineColor;
  final double? minY;
  final double? maxY;

  _TrendLinePainter({
    required this.data,
    required this.lineColor,
    this.minY,
    this.maxY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final minX = data.first.timeSeconds;
    final maxX = data.last.timeSeconds;
    final dy = maxY ?? data.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final minYVal = minY ?? (data.map((p) => p.value).reduce((a, b) => a < b ? a : b) * 0.85);

    // Grid lines
    final gridPaint = Paint()
      ..color = AppColors.chartGrid
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Map data to screen coords
    List<Offset> points = data.map((p) {
      final x = size.width * (p.timeSeconds - minX) / (maxX - minX == 0 ? 1 : maxX - minX);
      final y = size.height * (1 - (p.value - minYVal) / (dy - minYVal == 0 ? 1 : dy - minYVal));
      return Offset(x, y);
    }).toList();

    // Area fill
    final areaPath = Path();
    areaPath.moveTo(points.first.dx, size.height);
    areaPath.lineTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final cp1 = Offset(
        (points[i - 1].dx + points[i].dx) / 2,
        points[i - 1].dy,
      );
      final cp2 = Offset(
        (points[i - 1].dx + points[i].dx) / 2,
        points[i].dy,
      );
      areaPath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, points[i].dx, points[i].dy);
    }
    areaPath.lineTo(points.last.dx, size.height);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.25),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(areaPath, areaPaint);

    // Line
    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final cp1 = Offset(
        (points[i - 1].dx + points[i].dx) / 2,
        points[i - 1].dy,
      );
      final cp2 = Offset(
        (points[i - 1].dx + points[i].dx) / 2,
        points[i].dy,
      );
      linePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, points[i].dx, points[i].dy);
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Last point dot
    final dotPaint = Paint()..color = lineColor;
    canvas.drawCircle(points.last, 4, dotPaint);
    canvas.drawCircle(points.last, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter old) =>
      old.data != data || old.lineColor != lineColor;
}
