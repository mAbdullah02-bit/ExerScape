import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/home/hero_progress_card.dart';
import '../../widgets/home/home_header.dart';
import '../../widgets/home/weekly_activity_card.dart';
import '../../widgets/session/latest_workout_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (provider.isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.background, body: LoadingView());
    }
    final latest = provider.latestSession;
    const gap = SizedBox(height: 20);
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HomeHeader(),
              gap,
              const Padding(padding: pad, child: HeroProgressCard()),
              const SizedBox(height: 24),
              const Padding(padding: pad, child: WeeklyActivityCard()),
              gap,
              Padding(
                padding: pad,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Latest workout',
                      actionLabel: latest == null ? null : AppStrings.seeAll,
                      onAction: () => context.go('/history'),
                    ),
                    const SizedBox(height: 12),
                    if (latest != null)
                      LatestWorkoutCard(session: latest)
                    else
                      const AppCard(
                        child: EmptyState(
                          icon: Icons.directions_bike_rounded,
                          title: AppStrings.noSessionsTitle,
                          message: AppStrings.noSessionsBody,
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
