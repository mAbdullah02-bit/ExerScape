import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../charts/donut_gauge.dart';
import '../common/app_card.dart';
import '../common/pill_label.dart';
import '../health/log_weight_sheet.dart';
import 'weight_goal_sheet.dart';

/// Weight goal on the Goals screen: start → current → target with progress.
class WeightGoalCard extends StatelessWidget {
  const WeightGoalCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final goal = p.weightGoal;
    final current = p.latestWeight;

    if (current == null) {
      return AppCard(
        radius: AppDimens.radiusMd,
        onTap: () => showLogWeightSheet(context),
        child: const _Prompt(
          icon: Icons.scale_outlined,
          title: 'Track your weight',
          message: 'Log your first weigh-in to set a weight goal.',
          action: 'Log weight',
        ),
      );
    }
    if (goal == null) {
      return AppCard(
        radius: AppDimens.radiusMd,
        onTap: () => showWeightGoalSheet(context),
        child: const _Prompt(
          icon: Icons.flag_outlined,
          title: 'Set a weight goal',
          message: 'Pick a target weight and track your progress.',
          action: 'Set goal',
        ),
      );
    }

    final progress = goal.progress(current.kg);
    final achieved = goal.isAchieved(current.kg);
    final color = achieved ? AppColors.successGreen : AppColors.accent;
    final remaining = goal.remaining(current.kg).abs();

    return AppCard(
      radius: AppDimens.radiusMd,
      borderColor:
          achieved ? AppColors.successGreen.withValues(alpha: 0.3) : null,
      child: Row(
        children: [
          DonutGauge(
            progress: progress,
            centerValue: achieved ? '✓' : '${(progress * 100).round()}%',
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
                        goal.isLoss ? 'Lose weight' : 'Gain weight',
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (achieved)
                      const PillLabel(
                          text: 'Achieved',
                          color: AppColors.successGreen,
                          fontSize: 10),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${p.formatWeight(goal.startKg)} → ${p.formatWeight(goal.targetKg)}',
                  style:
                      const TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.chartTrack,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  achieved
                      ? 'Now ${p.formatWeight(current.kg)}'
                      : 'Now ${p.formatWeight(current.kg)} • ${p.formatWeight(remaining)} to go',
                  style: AppTextStyles.captionFaint,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            onPressed: () => showWeightGoalSheet(context),
            tooltip: 'Edit weight goal',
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

class _Prompt extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String action;
  const _Prompt(
      {required this.icon,
      required this.title,
      required this.message,
      required this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.itemTitle),
              const SizedBox(height: 2),
              Text(message, style: AppTextStyles.body),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(action, style: AppTextStyles.link),
      ],
    );
  }
}
