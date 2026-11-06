import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../core/app_colors.dart';
import '../../widgets/common/route_thumb.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/charts/intensity_timeline.dart';
import '../../widgets/charts/donut_gauge.dart';

class WorkoutDetailScreen extends StatelessWidget {
  final String sessionId;
  const WorkoutDetailScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final session = provider.allSessions.firstWhere((s) => s.id == sessionId);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Hero SliverAppBar with route thumbnail
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: AppColors.textPrimary, size: 16),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  RouteThumb(
                    routeType: session.routeType,
                    width: double.infinity,
                    height: double.infinity,
                    borderRadius: BorderRadius.zero,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.background.withValues(alpha: 0.9),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.routeName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 12, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('MMM d, yyyy • h:mm a')
                                  .format(session.dateTime),
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 12),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.timer_outlined,
                                size: 12, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              session.durationFormatted,
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 6-metric stats grid
                _SectionCard(
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.1,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    children: [
                      _StatCell(label: 'Distance', value: '${session.distanceKm}', unit: 'km', icon: Icons.straighten_rounded),
                      _StatCell(label: 'Avg Speed', value: '${session.avgSpeedKmh}', unit: 'km/h', icon: Icons.speed_rounded),
                      _StatCell(label: 'Max Speed', value: '${session.maxSpeedKmh}', unit: 'km/h', icon: Icons.rocket_launch_rounded, color: AppColors.intensityHigh),
                      _StatCell(label: 'Avg HR', value: '${session.avgHeartRate}', unit: 'bpm', icon: Icons.favorite_rounded, color: AppColors.intensityMedium),
                      _StatCell(label: 'Max HR', value: '${session.maxHeartRate}', unit: 'bpm', icon: Icons.favorite_rounded, color: AppColors.intensityHigh),
                      _StatCell(label: 'Cadence', value: '${session.avgCadenceRpm}', unit: 'rpm', icon: Icons.loop_rounded, color: AppColors.intensityLow),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Speed chart
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ChartHeader('Speed over time', '${session.avgSpeedKmh} km/h avg'),
                      const SizedBox(height: 16),
                      TrendLineChart(
                        data: session.speedTimeSeries,
                        lineColor: AppColors.accent,
                        yLabel: 'km/h',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Heart rate chart
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ChartHeader('Heart rate', '${session.avgHeartRate} bpm avg'),
                      const SizedBox(height: 16),
                      TrendLineChart(
                        data: session.heartRateTimeSeries,
                        lineColor: AppColors.intensityHigh,
                        yLabel: 'bpm',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ML Intensity Timeline
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ChartHeader('ML intensity timeline', 'AI-classified zones'),
                      const SizedBox(height: 16),
                      IntensityTimeline(segments: session.intensityTimeline),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Intensity Distribution Donut
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Intensity distribution',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          DonutGauge(
                            progress: session.intensityDistribution.lowPercent / 100,
                            centerValue: '${session.intensityDistribution.lowPercent.toInt()}%',
                            centerLabel: 'Low',
                            color: AppColors.intensityLow,
                            size: 90,
                          ),
                          DonutGauge(
                            progress: session.intensityDistribution.mediumPercent / 100,
                            centerValue: '${session.intensityDistribution.mediumPercent.toInt()}%',
                            centerLabel: 'Medium',
                            color: AppColors.intensityMedium,
                            size: 90,
                          ),
                          DonutGauge(
                            progress: session.intensityDistribution.highPercent / 100,
                            centerValue: '${session.intensityDistribution.highPercent.toInt()}%',
                            centerLabel: 'High',
                            color: AppColors.intensityHigh,
                            size: 90,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // AI Summary
                if (session.aiSummary != null)
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.auto_awesome_rounded,
                                  color: AppColors.accent, size: 16),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'AI Performance Summary',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          session.aiSummary!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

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
      child: child,
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  const _StatCell({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.color = AppColors.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textFaint,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ChartHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _ChartHeader(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Row(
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
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
