import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// A selectable unit-system row. Must be placed under a [RadioGroup].
class UnitOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;

  const UnitOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => RadioListTile<String>(
        value: value,
        activeColor: AppColors.accent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(title,
            style: const TextStyle(
                color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      );
}
