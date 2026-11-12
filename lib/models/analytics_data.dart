import 'intensity_level.dart';

/// A data point for analytics charts
class AnalyticsDataPoint {
  final DateTime date;
  final double value;
  const AnalyticsDataPoint(this.date, this.value);
}

/// Time ranges offered on the Analytics screen.
enum AnalyticsRange {
  week('Week', 'per day'),
  month('Month', 'per week'),
  threeMonths('3 Months', 'per week'),
  year('Year', 'per month');

  const AnalyticsRange(this.label, this.bucketLabel);
  final String label;
  final String bucketLabel;

  static AnalyticsRange fromLabel(String label) => AnalyticsRange.values
      .firstWhere((r) => r.label == label, orElse: () => AnalyticsRange.week);
}

/// Analytics summary for a time range, computed from session summaries.
class AnalyticsSummary {
  final double totalDistanceKm;

  /// Null when the previous period had no distance to compare against.
  final double? distanceChangePercent;
  final double workoutsPerWeek;
  final double totalActiveHours;
  final int sessionCount;

  /// One point per bucket (day / week / month); empty buckets have value 0.
  final List<AnalyticsDataPoint> distanceTrend;
  final List<AnalyticsDataPoint> durationTrendMinutes;
  final List<String> bucketLabels;

  /// Only buckets that contain rides (no fake zero dips).
  final List<AnalyticsDataPoint> avgSpeedTrend;
  final List<AnalyticsDataPoint> maxSpeedTrend;
  final List<AnalyticsDataPoint> avgHeartRateTrend;
  final List<AnalyticsDataPoint> maxHeartRateTrend;

  final double intensityLowPercent;
  final double intensityMediumPercent;
  final double intensityHighPercent;

  const AnalyticsSummary({
    required this.totalDistanceKm,
    required this.distanceChangePercent,
    required this.workoutsPerWeek,
    required this.totalActiveHours,
    required this.sessionCount,
    required this.distanceTrend,
    required this.durationTrendMinutes,
    required this.bucketLabels,
    required this.avgSpeedTrend,
    required this.maxSpeedTrend,
    required this.avgHeartRateTrend,
    required this.maxHeartRateTrend,
    required this.intensityLowPercent,
    required this.intensityMediumPercent,
    required this.intensityHighPercent,
  });

  IntensityDistribution get intensity => IntensityDistribution(
        lowPercent: intensityLowPercent,
        mediumPercent: intensityMediumPercent,
        highPercent: intensityHighPercent,
      );
}

/// Calendar-week stats for the Home screen.
class WeeklyStats {
  final DateTime weekStart; // Monday 00:00
  final List<double> dailyDistanceKm; // Mon..Sun
  final List<bool> activeDays; // Mon..Sun
  final double distanceKm;
  final Duration activeTime;
  final int sessions;

  const WeeklyStats({
    required this.weekStart,
    required this.dailyDistanceKm,
    required this.activeDays,
    required this.distanceKm,
    required this.activeTime,
    required this.sessions,
  });

  /// Index of today (0 = Monday).
  int get todayIndex => DateTime.now().weekday - 1;
}
