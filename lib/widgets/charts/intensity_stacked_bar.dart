import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/intensity_level.dart';
import '../common/legend_item.dart';

/// Horizontal Low / Medium / High proportion bar with a legend row.
class IntensityStackedBar extends StatelessWidget {
  final IntensityDistribution distribution;
  final double height;

  /// Large = big percentage numbers under the bar (Analytics),
  /// otherwise compact "Low 34%" legend (Home).
  final bool large;

  const IntensityStackedBar({
    super.key,
    required this.distribution,
    this.height = 6,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(large ? 8 : 99),
          child: SizedBox(
            height: height,
            child: distribution.isEmpty
                ? Container(color: AppColors.chartTrack)
                : Row(
                    children: [
                      for (final level in IntensityLevel.values)
                        if (distribution.of(level).round() > 0)
                          Flexible(
                            flex: distribution.of(level).round(),
                            child: Container(color: AppColors.intensity(level)),
                          ),
                    ],
                  ),
          ),
        ),
        SizedBox(height: large ? 14 : 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final level in IntensityLevel.values)
              Flexible(
                child: large
                    ? Column(children: [
                        LegendItem(
                            label: level.label,
                            color: AppColors.intensity(level)),
                        const SizedBox(height: 4),
                        Text(
                          '${distribution.of(level).round()}%',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ])
                    : LegendItem(
                        label:
                            '${level.label} ${distribution.of(level).round()}%',
                        color: AppColors.intensity(level),
                      ),
              ),
          ],
        ),
      ],
    );
  }
}
