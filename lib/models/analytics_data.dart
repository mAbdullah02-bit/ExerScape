/// A data point for analytics charts
class AnalyticsDataPoint {
  final DateTime date;
  final double value;
  const AnalyticsDataPoint(this.date, this.value);
}

/// Analytics summary for a time range
class AnalyticsSummary {
  final double totalDistanceKm;
  final double distanceChangePercent;
  final double workoutsPerWeek;
  final double totalActiveHours;
  final List<AnalyticsDataPoint> distanceTrend;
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
    required this.distanceTrend,
    required this.avgSpeedTrend,
    required this.maxSpeedTrend,
    required this.avgHeartRateTrend,
    required this.maxHeartRateTrend,
    required this.intensityLowPercent,
    required this.intensityMediumPercent,
    required this.intensityHighPercent,
  });
}
