import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../providers/app_provider.dart';
import '../common/app_card.dart';
import 'log_weight_sheet.dart';
import 'weight_change_label.dart';
import 'weight_trend_chart.dart';

/// Profile card: latest weight, 30-day change, mini trend, log button.
class WeightCard extends StatelessWidget {
  const WeightCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final latest = p.latestWeight;
    final change = p.weightChange();

    return AppCard(
      onTap: latest == null ? null : () => context.push('/weight'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.scale_outlined,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                  child: Text('Weight', style: AppTextStyles.cardTitle)),
              if (latest != null)
                const Text('History', style: AppTextStyles.link),
            ],
          ),
          const SizedBox(height: 14),
          if (latest == null)
            const Text('Track your weight to see your progress and BMI.',
                style: AppTextStyles.body)
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(p.weightValue(latest.kg).toStringAsFixed(1),
                    style: AppTextStyles.metricLarge),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(p.weightUnit, style: AppTextStyles.body),
                ),
                const Spacer(),
                if (change != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: WeightChangeLabel(changeKg: change, suffix: '30d'),
                    ),
                  ),
              ],
            ),
            Text('Last weigh-in ${Formatters.relative(latest.recordedAt)}',
                style: AppTextStyles.captionFaint),
            if (p.weights.length >= 2) ...[
              const SizedBox(height: 12),
              WeightTrendChart(
                  entries: p.weights.take(30).toList(), height: 80),
            ],
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showLogWeightSheet(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Log weight'),
            ),
          ),
        ],
      ),
    );
  }
}
