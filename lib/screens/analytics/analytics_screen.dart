import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../models/analytics_data.dart';
import '../../models/session_details.dart';
import '../../providers/app_provider.dart';
import '../../widgets/charts/intensity_stacked_bar.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/charts/weekly_bar_chart.dart';
import '../../widgets/common/legend_item.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/common/pill_label.dart';
import '../../widgets/common/section_card.dart';
import '../../widgets/common/segmented_tabs.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  /// Analytics points use bucket index as x so empty buckets keep spacing.
  static List<TimeSeriesPoint> _series(
      List<AnalyticsDataPoint> points, List<AnalyticsDataPoint> buckets,
      [double Function(double)? convert]) {
    final index = {
      for (var i = 0; i < buckets.length; i++) buckets[i].date: i.toDouble()
    };
    return points
        .map((p) => TimeSeriesPoint(
            index[p.date] ?? 0, convert == null ? p.value : convert(p.value)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (provider.isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.background, body: LoadingView());
    }
    final a = provider.analytics;
    final range = AnalyticsRange.fromLabel(provider.analyticsRange);
    final buckets = a.distanceTrend;
    final change = a.distanceChangePercent;
    final up = (change ?? 0) >= 0;
    const pad = EdgeInsets.symmetric(horizontal: AppDimens.pagePadding);
    const gap = SizedBox(height: 14);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                title: 'Analytics',
                subtitle: 'Long-term performance insights',
              ),
              const SizedBox(height: 20),
              Padding(
                padding: pad,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedTabs(
                    tabs: AnalyticsRange.values.map((r) => r.label).toList(),
                    selected: provider.analyticsRange,
                    onChanged: provider.setAnalyticsRange,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Distance hero
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'Total distance',
                  subtitle: change == null ? null : 'vs previous period',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                provider
                                    .distanceValue(a.totalDistanceKm)
                                    .toStringAsFixed(1),
                                style: AppTextStyles.metricHero,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(provider.distanceUnit,
                                style: AppTextStyles.bodyLarge
                                    .copyWith(fontWeight: FontWeight.w500)),
                          ),
                          const Spacer(),
                          const SizedBox(width: 8),
                          if (change != null)
                            PillLabel(
                              text: Formatters.signedPercent(change),
                              icon: up
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              color: up
                                  ? AppColors.successGreen
                                  : AppColors.intensityHigh,
                              fontSize: 12,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      WeeklyBarChart(
                        distances: buckets
                            .map((p) => provider.distanceValue(p.value))
                            .toList(),
                        labels: a.bucketLabels,
                        highlightIndex: buckets.length - 1,
                        valueLabel: (v) =>
                            '${v.toStringAsFixed(1)} ${provider.distanceUnit}',
                      ),
                    ],
                  ),
                ),
              ),
              gap,

              // Frequency + active time
              Padding(
                padding: pad,
                child: Row(
                  children: [
                    Expanded(
                      child: SectionCard(
                        title: 'Workouts',
                        child: _BigNumber(
                          value: a.workoutsPerWeek.toStringAsFixed(1),
                          caption: 'per week • ${a.sessionCount} total',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SectionCard(
                        title: 'Active time',
                        child: _BigNumber(
                          value: Formatters.fromHours(a.totalActiveHours),
                          caption: 'this ${range.label.toLowerCase()}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              gap,

              // Duration trend
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'Workout duration',
                  subtitle: 'minutes ${range.bucketLabel}',
                  child: WeeklyBarChart(
                    distances:
                        a.durationTrendMinutes.map((p) => p.value).toList(),
                    labels: a.bucketLabels,
                    highlightIndex: a.durationTrendMinutes.length - 1,
                    valueLabel: (v) => '${v.round()} min',
                    height: 110,
                  ),
                ),
              ),
              gap,

              // Speed trends
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'Speed trends',
                  subtitle: 'Avg vs Max (${provider.speedUnit})',
                  child: Column(
                    children: [
                      const Row(children: [
                        LegendItem(
                            label: 'Avg Speed',
                            color: AppColors.accent,
                            shape: LegendShape.line),
                        SizedBox(width: 16),
                        LegendItem(
                            label: 'Max Speed',
                            color: AppColors.intensityHigh,
                            shape: LegendShape.line),
                      ]),
                      const SizedBox(height: 14),
                      TrendLineChart(
                        data: _series(
                            a.avgSpeedTrend, buckets, provider.speedValue),
                        lineColor: AppColors.accent,
                        yLabel: provider.speedUnit,
                      ),
                      const SizedBox(height: 8),
                      TrendLineChart(
                        data: _series(
                            a.maxSpeedTrend, buckets, provider.speedValue),
                        lineColor: AppColors.intensityHigh,
                        yLabel: provider.speedUnit,
                      ),
                    ],
                  ),
                ),
              ),
              gap,

              // Heart rate trends
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'Heart rate trends',
                  subtitle: 'Avg vs Max (bpm)',
                  child: Column(
                    children: [
                      const Row(children: [
                        LegendItem(
                            label: 'Avg HR',
                            color: AppColors.intensityMedium,
                            shape: LegendShape.line),
                        SizedBox(width: 16),
                        LegendItem(
                            label: 'Max HR',
                            color: AppColors.intensityHigh,
                            shape: LegendShape.line),
                      ]),
                      const SizedBox(height: 14),
                      TrendLineChart(
                        data: _series(a.avgHeartRateTrend, buckets),
                        lineColor: AppColors.intensityMedium,
                        yLabel: 'bpm',
                      ),
                      const SizedBox(height: 8),
                      TrendLineChart(
                        data: _series(a.maxHeartRateTrend, buckets),
                        lineColor: AppColors.intensityHigh,
                        yLabel: 'bpm',
                      ),
                    ],
                  ),
                ),
              ),
              gap,

              // Intensity distribution
              Padding(
                padding: pad,
                child: SectionCard(
                  title: 'ML intensity distribution',
                  child: IntensityStackedBar(
                    distribution: a.intensity,
                    height: 20,
                    large: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigNumber extends StatelessWidget {
  final String value;
  final String caption;
  const _BigNumber({required this.value, required this.caption});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppTextStyles.metricLarge),
        ),
        Text(caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 12)),
      ],
    );
  }
}
