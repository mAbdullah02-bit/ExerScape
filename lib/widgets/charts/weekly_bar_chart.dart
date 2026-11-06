import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Weekly bar chart for home screen (7-day activity)
class WeeklyBarChart extends StatelessWidget {
  final List<double> distances;
  final List<String> labels;
  final int highlightIndex;

  const WeeklyBarChart({
    super.key,
    required this.distances,
    required this.labels,
    required this.highlightIndex,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = distances.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(distances.length, (i) {
          final isHighlight = i == highlightIndex;
          final ratio = maxVal > 0 ? distances[i] / maxVal : 0.0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isHighlight && distances[i] > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${distances[i]} km',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    height: 80 * ratio,
                    decoration: BoxDecoration(
                      color: isHighlight ? AppColors.accent : AppColors.chartTrack,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: isHighlight
                          ? [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    style: TextStyle(
                      color: isHighlight ? AppColors.accent : AppColors.textFaint,
                      fontSize: 11,
                      fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
