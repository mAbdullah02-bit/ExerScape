import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../../widgets/goals/milestone_badge.dart';

/// Every achievement, earned ones first.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final all = context.watch<AppProvider>().achievements;
    final earned = all.where((a) => a.isEarned).toList()
      ..sort((a, b) => b.earnedOn!.compareTo(a.earnedOn!));
    final locked = all.where((a) => !a.isEarned).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Achievements')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding, 8, AppDimens.pagePadding, 32),
        children: [
          Text('${earned.length} of ${all.length} unlocked',
              style: AppTextStyles.body),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: all.isEmpty ? 0 : earned.length / all.length,
              backgroundColor: AppColors.chartTrack,
              valueColor: const AlwaysStoppedAnimation(AppColors.accent),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 24),
          if (earned.isNotEmpty) ...[
            const Text('Unlocked', style: AppTextStyles.sectionTitle),
            const SizedBox(height: 10),
            for (final a in earned)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MilestoneBadge(achievement: a, detailed: true),
              ),
            const SizedBox(height: 14),
          ],
          if (locked.isNotEmpty) ...[
            const Text('Locked', style: AppTextStyles.sectionTitle),
            const SizedBox(height: 10),
            for (final a in locked)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MilestoneBadge(achievement: a, detailed: true),
              ),
          ],
        ],
      ),
    );
  }
}
