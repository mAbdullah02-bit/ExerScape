import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/workout_session.dart';

/// ML intensity timeline with colored segments (Low/Medium/High)
class IntensityTimeline extends StatelessWidget {
  final List<IntensitySegment> segments;
  final double height;

  const IntensityTimeline({
    super.key,
    required this.segments,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: CustomPaint(
              painter: _TimelinePainter(segments),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _legend('Low', AppColors.intensityLow),
            const SizedBox(width: 16),
            _legend('Medium', AppColors.intensityMedium),
            const SizedBox(width: 16),
            _legend('High', AppColors.intensityHigh),
          ],
        ),
      ],
    );
  }

  Widget _legend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final List<IntensitySegment> segments;
  _TimelinePainter(this.segments);

  @override
  void paint(Canvas canvas, Size size) {
    for (final seg in segments) {
      final color = switch (seg.level) {
        IntensityLevel.low => AppColors.intensityLow,
        IntensityLevel.medium => AppColors.intensityMedium,
        IntensityLevel.high => AppColors.intensityHigh,
      };
      final x1 = size.width * seg.startPercent;
      final x2 = size.width * seg.endPercent;
      canvas.drawRect(
        Rect.fromLTWH(x1, 0, x2 - x1, size.height),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) => old.segments != segments;
}
