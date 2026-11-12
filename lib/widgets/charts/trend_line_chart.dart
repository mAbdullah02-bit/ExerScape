import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../models/session_details.dart';

/// Smooth bezier area chart for speed/heart rate trends.
///
/// Shows the min/max value labels on the left edge when [yLabel] is set
/// (e.g. "km/h", "bpm"). Needs at least two points; otherwise a short
/// "not enough data" placeholder is shown.
class TrendLineChart extends StatelessWidget {
  final List<TimeSeriesPoint> data;
  final Color lineColor;
  final String yLabel;
  final double? minY;
  final double? maxY;
  final double height;

  /// Converts a raw value for display (e.g. km/h -> mph). Identity by default.
  final double Function(double)? displayValue;

  const TrendLineChart({
    super.key,
    required this.data,
    required this.lineColor,
    this.yLabel = '',
    this.minY,
    this.maxY,
    this.height = AppDimens.chartHeight,
    this.displayValue,
  });

  @override
  Widget build(BuildContext context) {
    if (data.length < 2) {
      return SizedBox(
        height: height * 0.6,
        child: const Center(
          child: Text('Not enough data yet',
              style: TextStyle(color: AppColors.textFaint, fontSize: 12)),
        ),
      );
    }
    final values = data.map((p) => p.value);
    final maxV = maxY ?? values.reduce((a, b) => a > b ? a : b);
    final minV = minY ?? values.reduce((a, b) => a < b ? a : b) * 0.85;
    String fmt(double v) => (displayValue?.call(v) ?? v).toStringAsFixed(0);

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TrendLinePainter(
                data: data,
                lineColor: lineColor,
                minY: minV,
                maxY: maxV,
              ),
            ),
          ),
          if (yLabel.isNotEmpty) ...[
            Positioned(
              left: 0,
              top: 2,
              child: _AxisLabel('${fmt(maxV)} $yLabel'),
            ),
            Positioned(
              left: 0,
              bottom: 2,
              child: _AxisLabel(fmt(minV)),
            ),
          ],
        ],
      ),
    );
  }
}

class _AxisLabel extends StatelessWidget {
  final String text;
  const _AxisLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(color: AppColors.textFaint, fontSize: 9),
      );
}

class _TrendLinePainter extends CustomPainter {
  final List<TimeSeriesPoint> data;
  final Color lineColor;
  final double minY;
  final double maxY;

  _TrendLinePainter({
    required this.data,
    required this.lineColor,
    required this.minY,
    required this.maxY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final minX = data.first.timeSeconds;
    final maxX = data.last.timeSeconds;
    final spanX = maxX - minX == 0 ? 1 : maxX - minX;
    final spanY = maxY - minY == 0 ? 1 : maxY - minY;

    // Grid lines
    final gridPaint = Paint()
      ..color = AppColors.chartGrid
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Leave 4px so the end dot and the stroke aren't clipped.
    const inset = 4.0;
    final h = size.height - inset * 2;
    final w = size.width - inset * 2;
    final points = data.map((p) {
      final x = inset + w * (p.timeSeconds - minX) / spanX;
      final y = inset + h * (1 - ((p.value - minY) / spanY).clamp(0.0, 1.0));
      return Offset(x, y);
    }).toList();

    Path smooth({required bool closed}) {
      final path = Path();
      if (closed) {
        path.moveTo(points.first.dx, size.height);
        path.lineTo(points.first.dx, points.first.dy);
      } else {
        path.moveTo(points.first.dx, points.first.dy);
      }
      for (int i = 1; i < points.length; i++) {
        final midX = (points[i - 1].dx + points[i].dx) / 2;
        path.cubicTo(midX, points[i - 1].dy, midX, points[i].dy, points[i].dx,
            points[i].dy);
      }
      if (closed) {
        path.lineTo(points.last.dx, size.height);
        path.close();
      }
      return path;
    }

    canvas.drawPath(
      smooth(closed: true),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.25),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      smooth(closed: false),
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Last point dot
    canvas.drawCircle(points.last, 4, Paint()..color = lineColor);
    canvas.drawCircle(points.last, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter old) =>
      old.data != data ||
      old.lineColor != lineColor ||
      old.minY != minY ||
      old.maxY != maxY;
}
