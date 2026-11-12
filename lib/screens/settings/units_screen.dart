import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/settings_tile.dart';
import '../../widgets/settings/unit_option.dart';

class UnitsScreen extends StatelessWidget {
  const UnitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Units & measurements')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding, 16, AppDimens.pagePadding, 32),
        children: [
          const Text(
              'Choose how distances and speeds appear throughout ExerScape. '
              'Synced to your account.',
              style: AppTextStyles.body),
          const SizedBox(height: 20),
          RadioGroup<String>(
            groupValue: provider.selectedUnit,
            onChanged: (v) {
              if (v != null) provider.setUnit(v);
            },
            child: const SettingsGroup(children: [
              UnitOption(
                title: 'Metric',
                subtitle: 'Kilometres (km) and kilometres per hour (km/h)',
                value: 'Metric',
              ),
              UnitOption(
                title: 'Imperial',
                subtitle: 'Miles (mi) and miles per hour (mph)',
                value: 'Imperial',
              ),
            ]),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(AppDimens.cardPadding),
            decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppDimens.radiusMd)),
            child: Text(
                'Preview: ${provider.formatDistance(18.6)}  •  ${provider.formatSpeed(26.4)}',
                style: const TextStyle(
                    color: AppColors.accent, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
