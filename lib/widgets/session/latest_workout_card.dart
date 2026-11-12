import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../models/workout_session.dart';
import '../charts/intensity_stacked_bar.dart';
import '../common/app_card.dart';
import '../common/intensity_badge.dart';
import '../common/route_thumb.dart';
import 'session_meta_row.dart';

/// Large card for the most recent session on Home.
class LatestWorkoutCard extends StatelessWidget {
  final WorkoutSession session;

  const LatestWorkoutCard({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/detail/${session.id}'),
      child: Column(
        children: [
          Row(
            children: [
              RouteThumb(routeType: session.routeType, width: 72, height: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.routeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.sectionTitle
                            .copyWith(fontWeight: FontWeight.w700)),
                    Text(Formatters.relative(session.endedAt),
                        style: AppTextStyles.captionFaint),
                    const SizedBox(height: 4),
                    SessionMetaRow(session: session),
                    const SizedBox(height: 6),
                    IntensityBadge(
                        level: session.hasIntensity
                            ? session.dominantIntensity
                            : null),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppColors.textFaint),
            ],
          ),
          const SizedBox(height: 14),
          IntensityStackedBar(distribution: session.intensityDistribution),
        ],
      ),
    );
  }
}
