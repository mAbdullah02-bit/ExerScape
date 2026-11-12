import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../charts/weekly_bar_chart.dart';
import '../common/app_card.dart';
import '../common/pill_label.dart';

/// Mon–Sun distance bars for the current week; today is highlighted.
class WeeklyActivityCard extends StatelessWidget {
  const WeeklyActivityCard({super.key});

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final weekly = provider.weekly;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text('Weekly activity',
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sectionTitle),
              ),
              SizedBox(width: 8),
              PillLabel(text: 'This week'),
            ],
          ),
          const SizedBox(height: 20),
          WeeklyBarChart(
            distances:
                weekly.dailyDistanceKm.map(provider.distanceValue).toList(),
            labels: _dayLabels,
            highlightIndex: weekly.todayIndex,
            valueLabel: (v) =>
                '${v.toStringAsFixed(1)} ${provider.distanceUnit}',
          ),
        ],
      ),
    );
  }
}
