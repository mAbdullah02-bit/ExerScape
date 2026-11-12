import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

enum LegendShape { dot, square, line }

/// Colored marker + label for chart legends.
class LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final LegendShape shape;

  const LegendItem({
    super.key,
    required this.label,
    required this.color,
    this.shape = LegendShape.dot,
  });

  @override
  Widget build(BuildContext context) {
    final marker = switch (shape) {
      LegendShape.dot => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      LegendShape.square => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3))),
      LegendShape.line => Container(
          width: 24,
          height: 3,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marker,
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
