import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/intensity_level.dart';
import 'pill_label.dart';

/// Intensity level badge pill (Low / Medium / High).
/// A null [level] means the ride was not classified (no heart-rate data).
class IntensityBadge extends StatelessWidget {
  final IntensityLevel? level;
  final double fontSize;

  const IntensityBadge({super.key, required this.level, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    final l = level;
    return PillLabel(
      text: l?.label ?? 'No HR',
      color: l == null ? AppColors.textFaint : AppColors.intensity(l),
      fontSize: fontSize,
      outlined: true,
    );
  }
}
