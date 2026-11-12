import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/body_metrics.dart';
import '../../models/session_details.dart';
import '../../providers/app_provider.dart';
import '../charts/trend_line_chart.dart';

/// Weight over time (x = real time, so uneven weigh-ins keep true spacing).
class WeightTrendChart extends StatelessWidget {
  /// Entries newest first (as provided by AppProvider.weights).
  final List<WeightEntry> entries;
  final double height;

  const WeightTrendChart({super.key, required this.entries, this.height = 120});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final points = entries.reversed
        .map((e) => TimeSeriesPoint(
            e.recordedAt.millisecondsSinceEpoch / 1000, p.weightValue(e.kg)))
        .toList();
    final values = points.map((e) => e.value);
    final pad = p.usesImperialUnits ? 2.0 : 1.0;
    return TrendLineChart(
      data: points,
      lineColor: AppColors.intensityLow,
      yLabel: p.weightUnit,
      height: height,
      minY:
          values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b) - pad,
      maxY:
          values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b) + pad,
    );
  }
}
