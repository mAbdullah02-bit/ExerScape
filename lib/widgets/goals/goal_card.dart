import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../models/goal.dart';
import '../../providers/app_provider.dart';
import '../charts/donut_gauge.dart';
import '../common/app_card.dart';
import '../common/pill_label.dart';

/// One goal with donut, progress text, bar and an edit button.
class GoalCard extends StatelessWidget {
  final Goal goal;
  final VoidCallback onEdit;

  const GoalCard({super.key, required this.goal, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final color = goal.isAchieved ? AppColors.successGreen : AppColors.accent;
    final provider = context.watch<AppProvider>();
    final progressText = goal.type == GoalType.distance
        ? '${provider.formatDistance(goal.current)} / ${provider.formatDistance(goal.target, decimals: 0)}'
        : '${goal.currentFormatted} / ${goal.targetFormatted}';
    return AppCard(
      radius: AppDimens.radiusMd,
      borderColor: goal.isAchieved
          ? AppColors.successGreen.withValues(alpha: 0.3)
          : null,
      child: Row(
        children: [
          DonutGauge(
            progress: goal.progressRatio,
            centerValue: goal.isAchieved
                ? '✓'
                : '${(goal.progressRatio * 100).toInt()}%',
            centerLabel: '',
            color: color,
            size: 72,
            strokeWidth: 7,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (goal.isAchieved)
                      const PillLabel(
                        text: 'Achieved',
                        color: AppColors.successGreen,
                        fontSize: 10,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(progressText,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: goal.progressRatio,
                    backgroundColor: AppColors.chartTrack,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            onPressed: onEdit,
            tooltip: 'Edit goal',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.cardSecondary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusXs)),
            ),
            icon: const Icon(Icons.edit_rounded,
                color: AppColors.textFaint, size: 16),
          ),
        ],
      ),
    );
  }
}
