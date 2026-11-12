import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/app_text_styles.dart';
import '../../models/goal.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/common/section_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/goals/consistency_row.dart';
import '../../widgets/goals/goal_card.dart';
import '../../widgets/goals/goal_editor_sheet.dart';
import '../../widgets/goals/goals_summary_card.dart';
import '../../widgets/goals/milestone_badge.dart';
import '../../widgets/goals/weight_goal_card.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (provider.isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.background, body: LoadingView());
    }
    final goals = provider.goals;
    final achieved = goals.where((g) => g.isAchieved).length;
    final earned = provider.milestones;
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showGoalEditorSheet(context),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New goal'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                title: 'Goals',
                subtitle: 'Track your weekly and monthly targets',
              ),
              const SizedBox(height: 20),
              Padding(
                padding: pad,
                child:
                    GoalsSummaryCard(achieved: achieved, total: goals.length),
              ),
              const SizedBox(height: 20),
              if (goals.isEmpty)
                Padding(
                  padding: pad,
                  child: AppCard(
                    child: EmptyState(
                      icon: Icons.flag_outlined,
                      title: 'No goals yet',
                      message: 'Set a distance, ride or active-time target.',
                      actionLabel: 'Create a goal',
                      onAction: () => showGoalEditorSheet(context),
                    ),
                  ),
                ),
              for (final period in GoalPeriod.values)
                if (goals.any((g) => g.period == period))
                  Padding(
                    padding: pad,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${period.label} goals',
                            style: AppTextStyles.sectionTitle),
                        const SizedBox(height: 10),
                        for (final goal
                            in goals.where((g) => g.period == period))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GoalCard(
                              goal: goal,
                              onEdit: () =>
                                  showGoalEditorSheet(context, goal: goal),
                            ),
                          ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
              const Padding(
                padding: pad,
                child: Text('Weight goal', style: AppTextStyles.sectionTitle),
              ),
              const SizedBox(height: 10),
              const Padding(padding: pad, child: WeightGoalCard()),
              const SizedBox(height: 16),
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'This week',
                  subtitle: '${provider.weekly.sessions} rides',
                  child: ConsistencyRow(
                    activeDays: provider.weeklyConsistency,
                    todayIndex: provider.weekly.todayIndex,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: pad,
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: 'Earned milestones',
                        actionLabel: AppStrings.seeAll,
                        onAction: () => context.push('/achievements'),
                      ),
                      const SizedBox(height: 14),
                      if (earned.isEmpty)
                        const Text(
                          'Complete rides to unlock milestones.',
                          style: AppTextStyles.body,
                        )
                      else
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 2.8,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          children: earned
                              .take(4)
                              .map((a) => MilestoneBadge(achievement: a))
                              .toList(),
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
}
