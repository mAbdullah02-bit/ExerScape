import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/workout_session.dart';

/// Intensity level badge pill (Low / Medium / High)
class IntensityBadge extends StatelessWidget {
  final IntensityLevel level;
  final double fontSize;

  const IntensityBadge({super.key, required this.level, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    final color = switch (level) {
      IntensityLevel.low => AppColors.intensityLow,
      IntensityLevel.medium => AppColors.intensityMedium,
      IntensityLevel.high => AppColors.intensityHigh,
    };
    final label = switch (level) {
      IntensityLevel.low => 'Low',
      IntensityLevel.medium => 'Medium',
      IntensityLevel.high => 'High',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
