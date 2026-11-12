import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../providers/app_provider.dart';
import '../common/square_icon_button.dart';
import '../common/user_avatar.dart';

/// Avatar + greeting + notification bell.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final user = provider.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding, 16, AppDimens.pagePadding, 0),
      child: Row(
        children: [
          UserAvatar(
            initials: user.avatarInitials,
            style: user.avatarStyle,
            image: provider.avatarImage,
            size: AppDimens.avatarSm,
            onTap: () => context.go('/profile'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.greeting,
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SquareIconButton(
            icon: Icons.notifications_outlined,
            iconSize: 20,
            tooltip: 'Notifications',
            badgeCount: provider.unreadCount,
            onTap: () => context.push('/notifications'),
          ),
        ],
      ),
    );
  }
}
