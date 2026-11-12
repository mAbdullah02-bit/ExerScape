import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/formatters.dart';
import '../../models/app_notification.dart';

/// One row on the Notifications screen.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const NotificationTile(
      {super.key, required this.notification, required this.onTap});

  static IconData iconFor(NotificationType t) => switch (t) {
        NotificationType.session => Icons.directions_bike_rounded,
        NotificationType.goal => Icons.flag_rounded,
        NotificationType.achievement => Icons.emoji_events_rounded,
        NotificationType.system => Icons.info_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return Material(
      color: n.read ? AppColors.cardSurface : AppColors.accentSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        side: BorderSide(
            color: n.read ? AppColors.border : AppColors.accentBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(iconFor(n.type), color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(n.body,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(Formatters.relative(n.createdAt),
                        style: const TextStyle(
                            color: AppColors.textFaint, fontSize: 11)),
                  ],
                ),
              ),
              if (!n.read)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: CircleAvatar(
                      radius: 4, backgroundColor: AppColors.accent),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
