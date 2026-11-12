import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../providers/app_provider.dart';
import '../common/pill_label.dart';

/// "-1.2 kg" pill. Green when moving towards the weight goal, red when away
/// from it, neutral when there is no goal.
class WeightChangeLabel extends StatelessWidget {
  final double changeKg;
  final String? suffix;

  const WeightChangeLabel({super.key, required this.changeKg, this.suffix});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final goal = p.weightGoal;
    final flat = changeKg.abs() < 0.05;
    Color color = AppColors.textMuted;
    if (!flat && goal != null) {
      final good = goal.isLoss ? changeKg < 0 : changeKg > 0;
      color = good ? AppColors.successGreen : AppColors.intensityHigh;
    }
    final sign = changeKg > 0 ? '+' : '';
    return PillLabel(
      text:
          '$sign${p.weightValue(changeKg).toStringAsFixed(1)} ${p.weightUnit}${suffix == null ? '' : ' $suffix'}',
      color: color,
      icon: flat
          ? Icons.trending_flat_rounded
          : changeKg < 0
              ? Icons.trending_down_rounded
              : Icons.trending_up_rounded,
    );
  }
}
