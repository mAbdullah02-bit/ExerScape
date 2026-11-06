import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../core/app_colors.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/common/segmented_tabs.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../models/workout_session.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final analytics = provider.analytics;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Analytics',
                subtitle: 'Long-term performance insights',
              ),
              const SizedBox(height: 20),

              // Range filter
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SegmentedTabs(
                  tabs: const ['Week', 'Month', '3 Months', 'Year'],
                  selected: 'Week',
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(height: 20),

              // Distance hero card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AnalyticsCard(
                  title: 'Total distance',
                  subtitle: 'vs previous period',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${analytics.totalDistanceKm}',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: Text(
                              'km',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.successGreenSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.arrow_upward_rounded,
                                    color: AppColors.successGreen, size: 13),
                                const SizedBox(width: 3),
                                Text(
                                  '+${analytics.distanceChangePercent.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    color: AppColors.successGreen,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TrendLineChart(
                        data: analytics.distanceTrend
                            .asMap()
                            .entries
                            .map((e) => TimeSeriesPoint(
                                e.key.toDouble(), e.value.value))
                            .toList(),
                        lineColor: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Workout frequency + active time row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _AnalyticsCard(
                        title: 'Workout frequency',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              analytics.workoutsPerWeek.toStringAsFixed(1),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const Text(
                              'per week',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AnalyticsCard(
                        title: 'Active time',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${analytics.totalActiveHours.toStringAsFixed(0)}h ${((analytics.totalActiveHours % 1) * 60).toStringAsFixed(0)}m',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const Text(
                              'this week',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Speed trends
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AnalyticsCard(
                  title: 'Speed trends',
                  subtitle: 'Avg vs Max speed',
                  child: Column(
                    children: [
                      // Legend
                      Row(
                        children: [
                          _Legend('Avg Speed', AppColors.accent),
                          const SizedBox(width: 16),
                          _Legend('Max Speed', AppColors.intensityHigh),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TrendLineChart(
                        data: analytics.avgSpeedTrend
                            .asMap()
                            .entries
                            .map((e) => TimeSeriesPoint(
                                e.key.toDouble(), e.value.value))
                            .toList(),
                        lineColor: AppColors.accent,
                      ),
                      const SizedBox(height: 8),
                      TrendLineChart(
                        data: analytics.maxSpeedTrend
                            .asMap()
                            .entries
                            .map((e) => TimeSeriesPoint(
                                e.key.toDouble(), e.value.value))
                            .toList(),
                        lineColor: AppColors.intensityHigh,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Heart rate trends
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AnalyticsCard(
                  title: 'Heart rate trends',
                  subtitle: 'Avg vs Max',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _Legend('Avg HR', AppColors.intensityMedium),
                          const SizedBox(width: 16),
                          _Legend('Max HR', AppColors.intensityHigh),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TrendLineChart(
                        data: analytics.avgHeartRateTrend
                            .asMap()
                            .entries
                            .map((e) => TimeSeriesPoint(
                                e.key.toDouble(), e.value.value))
                            .toList(),
                        lineColor: AppColors.intensityMedium,
                      ),
                      const SizedBox(height: 8),
                      TrendLineChart(
                        data: analytics.maxHeartRateTrend
                            .asMap()
                            .entries
                            .map((e) => TimeSeriesPoint(
                                e.key.toDouble(), e.value.value))
                            .toList(),
                        lineColor: AppColors.intensityHigh,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Intensity distribution
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AnalyticsCard(
                  title: 'ML Intensity distribution',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stacked bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 20,
                          child: Row(
                            children: [
                              Flexible(
                                flex: analytics.intensityLowPercent.toInt(),
                                child: Container(color: AppColors.intensityLow),
                              ),
                              Flexible(
                                flex: analytics.intensityMediumPercent.toInt(),
                                child: Container(color: AppColors.intensityMedium),
                              ),
                              Flexible(
                                flex: analytics.intensityHighPercent.toInt(),
                                child: Container(color: AppColors.intensityHigh),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _ZoneStat('Low', analytics.intensityLowPercent,
                              AppColors.intensityLow),
                          _ZoneStat('Medium', analytics.intensityMediumPercent,
                              AppColors.intensityMedium),
                          _ZoneStat('High', analytics.intensityHighPercent,
                              AppColors.intensityHigh),
                        ],
                      ),
                    ],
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

class _AnalyticsCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _AnalyticsCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  const _Legend(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ZoneStat extends StatelessWidget {
  final String label;
  final double pct;
  final Color color;
  const _ZoneStat(this.label, this.pct, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${pct.toInt()}%',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
