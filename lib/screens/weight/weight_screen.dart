import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../models/body_metrics.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/icon_stat.dart';
import '../../widgets/common/section_card.dart';
import '../../widgets/common/segmented_tabs.dart';
import '../../widgets/common/stat_strip.dart';
import '../../widgets/goals/weight_goal_card.dart';
import '../../widgets/health/bmi_card.dart';
import '../../widgets/health/log_weight_sheet.dart';
import '../../widgets/health/weight_change_label.dart';
import '../../widgets/health/weight_trend_chart.dart';

/// Weight history: stats, trend chart by range, goal, BMI and all entries.
class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  static const _ranges = {'1M': 30, '3M': 91, '6M': 182, 'All': 0};
  String _range = '3M';

  List<WeightEntry> _inRange(List<WeightEntry> all) {
    final days = _ranges[_range]!;
    if (days == 0 || all.isEmpty) return all;
    final from = all.first.recordedAt.subtract(Duration(days: days));
    return all.where((e) => !e.recordedAt.isBefore(from)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final all = p.weights;
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Weight')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showLogWeightSheet(context),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log weight'),
      ),
      body: all.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.scale_outlined,
                title: 'No weigh-ins yet',
                message: 'Log your weight to start tracking your progress.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const SizedBox(height: 8),
                Padding(
                  padding: pad,
                  child: StatStrip(children: [
                    IconStat(
                        icon: Icons.scale_outlined,
                        value: p.formatWeight(all.first.kg),
                        label: 'Current'),
                    IconStat(
                        icon: Icons.south_rounded,
                        value: p.formatWeight(
                            all.map((e) => e.kg).reduce(math.min)),
                        label: 'Lowest'),
                    IconStat(
                        icon: Icons.north_rounded,
                        value: p.formatWeight(
                            all.map((e) => e.kg).reduce(math.max)),
                        label: 'Highest'),
                  ]),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: pad,
                  child: SectionCard(
                    title: 'Trend',
                    trailing: SegmentedTabs(
                      tabs: _ranges.keys.toList(),
                      selected: _range,
                      onChanged: (r) => setState(() => _range = r),
                    ),
                    child:
                        WeightTrendChart(entries: _inRange(all), height: 160),
                  ),
                ),
                const SizedBox(height: 16),
                const Padding(padding: pad, child: WeightGoalCard()),
                const SizedBox(height: 16),
                const Padding(padding: pad, child: BmiCard()),
                const SizedBox(height: 20),
                const Padding(
                  padding: pad,
                  child:
                      Text('All weigh-ins', style: AppTextStyles.sectionTitle),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < all.length; i++)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppDimens.pagePadding, 0, AppDimens.pagePadding, 8),
                    child: _EntryTile(
                      entry: all[i],
                      previous: i + 1 < all.length ? all[i + 1] : null,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final WeightEntry entry;
  final WeightEntry? previous;
  const _EntryTile({required this.entry, this.previous});

  @override
  Widget build(BuildContext context) {
    final p = context.read<AppProvider>();
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showConfirmDialog(context,
          title: 'Delete weigh-in?',
          message:
              '${p.formatWeight(entry.kg)} on ${Formatters.date(entry.recordedAt)}'),
      onDismissed: (_) => p.deleteWeight(entry.id),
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.formatWeight(entry.kg),
                      style: AppTextStyles.itemTitle),
                  Text(
                    '${Formatters.date(entry.recordedAt)} • ${Formatters.time(entry.recordedAt)}',
                    style: AppTextStyles.captionFaint,
                  ),
                ],
              ),
            ),
            if (previous != null)
              WeightChangeLabel(changeKg: entry.kg - previous!.kg),
          ],
        ),
      ),
    );
  }
}
