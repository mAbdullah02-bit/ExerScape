import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_bottom_sheet.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/icon_stat.dart';
import '../../widgets/common/settings_tile.dart';
import '../../widgets/common/stat_strip.dart';
import '../../widgets/common/user_avatar.dart';
import '../../widgets/profile/demo_tools_card.dart';
import '../../widgets/profile/profile_sheets.dart';
import '../../widgets/profile/vr_device_card.dart';
import '../../widgets/health/bmi_card.dart';
import '../../widgets/health/weight_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showHeadsetHelp(BuildContext context) {
    showAppBottomSheet<void>(
      context,
      builder: (_) => const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetHeader(title: 'Link your Meta Quest'),
          Text(
            '1. Open ExerScape on your Quest 2.\n'
            '2. Sign in with the same email and password you use here.\n'
            '3. Finish a ride — it uploads automatically and appears in History.\n\n'
            'No internet on the headset? Rides are saved on the Quest and '
            'sync the next time it is online.',
            style: TextStyle(color: AppColors.textMuted, height: 1.6),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final user = provider.user;
    final lifetime = provider.lifetime;
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              UserAvatar(
                initials: user.avatarInitials,
                style: user.avatarStyle,
                image: provider.avatarImage,
                size: AppDimens.avatarLg,
                showEditBadge: true,
                onTap: () => showAvatarEditorSheet(context),
              ),
              const SizedBox(height: 14),
              Text(user.fullName, style: AppTextStyles.pageTitle),
              const SizedBox(height: 4),
              Text(user.email, style: AppTextStyles.body),
              const SizedBox(height: 24),
              Padding(
                padding: pad,
                child: StatStrip(dividerHeight: 40, children: [
                  IconStat(
                    icon: Icons.fitness_center_rounded,
                    value: '${lifetime.totalRides}',
                    label: 'Rides',
                    iconSize: 20,
                  ),
                  IconStat(
                    icon: Icons.straighten_rounded,
                    value: provider.formatDistance(lifetime.totalDistanceKm),
                    label: 'Distance',
                    iconSize: 20,
                  ),
                  IconStat(
                    icon: Icons.timer_rounded,
                    value: Formatters.hoursMinutes(lifetime.totalActiveTime),
                    label: 'Active time',
                    iconSize: 20,
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              const Padding(padding: pad, child: WeightCard()),
              const SizedBox(height: 16),
              const Padding(padding: pad, child: BmiCard()),
              const SizedBox(height: 16),
              Padding(
                padding: pad,
                child: VrDeviceCard(
                  device: provider.primaryDevice,
                  onTap: () => _showHeadsetHelp(context),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: pad,
                child: SettingsGroup(children: [
                  SettingsTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Edit profile',
                    onTap: () => showEditNameSheet(context),
                  ),
                  SettingsTile(
                    icon: Icons.emoji_events_outlined,
                    label: 'Achievements',
                    trailing: Text(
                      '${provider.milestones.length}/${provider.achievements.length}',
                      style: const TextStyle(
                          color: AppColors.textFaint, fontSize: 13),
                    ),
                    onTap: () => context.push('/achievements'),
                  ),
                  SettingsTile(
                    icon: Icons.straighten_rounded,
                    label: 'Units & Measurements',
                    trailing: Text(
                      provider.selectedUnit,
                      style: const TextStyle(
                          color: AppColors.textFaint, fontSize: 13),
                    ),
                    onTap: () => context.push('/units'),
                  ),
                  SettingsTile(
                    icon: Icons.notifications_outlined,
                    label: 'In-app alerts',
                    subtitle: 'Banner when a ride syncs or a goal is hit',
                    trailing: Switch(
                      value: provider.pushNotifications,
                      onChanged: (_) => provider.togglePushNotifications(),
                      activeThumbColor: AppColors.accent,
                      activeTrackColor: AppColors.accentSoft,
                    ),
                  ),
                  SettingsTile(
                    icon: Icons.security_rounded,
                    label: 'Account Security',
                    onTap: () => context.push('/account-security'),
                  ),
                  SettingsTile(
                    icon: Icons.logout_rounded,
                    label: 'Log Out',
                    labelColor: AppColors.intensityHigh,
                    iconColor: AppColors.intensityHigh,
                    onTap: () async {
                      final ok = await showConfirmDialog(
                        context,
                        title: 'Log out?',
                        message:
                            'Your rides stay safe in the cloud. Sign in again any time.',
                        confirmLabel: 'Log out',
                      );
                      if (ok && context.mounted) {
                        await context.read<AuthProvider>().signOut();
                      }
                    },
                  ),
                ]),
              ),
              if (AppConfig.enableDemoTools) ...[
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                      AppDimens.pagePadding + 4, 0, AppDimens.pagePadding, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('DEMO TOOLS', style: AppTextStyles.overline),
                  ),
                ),
                const Padding(padding: pad, child: DemoToolsCard()),
              ],
              const SizedBox(height: 16),
              Text(
                AppConfig.activeBackend == BackendMode.firebase
                    ? 'Connected to Firebase'
                    : 'Offline mock mode',
                style: AppTextStyles.captionFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
