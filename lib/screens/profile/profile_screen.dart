import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/app_provider.dart';
import '../../core/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final user = provider.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              // Profile header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3B5FCC), Color(0xFF2A4BAA)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.accentBorder, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              user.avatarInitials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.background, width: 2),
                            ),
                            child: const Icon(Icons.edit_rounded,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      user.fullName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Lifetime stats
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  padding: const EdgeInsets.symmetric(
                      vertical: 16, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _LifetimeStat(
                        label: 'Rides',
                        value: '${user.totalRides}',
                        icon: Icons.fitness_center_rounded,
                      ),
                      Container(
                          width: 1,
                          height: 40,
                          color: AppColors.border),
                      _LifetimeStat(
                        label: 'Distance',
                        value: '${user.totalDistanceKm} km',
                        icon: Icons.straighten_rounded,
                      ),
                      Container(
                          width: 1,
                          height: 40,
                          color: AppColors.border),
                      _LifetimeStat(
                        label: 'Hours',
                        value: '${user.totalActiveHours}h',
                        icon: Icons.timer_rounded,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // VR Device Connection card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: user.vrDeviceConnected
                          ? AppColors.successGreen.withValues(alpha: 0.3)
                          : AppColors.border,
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: user.vrDeviceConnected
                              ? AppColors.successGreenSoft
                              : AppColors.cardSecondary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.vrpano_rounded,
                          color: user.vrDeviceConnected
                              ? AppColors.successGreen
                              : AppColors.textFaint,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.vrDeviceName,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: user.vrDeviceConnected
                                        ? AppColors.successGreen
                                        : AppColors.textFaint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  user.vrDeviceConnected
                                      ? 'Connected'
                                      : 'Disconnected',
                                  style: TextStyle(
                                    color: user.vrDeviceConnected
                                        ? AppColors.successGreen
                                        : AppColors.textFaint,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14, color: AppColors.textFaint),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Settings list
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _SettingsTile(
                        icon: Icons.straighten_rounded,
                        label: 'Units & Measurements',
                        trailing: const Text(
                          'Metric',
                          style: TextStyle(
                              color: AppColors.textFaint, fontSize: 13),
                        ),
                        onTap: () {},
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _SettingsTile(
                        icon: Icons.favorite_outlined,
                        label: 'Heart Rate Zones',
                        onTap: () {},
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _SettingsTile(
                        icon: Icons.notifications_outlined,
                        label: 'Push Notifications',
                        trailing: Switch(
                          value: provider.pushNotifications,
                          onChanged: (_) => provider.togglePushNotifications(),
                          activeThumbColor: AppColors.accent,
                          activeTrackColor: AppColors.accentSoft,
                        ),
                        onTap: null,
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _SettingsTile(
                        icon: Icons.dark_mode_outlined,
                        label: 'Dark Mode',
                        trailing: Switch(
                          value: provider.isDarkMode,
                          onChanged: (_) => provider.toggleDarkMode(),
                          activeThumbColor: AppColors.accent,
                          activeTrackColor: AppColors.accentSoft,
                        ),
                        onTap: null,
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _SettingsTile(
                        icon: Icons.security_rounded,
                        label: 'Account Security',
                        onTap: () {},
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _SettingsTile(
                        icon: Icons.logout_rounded,
                        label: 'Log Out',
                        labelColor: AppColors.intensityHigh,
                        iconColor: AppColors.intensityHigh,
                        onTap: () => context.go('/login'),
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

class _LifetimeStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _LifetimeStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? labelColor;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.labelColor,
    this.iconColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon,
                color: iconColor ?? AppColors.textMuted, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: labelColor ?? AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            trailing ??
                const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: AppColors.textFaint),
          ],
        ),
      ),
    );
  }
}

