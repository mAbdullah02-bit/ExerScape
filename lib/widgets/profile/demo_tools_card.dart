import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../providers/app_provider.dart';
import '../common/confirm_dialog.dart';
import '../common/settings_tile.dart';

/// Demo helpers for the December frontend demo. Hidden when
/// `--dart-define=EXERSCAPE_DEMO_TOOLS=false`.
class DemoToolsCard extends StatefulWidget {
  const DemoToolsCard({super.key});

  @override
  State<DemoToolsCard> createState() => _DemoToolsCardState();
}

class _DemoToolsCardState extends State<DemoToolsCard> {
  String? _busy;

  Future<void> _guard(String key, Future<String> Function() action) async {
    if (_busy != null) return;
    setState(() => _busy = key);
    try {
      final msg = await action();
      if (mounted) showAppSnackBar(context, msg);
    } catch (e) {
      if (mounted) showAppSnackBar(context, 'Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _spinnerOr(String key, Widget fallback) => _busy == key
      ? const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.accent))
      : fallback;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    return SettingsGroup(children: [
      SettingsTile(
        icon: Icons.vrpano_outlined,
        label: 'Simulate a VR ride upload',
        subtitle: 'Creates a ride as if the Quest just synced it',
        trailing: _spinnerOr('sim',
            const Icon(Icons.play_arrow_rounded, color: AppColors.accent)),
        onTap: () => _guard('sim', () async {
          final s = await provider.simulateVrSession();
          if (s != null && context.mounted) context.push('/detail/${s.id}');
          return 'Simulated ride uploaded: ${s?.routeName ?? ''}';
        }),
      ),
      SettingsTile(
        icon: Icons.dataset_outlined,
        label: 'Load sample history',
        subtitle: '8 weeks of realistic generated rides',
        trailing: _spinnerOr(
            'seed',
            const Icon(Icons.download_rounded,
                color: AppColors.textMuted, size: 20)),
        onTap: () => _guard('seed', () async {
          final n = await provider.seedDemoHistory();
          return 'Added $n sample rides';
        }),
      ),
      SettingsTile(
        icon: Icons.delete_sweep_outlined,
        label: 'Clear rides & achievements',
        labelColor: AppColors.intensityHigh,
        iconColor: AppColors.intensityHigh,
        trailing: _spinnerOr('clear', const SizedBox.shrink()),
        onTap: () async {
          final ok = await showConfirmDialog(
            context,
            title: 'Clear all activity?',
            message:
                'Deletes every ride, achievement and notification for this account. Goals and profile are kept.',
            confirmLabel: 'Clear',
          );
          if (!ok) return;
          await _guard('clear', () async {
            await provider.clearActivity();
            return 'Activity cleared';
          });
        },
      ),
    ]);
  }
}
