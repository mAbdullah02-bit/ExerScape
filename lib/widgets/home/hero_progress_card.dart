import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../models/goal.dart';
import '../../providers/app_provider.dart';
import '../charts/donut_gauge.dart';
import '../common/app_card.dart';
import '../common/icon_stat.dart';

/// "THIS WEEK — Keep the momentum" card with the weekly goal donut.
class HeroProgressCard extends StatelessWidget {
  const HeroProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final weekly = provider.weekly;
    final goal = provider.primaryGoal;
    final progress = goal?.progressRatio ?? 0;
    final pct = (progress * 100).round();

    final headline = switch (progress) {
      >= 1 => 'Goal smashed!',
      >= 0.5 => 'Keep the momentum',
      > 0 => 'Good start',
      _ => 'Ready to ride?',
    };
    final subtitle = goal == null
        ? 'Set a goal to track your progress'
        : '$pct% of your ${goal.label.toLowerCase()} goal';
    final centerLabel = goal == null
        ? ''
        : goal.type == GoalType.distance
            ? provider.formatDistance(goal.target, decimals: 0)
            : goal.targetFormatted;

    return AppCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('THIS WEEK', style: AppTextStyles.overline),
                    const SizedBox(height: 4),
                    Text(headline, style: AppTextStyles.heroTitle),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppTextStyles.body.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              DonutGauge(
                progress: progress,
                centerValue: goal == null ? '--' : '$pct%',
                centerLabel: centerLabel,
                color:
                    progress >= 1 ? AppColors.successGreen : AppColors.accent,
                size: 90,
                strokeWidth: 8,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: IconStat(
                  icon: Icons.straighten_rounded,
                  value: provider.formatDistance(weekly.distanceKm),
                  label: 'Distance',
                ),
              ),
              Expanded(
                child: IconStat(
                  icon: Icons.timer_outlined,
                  value: Formatters.hoursMinutes(weekly.activeTime),
                  label: 'Active Time',
                ),
              ),
              Expanded(
                child: IconStat(
                  icon: Icons.repeat_rounded,
                  value: '${weekly.sessions}',
                  label: 'Sessions',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
