import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/formatters.dart';
import '../../models/achievement.dart';

/// Resolves an achievement icon key to a Material icon.
IconData achievementIcon(String key) => switch (key) {
      'trophy' => Icons.emoji_events_rounded,
      'sunrise' => Icons.wb_sunny_rounded,
      'mountain' => Icons.landscape_rounded,
      'crown' => Icons.workspace_premium_rounded,
      'bike' => Icons.directions_bike_rounded,
      'timer' => Icons.timer_rounded,
      'fire' => Icons.local_fire_department_rounded,
      'explore' => Icons.explore_rounded,
      'road' => Icons.add_road_rounded,
      _ => Icons.military_tech_rounded,
    };

/// Compact achievement chip. [detailed] adds the description + date (used on
/// the Achievements screen); locked achievements are dimmed.
class MilestoneBadge extends StatelessWidget {
  final Achievement achievement;
  final bool detailed;

  const MilestoneBadge(
      {super.key, required this.achievement, this.detailed = false});

  @override
  Widget build(BuildContext context) {
    final earned = achievement.isEarned;
    final color = earned ? AppColors.accent : AppColors.textFaint;
    return Opacity(
      opacity: earned ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSecondary,
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
          border: Border.all(
              color: earned ? AppColors.accentBorder : AppColors.border),
        ),
        padding:
            EdgeInsets.symmetric(horizontal: 12, vertical: detailed ? 12 : 8),
        child: Row(
          children: [
            Icon(
                earned
                    ? achievementIcon(achievement.icon)
                    : Icons.lock_outline_rounded,
                color: color,
                size: detailed ? 24 : 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (detailed) ...[
                    const SizedBox(height: 2),
                    Text(achievement.description,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 11)),
                    if (earned)
                      Text('Earned ${Formatters.date(achievement.earnedOn!)}',
                          style: const TextStyle(
                              color: AppColors.accent, fontSize: 10)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
