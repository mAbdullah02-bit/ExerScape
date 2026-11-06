import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Generic metric tile: icon + value + label
class MetricTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? iconColor;
  final bool compact;

  const MetricTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 32 : 36,
          height: compact ? 32 : 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: compact ? 16 : 18),
        ),
        SizedBox(height: compact ? 6 : 8),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: compact ? 15 : 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 2),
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
