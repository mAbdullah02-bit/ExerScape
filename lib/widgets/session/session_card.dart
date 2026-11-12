import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../models/workout_session.dart';
import '../common/app_card.dart';
import '../common/intensity_badge.dart';
import '../common/route_thumb.dart';
import 'session_meta_row.dart';

/// Workout row on the History screen.
class SessionCard extends StatelessWidget {
  final WorkoutSession session;

  const SessionCard({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppDimens.radiusMd,
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/detail/${session.id}'),
      child: Row(
        children: [
          RouteThumb(
            routeType: session.routeType,
            width: 60,
            height: 60,
            borderRadius: BorderRadius.circular(AppDimens.radiusSm),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.routeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.itemTitle),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.date(session.dateTime)} • ${Formatters.time(session.dateTime)}',
                  style: AppTextStyles.captionFaint,
                ),
                const SizedBox(height: 6),
                SessionMetaRow(session: session, fontSize: 12),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IntensityBadge(
                  level:
                      session.hasIntensity ? session.dominantIntensity : null),
              const SizedBox(height: 8),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 12, color: AppColors.textFaint),
            ],
          ),
        ],
      ),
    );
  }
}
