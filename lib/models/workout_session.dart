import 'package:flutter/material.dart';

enum IntensityLevel { low, medium, high }
enum RouteType { mountain, coast, forest, desert }

/// A single data point in a time series (e.g., speed or heart rate over time)
class TimeSeriesPoint {
  final double timeSeconds;
  final double value;
  const TimeSeriesPoint(this.timeSeconds, this.value);
}

/// ML-classified intensity segment on the timeline
class IntensitySegment {
  final double startPercent; // 0.0 to 1.0
  final double endPercent;
  final IntensityLevel level;
  const IntensitySegment({
    required this.startPercent,
    required this.endPercent,
    required this.level,
  });
}

/// Distribution of intensity zones for a session
class IntensityDistribution {
  final double lowPercent;
  final double mediumPercent;
  final double highPercent;
  const IntensityDistribution({
    required this.lowPercent,
    required this.mediumPercent,
    required this.highPercent,
  });
}

/// A complete workout session record
class WorkoutSession {
  final String id;
  final String routeName;
  final RouteType routeType;
  final DateTime dateTime;
  final Duration duration;
  final double distanceKm;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final int avgHeartRate;
  final int maxHeartRate;
  final int avgCadenceRpm;
  final IntensityLevel dominantIntensity;
  final IntensityDistribution intensityDistribution;
  final List<TimeSeriesPoint> speedTimeSeries;
  final List<TimeSeriesPoint> heartRateTimeSeries;
  final List<IntensitySegment> intensityTimeline;
  final String? aiSummary;

  const WorkoutSession({
    required this.id,
    required this.routeName,
    required this.routeType,
    required this.dateTime,
    required this.duration,
    required this.distanceKm,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    required this.avgHeartRate,
    required this.maxHeartRate,
    required this.avgCadenceRpm,
    required this.dominantIntensity,
    required this.intensityDistribution,
    required this.speedTimeSeries,
    required this.heartRateTimeSeries,
    required this.intensityTimeline,
    this.aiSummary,
  });

  String get durationFormatted {
    final h = duration.inHours;
    final m = duration.inMinutes % 60;
    final s = duration.inSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get intensityColor {
    switch (dominantIntensity) {
      case IntensityLevel.low:
        return const Color(0xFF60A5FA);
      case IntensityLevel.medium:
        return const Color(0xFFFF8A35);
      case IntensityLevel.high:
        return const Color(0xFFEF5B5B);
    }
  }

  String get intensityLabel {
    switch (dominantIntensity) {
      case IntensityLevel.low:
        return 'Low';
      case IntensityLevel.medium:
        return 'Medium';
      case IntensityLevel.high:
        return 'High';
    }
  }
}
