import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../common/app_card.dart';
import '../common/pill_label.dart';
import 'bmi_calculator_sheet.dart';
import 'bmi_scale_bar.dart';

/// Profile card showing the current BMI. Tap to open the calculator.
class BmiCard extends StatelessWidget {
  const BmiCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final bmi = p.bmi;
    final height = p.heightCm;
    final weight = p.latestWeight;

    return AppCard(
      onTap: () => showBmiCalculatorSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.monitor_weight_outlined,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                  child:
                      Text('Body Mass Index', style: AppTextStyles.cardTitle)),
              Text(bmi == null ? 'Calculate' : 'Update',
                  style: AppTextStyles.link),
            ],
          ),
          const SizedBox(height: 14),
          if (bmi == null)
            Text(
              height == null
                  ? 'Add your height and weight to see your BMI.'
                  : 'Log your weight to see your BMI.',
              style: AppTextStyles.body,
            )
          else ...[
            Row(
              children: [
                Text(bmi.value.toStringAsFixed(1),
                    style: AppTextStyles.metricLarge),
                const SizedBox(width: 10),
                PillLabel(
                    text: bmi.category.label,
                    color: AppColors.bmi(bmi.category)),
                const Spacer(),
                Flexible(
                  child: Text(
                    '${p.formatHeight(height!)} • ${p.formatWeight(weight!.kg)}',
                    textAlign: TextAlign.end,
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            BmiScaleBar(bmi: bmi.value, height: 8),
          ],
        ],
      ),
    );
  }
}
