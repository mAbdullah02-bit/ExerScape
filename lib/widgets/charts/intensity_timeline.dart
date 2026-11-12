import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/session_details.dart';
import '../../models/intensity_level.dart';
import '../common/legend_item.dart';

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
            for (final level in IntensityLevel.values) ...[
              LegendItem(
                label: level.label,
                color: AppColors.intensity(level),
                shape: LegendShape.square,
              ),
              const SizedBox(width: 16),
            ],
          ],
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
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.chartTrack);
    for (final seg in segments) {
      final x1 = size.width * seg.startPercent;
      final x2 = size.width * seg.endPercent;
      canvas.drawRect(
        Rect.fromLTWH(x1, 0, x2 - x1, size.height),
        Paint()..color = AppColors.intensity(seg.level),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) =>
      old.segments != segments;
}
