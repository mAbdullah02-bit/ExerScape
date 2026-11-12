import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../models/app_notification.dart';
import '../../providers/app_provider.dart';

/// Bottom navigation shell that persists across main tabs. Also shows an
/// in-app banner when a notification arrives (ride synced, goal hit...).
class MainShell extends StatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  static const _tabs = [
    _NavTab(icon: Icons.home_rounded, label: AppStrings.navHome, path: '/home'),
    _NavTab(
        icon: Icons.history_rounded,
        label: AppStrings.navHistory,
        path: '/history'),
    _NavTab(
        icon: Icons.bar_chart_rounded,
        label: AppStrings.navAnalytics,
        path: '/analytics'),
    _NavTab(
        icon: Icons.flag_rounded, label: AppStrings.navGoals, path: '/goals'),
    _NavTab(
        icon: Icons.person_rounded,
        label: AppStrings.navProfile,
        path: '/profile'),
  ];

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  StreamSubscription<AppNotification>? _sub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??=
        context.read<AppProvider>().incomingNotifications.listen(_showBanner);
  }

  void _showBanner(AppNotification n) {
    if (!mounted || !context.read<AppProvider>().pushNotifications) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cardSecondary,
        content: Text(n.title),
        action: n.sessionId == null
            ? null
            : SnackBarAction(
                label: 'View',
                textColor: AppColors.accent,
                onPressed: () => context.push('/detail/${n.sessionId}'),
              ),
      ));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  int _locationToTabIndex(String location) {
    for (int i = 0; i < MainShell._tabs.length; i++) {
      if (location.startsWith(MainShell._tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _locationToTabIndex(location);

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppDimens.navBarHeight,
            child: Row(
              children: List.generate(MainShell._tabs.length, (i) {
                final tab = MainShell._tabs[i];
                final isSelected = i == currentIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      context.read<AppProvider>().setTabIndex(i);
                      context.go(tab.path);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accentSoft
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusPill),
                          ),
                          child: Icon(
                            tab.icon,
                            size: 22,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textFaint,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab {
  final IconData icon;
  final String label;
  final String path;
  const _NavTab({required this.icon, required this.label, required this.path});
}
