import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../core/app_colors.dart';
import '../../models/workout_session.dart';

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
      case RouteType.coast:
        _paintCoast(canvas, size);
      case RouteType.forest:
        _paintForest(canvas, size);
      case RouteType.desert:
        _paintDesert(canvas, size);
    }
    _paintRoute(canvas, size);
  }

  void _paintMountain(Canvas canvas, Size size) {
    // Sky gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1A2D5A), Color(0xFF2A4B8A)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Background mountain
    final bgMtnPaint = Paint()..color = const Color(0xFF1E3875);
    final bgPath = Path()
      ..moveTo(0, size.height * 0.75)
      ..lineTo(size.width * 0.3, size.height * 0.3)
      ..lineTo(size.width * 0.65, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.35)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bgPath, bgMtnPaint);

    // Foreground mountain with snow
    final fgMtnPaint = Paint()..color = const Color(0xFF243E72);
    final fgPath = Path()
      ..moveTo(0, size.height * 0.85)
      ..lineTo(size.width * 0.2, size.height * 0.42)
      ..lineTo(size.width * 0.5, size.height * 0.18)
      ..lineTo(size.width * 0.8, size.height * 0.45)
      ..lineTo(size.width, size.height * 0.6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fgPath, fgMtnPaint);

    // Snow cap
    final snowPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final snowPath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.18)
      ..lineTo(size.width * 0.42, size.height * 0.32)
      ..lineTo(size.width * 0.5, size.height * 0.3)
      ..lineTo(size.width * 0.58, size.height * 0.32)
      ..close();
    canvas.drawPath(snowPath, snowPaint);

    // Ground
    final groundPaint = Paint()..color = const Color(0xFF1A2E55);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.85, size.width, size.height * 0.15),
      groundPaint,
    );
  }

  void _paintCoast(Canvas canvas, Size size) {
    // Sky
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1A3A6B), Color(0xFF2D6B9E)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Ocean
    final oceanPaint = Paint()..color = const Color(0xFF1A4D7A);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.3),
      oceanPaint,
    );

    // Beach/shore
    final sandPaint = Paint()..color = const Color(0xFF3D5A80);
    final shorePath = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.5, size.height * 0.68,
        size.width, size.height * 0.75,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(shorePath, sandPaint);

    // Wave lines
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 3; i++) {
      final y = size.height * (0.58 + i * 0.04);
      final wavePath = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * 0.25, y - 3, size.width * 0.5, y)
        ..quadraticBezierTo(size.width * 0.75, y + 3, size.width, y);
      canvas.drawPath(wavePath, wavePaint);
    }
  }

  void _paintForest(Canvas canvas, Size size) {
    // Sky
    final skyPaint = Paint()..color = const Color(0xFF1A2E1A);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.4), skyPaint);

    // Forest floor
    final floorPaint = Paint()..color = const Color(0xFF1A2E1A);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.75, size.width, size.height * 0.25),
      floorPaint,
    );

    // Trees
    final treePaint = Paint()..color = const Color(0xFF2D5A2D);
    final treeDarkPaint = Paint()..color = const Color(0xFF1E3D1E);
    final treePositions = [0.1, 0.3, 0.5, 0.7, 0.9, 0.0, 0.2, 0.6, 0.85];
    final treeHeights = [0.65, 0.5, 0.7, 0.55, 0.6, 0.72, 0.48, 0.63, 0.57];
    for (int i = 0; i < treePositions.length; i++) {
      final x = size.width * treePositions[i];
      final treeH = size.height * treeHeights[i];
      final baseY = size.height * 0.8;
      final p = i.isEven ? treePaint : treeDarkPaint;
      final treePath = Path()
        ..moveTo(x, baseY - treeH)
        ..lineTo(x - 12, baseY)
        ..lineTo(x + 12, baseY)
        ..close();
      canvas.drawPath(treePath, p);
    }
  }

  void _paintDesert(Canvas canvas, Size size) {
    // Sky gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3D2B1A), Color(0xFF7A4A1E)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Sun
    final sunPaint = Paint()..color = const Color(0xFFFFA040).withValues(alpha: 0.7);
    canvas.drawCircle(
      Offset(size.width * 0.75, size.height * 0.25),
      size.width * 0.1,
      sunPaint,
    );

    // Dunes
    final dunePaint = Paint()..color = const Color(0xFF6B4C1A);
    final dunePath = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.3, size.height * 0.4,
        size.width * 0.6, size.height * 0.6,
      )
      ..quadraticBezierTo(
        size.width * 0.8, size.height * 0.75,
        size.width, size.height * 0.5,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(dunePath, dunePaint);

    final dunePaint2 = Paint()..color = const Color(0xFF8B6230);
    final dunePath2 = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.5, size.height * 0.5,
        size.width, size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(dunePath2, dunePaint2);
  }

  void _paintRoute(Canvas canvas, Size size) {
    // Dashed route line
    final routePaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.9)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Simple curved route path
    final routePath = Path()
      ..moveTo(size.width * 0.1, size.height * 0.85)
      ..cubicTo(
        size.width * 0.2, size.height * 0.7,
        size.width * 0.4, size.height * 0.6,
        size.width * 0.5, size.height * 0.5,
      )
      ..cubicTo(
        size.width * 0.65, size.height * 0.4,
        size.width * 0.8, size.height * 0.35,
        size.width * 0.9, size.height * 0.25,
      );

    // Draw dashed
    final pathMetrics = routePath.computeMetrics();
    for (final metric in pathMetrics) {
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
    final glowPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.25),
      7,
      glowPaint,
    );
    final dotPaint = Paint()..color = AppColors.accent;
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.25),
      4,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.25),
      2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _RouteThumbPainter old) => old.routeType != routeType;
}
