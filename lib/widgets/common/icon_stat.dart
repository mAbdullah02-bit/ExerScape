import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';

/// Centered icon + value + label (used in hero cards and stat strips).
class IconStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;
  final double iconSize;

  const IconStat({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor = AppColors.accent,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: iconSize),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppTextStyles.statValue),
        ),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
