import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Vertical bar chart (7-day activity on Home, per-bucket bars on Analytics).
class WeeklyBarChart extends StatelessWidget {
  final List<double> distances;
  final List<String> labels;

  /// Bar drawn in accent with its value shown above. -1 for none.
  final int highlightIndex;

  /// Formats the highlighted bar's value (default: "12.4 km").
  final String Function(double value)? valueLabel;
  final double height;

  const WeeklyBarChart({
    super.key,
    required this.distances,
    required this.labels,
    required this.highlightIndex,
    this.valueLabel,
    this.height = 120,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal =
        distances.isEmpty ? 0.0 : distances.reduce((a, b) => a > b ? a : b);
    final barMaxHeight = height - 40;
    return SizedBox(
      height: height,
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          valueLabel?.call(distances[i]) ??
                              '${distances[i].toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    // Small stub so empty days are still visible as a track.
                    height: distances[i] > 0
                        ? (barMaxHeight * ratio).clamp(4.0, barMaxHeight)
                        : 4,
                    decoration: BoxDecoration(
                      color: isHighlight
                          ? AppColors.accent
                          : distances[i] > 0
                              ? AppColors.chartTrack
                              : AppColors.chartTrack.withValues(alpha: 0.5),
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
                    i < labels.length ? labels[i] : '',
                    maxLines: 1,
                    style: TextStyle(
                      color:
                          isHighlight ? AppColors.accent : AppColors.textFaint,
                      fontSize: 10,
                      fontWeight:
                          isHighlight ? FontWeight.w700 : FontWeight.w400,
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
