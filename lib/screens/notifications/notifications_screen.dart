import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/notifications/notification_tile.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final items = provider.notifications;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Notifications'), actions: [
        if (provider.unreadCount > 0)
          TextButton(
            onPressed: provider.markAllNotificationsRead,
            child: const Text('Mark all read'),
          ),
      ]),
      body: items.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'You’re all caught up',
                message:
                    'Synced rides, goals and achievements will show up here.',
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppDimens.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppDimens.itemGap),
              itemBuilder: (context, index) {
                final item = items[index];
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: AppColors.intensityHighSoft,
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.intensityHigh),
                  ),
                  onDismissed: (_) => provider.deleteNotification(item.id),
                  child: NotificationTile(
                    notification: item,
                    onTap: () {
                      if (!item.read) provider.markNotificationRead(item.id);
                      final sid = item.sessionId;
                      if (sid != null && provider.sessionById(sid) != null) {
                        context.push('/detail/$sid');
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}
