import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';

/// On/off filter chip (e.g. "High" intensity filter on History).
class ToggleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const ToggleChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.activeColor = AppColors.intensityHigh,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? activeColor : AppColors.textFaint;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.1)
              : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(AppDimens.radiusXs),
          border: Border.all(
            color: selected
                ? activeColor.withValues(alpha: 0.4)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 15),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                  color: fg, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
