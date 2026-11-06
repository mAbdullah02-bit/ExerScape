import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../core/app_colors.dart';
import '../../models/goal.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/charts/donut_gauge.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final goals = provider.weeklyGoals;
    final achieved = goals.where((g) => g.isAchieved).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Weekly goals',
                subtitle: 'Track your progress',
                trailing: GestureDetector(
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Edit goals',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Summary card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.heroCardGradient,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.accentBorder),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.emoji_events_rounded,
                            color: AppColors.accent, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$achieved of ${goals.length} goals hit',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              achieved == goals.length
                                  ? 'Outstanding week! All goals achieved!'
                                  : 'Keep pushing — you\'re almost there!',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: achieved / goals.length,
                                backgroundColor: AppColors.chartTrack,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                    AppColors.accent),
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Goal cards
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: goals
                      .map((goal) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _GoalCard(goal: goal, onEdit: () {
                              _showEditGoalSheet(context, goal, provider);
                            }),
                          ))
                      .toList(),
                ),
              ),

              // 7-day consistency
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '7-day consistency',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(7, (i) {
                          const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                          const consistency = [
                            true, false, true, false, true, false, false
                          ];
                          return Column(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: consistency[i]
                                      ? AppColors.accentSoft
                                      : AppColors.cardSecondary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: consistency[i]
                                        ? AppColors.accent.withValues(alpha: 0.4)
                                        : AppColors.border,
                                  ),
                                ),
                                child: Icon(
                                  consistency[i]
                                      ? Icons.check_rounded
                                      : Icons.remove_rounded,
                                  color: consistency[i]
                                      ? AppColors.accent
                                      : AppColors.textFaint,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                labels[i],
                                style: const TextStyle(
                                  color: AppColors.textFaint,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Milestones
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Earned milestones',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 2.5,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        children: const [
                          _MilestoneBadge(emoji: 'trophy', title: 'Century Rider'),
                          _MilestoneBadge(emoji: 'sunrise', title: 'Early Bird'),
                          _MilestoneBadge(emoji: 'mountain', title: 'Mountain Goat'),
                          _MilestoneBadge(emoji: 'crown', title: 'Consistency King'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditGoalSheet(
      BuildContext context, Goal goal, AppProvider provider) {
    double newTarget = goal.target;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit ${goal.label}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(Icons.close_rounded,
                          color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Target: ${newTarget.toStringAsFixed(0)} ${goal.unit}',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Slider(
                  value: newTarget,
                  min: 10,
                  max: 200,
                  divisions: 38,
                  activeColor: AppColors.accent,
                  inactiveColor: AppColors.chartTrack,
                  onChanged: (v) => setState(() => newTarget = v),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      provider.updateGoalTarget(goal.id, newTarget);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save goal'),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  final VoidCallback onEdit;

  const _GoalCard({required this.goal, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final color = goal.isAchieved ? AppColors.successGreen : AppColors.accent;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: goal.isAchieved
              ? AppColors.successGreen.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          DonutGauge(
            progress: goal.progressRatio,
            centerValue: goal.isAchieved ? '✓' : '${(goal.progressRatio * 100).toInt()}%',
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      goal.label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (goal.isAchieved)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.successGreenSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Achieved',
                          style: TextStyle(
                            color: AppColors.successGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${goal.currentFormatted} / ${goal.targetFormatted}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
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
          GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.cardSecondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.edit_rounded,
                  color: AppColors.textFaint, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneBadge extends StatelessWidget {
  final String emoji;
  final String title;
  const _MilestoneBadge({required this.emoji, required this.title});

  IconData get _icon => switch (emoji) {
        'trophy' => Icons.emoji_events_rounded,
        'sunrise' => Icons.wb_sunny_rounded,
        'mountain' => Icons.landscape_rounded,
        _ => Icons.workspace_premium_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(_icon, color: AppColors.accent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
