import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../core/app_colors.dart';
import '../../models/route_type.dart';

/// Route thumbnail custom painter with scenic landscape backgrounds
class RouteThumb extends StatelessWidget {
  final RouteType routeType;
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const RouteThumb({
    super.key,
    required this.routeType,
    this.width = 72,
    this.height = 72,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(14),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _RouteThumbPainter(routeType),
        ),
      ),
    );
  }
}

class _RouteThumbPainter extends CustomPainter {
  final RouteType routeType;
  _RouteThumbPainter(this.routeType);

  @override
  void paint(Canvas canvas, Size size) {
    switch (routeType) {
      case RouteType.mountain:
        _paintMountain(canvas, size);
      case RouteType.forest:
        _paintForest(canvas, size);
      case RouteType.road:
        _paintRoad(canvas, size);
      case RouteType.city:
        _paintCity(canvas, size);
    }
    _paintRoute(canvas, size);
  }

  void _sky(Canvas canvas, Size size, List<Color> colors) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
  }

  void _paintMountain(Canvas canvas, Size size) {
    _sky(canvas, size, const [Color(0xFF1A2D5A), Color(0xFF2A4B8A)]);

    // Background mountain
    final bgPath = Path()
      ..moveTo(0, size.height * 0.75)
      ..lineTo(size.width * 0.3, size.height * 0.3)
      ..lineTo(size.width * 0.65, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.35)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bgPath, Paint()..color = const Color(0xFF1E3875));

    // Foreground mountain
    final fgPath = Path()
      ..moveTo(0, size.height * 0.85)
      ..lineTo(size.width * 0.2, size.height * 0.42)
      ..lineTo(size.width * 0.5, size.height * 0.18)
      ..lineTo(size.width * 0.8, size.height * 0.45)
      ..lineTo(size.width, size.height * 0.6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fgPath, Paint()..color = const Color(0xFF243E72));

    // Snow cap
    final snowPath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.18)
      ..lineTo(size.width * 0.42, size.height * 0.32)
      ..lineTo(size.width * 0.5, size.height * 0.3)
      ..lineTo(size.width * 0.58, size.height * 0.32)
      ..close();
    canvas.drawPath(
        snowPath, Paint()..color = Colors.white.withValues(alpha: 0.85));

    // Ground
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.85, size.width, size.height * 0.15),
      Paint()..color = const Color(0xFF1A2E55),
    );
  }

  void _paintForest(Canvas canvas, Size size) {
    // Full-height background so no gap shows between sky and floor.
    _sky(canvas, size, const [Color(0xFF14261A), Color(0xFF1E3A24)]);

    // Forest floor
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.75, size.width, size.height * 0.25),
      Paint()..color = const Color(0xFF16281A),
    );

    // Trees scale with the thumbnail size.
    final treePaint = Paint()..color = const Color(0xFF2D5A2D);
    final treeDarkPaint = Paint()..color = const Color(0xFF1E3D1E);
    final halfWidth = size.width * 0.085;
    const treePositions = [0.1, 0.3, 0.5, 0.7, 0.9, 0.0, 0.2, 0.6, 0.85];
    const treeHeights = [0.65, 0.5, 0.7, 0.55, 0.6, 0.72, 0.48, 0.63, 0.57];
    for (int i = 0; i < treePositions.length; i++) {
      final x = size.width * treePositions[i];
      final treeH = size.height * treeHeights[i];
      final baseY = size.height * 0.8;
      final treePath = Path()
        ..moveTo(x, baseY - treeH)
        ..lineTo(x - halfWidth, baseY)
        ..lineTo(x + halfWidth, baseY)
        ..close();
      canvas.drawPath(treePath, i.isEven ? treePaint : treeDarkPaint);
    }
  }

  void _paintRoad(Canvas canvas, Size size) {
    _sky(canvas, size, const [Color(0xFF1A3A6B), Color(0xFF3A5F8F)]);

    // Rolling hills
    final hills = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.4, size.width * 0.6,
          size.height * 0.52)
      ..quadraticBezierTo(
          size.width * 0.85, size.height * 0.6, size.width, size.height * 0.5)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF24476B));

    // Road in perspective
    final road = Path()
      ..moveTo(size.width * 0.46, size.height * 0.55)
      ..lineTo(size.width * 0.54, size.height * 0.55)
      ..lineTo(size.width * 0.85, size.height)
      ..lineTo(size.width * 0.15, size.height)
      ..close();
    canvas.drawPath(road, Paint()..color = const Color(0xFF1B2A40));

    // Centre dashes
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = math.max(1.0, size.width * 0.012);
    for (var i = 0; i < 4; i++) {
      final t0 = 0.6 + i * 0.1;
      canvas.drawLine(Offset(size.width * 0.5, size.height * t0),
          Offset(size.width * 0.5, size.height * (t0 + 0.05)), dash);
    }
  }

  void _paintCity(Canvas canvas, Size size) {
    _sky(canvas, size, const [Color(0xFF231B4A), Color(0xFF3A2D6B)]);

    // Skyline
    const buildings = [
      (0.00, 0.12, 0.45),
      (0.12, 0.10, 0.30),
      (0.22, 0.14, 0.55),
      (0.36, 0.10, 0.38),
      (0.46, 0.16, 0.62),
      (0.62, 0.12, 0.42),
      (0.74, 0.14, 0.52),
      (0.88, 0.12, 0.35),
    ];
    final body = Paint()..color = const Color(0xFF1C1A3A);
    final window = Paint()
      ..color = const Color(0xFFFFC66B).withValues(alpha: 0.6);
    for (final (x, w, h) in buildings) {
      final rect = Rect.fromLTWH(size.width * x, size.height * (0.8 - h),
          size.width * w, size.height * h);
      canvas.drawRect(rect, body);
      // A few lit windows
      final cell = size.width * 0.025;
      for (var wy = rect.top + cell;
          wy < rect.bottom - cell;
          wy += cell * 2.2) {
        for (var wx = rect.left + cell * 0.8;
            wx < rect.right - cell;
            wx += cell * 1.8) {
          if (((wx * 7 + wy * 3).floor() % 3) == 0) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, cell * 0.8, cell), window);
          }
        }
      }
    }

    // Street
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.8, size.width, size.height * 0.2),
      Paint()..color = const Color(0xFF151329),
    );
  }

  void _paintRoute(Canvas canvas, Size size) {
    // Dashed route line
    final routePaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.9)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final routePath = Path()
      ..moveTo(size.width * 0.1, size.height * 0.85)
      ..cubicTo(size.width * 0.2, size.height * 0.7, size.width * 0.4,
          size.height * 0.6, size.width * 0.5, size.height * 0.5)
      ..cubicTo(size.width * 0.65, size.height * 0.4, size.width * 0.8,
          size.height * 0.35, size.width * 0.9, size.height * 0.25);

    for (final metric in routePath.computeMetrics()) {
      double dist = 0;
      const dashLen = 5.0;
      const gapLen = 4.0;
      while (dist < metric.length) {
        final end = math.min(dist + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), routePaint);
        dist += dashLen + gapLen;
      }
    }

    // End waypoint glow
    final end = Offset(size.width * 0.9, size.height * 0.25);
    canvas.drawCircle(
        end,
        7,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(end, 4, Paint()..color = AppColors.accent);
    canvas.drawCircle(end, 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RouteThumbPainter old) =>
      old.routeType != routeType;
}
