import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/formatters.dart';
import '../../models/workout_session.dart';
import '../../providers/app_provider.dart';
import '../../widgets/charts/donut_gauge.dart';
import '../../widgets/charts/intensity_timeline.dart';
import '../../widgets/charts/trend_line_chart.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/metric_tile.dart';
import '../../widgets/common/pill_label.dart';
import '../../widgets/common/route_thumb.dart';
import '../../widgets/common/section_card.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final String sessionId;
  const WorkoutDetailScreen({super.key, required this.sessionId});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  late Future<SessionDetails?> _details;

  @override
  void initState() {
    super.initState();
    _details = context.read<AppProvider>().loadSessionDetails(widget.sessionId);
  }

  Future<void> _delete(AppProvider provider) async {
    final ok = await showConfirmDialog(context,
        title: 'Delete workout?',
        message: 'This removes the ride from your history on all devices.');
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    await provider.deleteSession(widget.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final session = provider.sessionById(widget.sessionId);

    if (session == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: provider.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent))
            : const Center(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Workout not found',
                  message: 'It may have been deleted from another device.',
                ),
              ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _HeroAppBar(session: session, onDelete: () => _delete(provider)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding, 0, AppDimens.pagePadding, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _StatsGrid(session: session),
                const SizedBox(height: AppDimens.sectionGap),
                FutureBuilder<SessionDetails?>(
                  future: _details,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: AppColors.accent)),
                      );
                    }
                    if (snap.hasError) {
                      return AppCard(
                        child: EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Couldn\'t load charts',
                          message: 'Check your connection.',
                          actionLabel: AppStrings.retry,
                          onAction: () => setState(() {
                            _details =
                                provider.loadSessionDetails(widget.sessionId);
                          }),
                        ),
                      );
                    }
                    return _Charts(
                        session: session,
                        details: snap.data ?? SessionDetails.empty);
                  },
                ),
                const SizedBox(height: AppDimens.sectionGap),
                _DistributionCard(session: session),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAppBar extends StatelessWidget {
  final WorkoutSession session;
  final VoidCallback onDelete;
  const _HeroAppBar({required this.session, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final source = switch (session.source) {
      SessionSource.vr => null,
      SessionSource.simulator => 'Simulated sensors',
      SessionSource.demo => 'Sample data',
    };
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: AppColors.background,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: IconButton.filled(
          style: IconButton.styleFrom(
              backgroundColor: AppColors.cardSurface.withValues(alpha: 0.9)),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 16),
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          color: AppColors.cardSurface,
          onSelected: (_) => onDelete(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'delete', child: Text('Delete workout')),
          ],
        ),
      ],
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
            DecoratedBox(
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
                  Row(children: [
                    PillLabel(text: session.routeType.label),
                    if (source != null) ...[
                      const SizedBox(width: 6),
                      PillLabel(text: source, color: AppColors.intensityLow),
                    ],
                  ]),
                  const SizedBox(height: 8),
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
                      Flexible(
                        child: Text(
                          Formatters.dateTime(session.dateTime),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.timer_outlined,
                          size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(session.durationFormatted,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final WorkoutSession session;
  const _StatsGrid({required this.session});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    String hr(int? v) => v?.toString() ?? AppStrings.notAvailable;
    final tiles = [
      MetricTile(
          icon: Icons.straighten_rounded,
          value: p.distanceValue(session.distanceKm).toStringAsFixed(1),
          unit: p.distanceUnit,
          label: 'Distance',
          compact: true),
      MetricTile(
          icon: Icons.speed_rounded,
          value: p.speedValue(session.avgSpeedKmh).toStringAsFixed(1),
          unit: p.speedUnit,
          label: 'Avg Speed',
          compact: true),
      MetricTile(
          icon: Icons.rocket_launch_rounded,
          value: p.speedValue(session.maxSpeedKmh).toStringAsFixed(1),
          unit: p.speedUnit,
          label: 'Max Speed',
          iconColor: AppColors.intensityHigh,
          compact: true),
      MetricTile(
          icon: Icons.favorite_rounded,
          value: hr(session.avgHeartRate),
          unit: 'bpm',
          label: 'Avg HR',
          iconColor: AppColors.intensityMedium,
          compact: true),
      MetricTile(
          icon: Icons.favorite_rounded,
          value: hr(session.maxHeartRate),
          unit: 'bpm',
          label: 'Max HR',
          iconColor: AppColors.intensityHigh,
          compact: true),
      MetricTile(
          icon: Icons.loop_rounded,
          value: '${session.avgCadenceRpm}',
          unit: 'rpm',
          label: 'Cadence',
          iconColor: AppColors.intensityLow,
          compact: true),
    ];
    // Rows of 3 that size to their content (no fixed aspect ratio overflow).
    return AppCard(
      child: Column(
        children: [
          for (var r = 0; r < tiles.length; r += 3) ...[
            if (r > 0) const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = r; c < r + 3; c++) ...[
                  if (c > r) const SizedBox(width: 12),
                  Expanded(child: tiles[c]),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Charts extends StatelessWidget {
  final WorkoutSession session;
  final SessionDetails details;
  const _Charts({required this.session, required this.details});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Column(
      children: [
        SectionCard(
          title: 'Speed over time',
          subtitle: '${p.formatSpeed(session.avgSpeedKmh)} avg',
          gap: 16,
          child: TrendLineChart(
            data: details.speed,
            lineColor: AppColors.accent,
            yLabel: p.speedUnit,
            displayValue: p.speedValue,
            minY: 0,
          ),
        ),
        const SizedBox(height: AppDimens.sectionGap),
        SectionCard(
          title: 'Heart rate',
          subtitle: session.hasHeartRate
              ? '${session.avgHeartRate} bpm avg'
              : 'Sensor not connected',
          gap: 16,
          child: details.hasHeartRate
              ? TrendLineChart(
                  data: details.heartRate,
                  lineColor: AppColors.intensityHigh,
                  yLabel: 'bpm',
                )
              : const _SensorMissing(),
        ),
        const SizedBox(height: AppDimens.sectionGap),
        SectionCard(
          title: 'Cadence',
          subtitle: '${session.avgCadenceRpm} rpm avg',
          gap: 16,
          child: TrendLineChart(
            data: details.cadence,
            lineColor: AppColors.intensityLow,
            yLabel: 'rpm',
            minY: 0,
          ),
        ),
        const SizedBox(height: AppDimens.sectionGap),
        SectionCard(
          title: 'ML intensity timeline',
          subtitle: 'Classified on headset',
          gap: 16,
          child: details.intensityTimeline.isEmpty
              ? const _SensorMissing(
                  message: 'No intensity data: heart-rate strap was offline')
              : IntensityTimeline(segments: details.intensityTimeline),
        ),
      ],
    );
  }
}

class _SensorMissing extends StatelessWidget {
  final String message;
  const _SensorMissing(
      {this.message = 'Heart-rate strap was not connected for this ride'});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.monitor_heart_outlined,
                color: AppColors.textFaint, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(message,
                  style: const TextStyle(
                      color: AppColors.textFaint, fontSize: 12)),
            ),
          ],
        ),
      );
}

class _DistributionCard extends StatelessWidget {
  final WorkoutSession session;
  const _DistributionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final dist = session.intensityDistribution;
    final secs = session.intensitySeconds;
    return SectionCard(
      title: 'Intensity distribution',
      gap: 20,
      child: !session.hasIntensity
          ? const _SensorMissing(
              message: 'Not classified: no heart-rate data for this ride')
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final level in IntensityLevel.values)
                  Column(
                    children: [
                      DonutGauge(
                        progress: dist.of(level) / 100,
                        centerValue: '${dist.of(level).round()}%',
                        centerLabel: level.label,
                        color: AppColors.intensity(level),
                        size: 84,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.hoursMinutes(
                            Duration(seconds: secs.of(level))),
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
