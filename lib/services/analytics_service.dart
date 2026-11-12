import 'dart:math' as math;

import '../models/analytics_data.dart';
import '../models/goal.dart';
import '../models/user_profile.dart';
import '../models/workout_session.dart';

/// Derives every statistic shown in the app from session summaries.
///
/// Pure functions with an injectable "now" so they are easy to unit test.
/// Firestore stays the single source of truth (sessions); nothing derived is
/// stored, so stats can never drift out of sync with the history.
class AnalyticsService {
  const AnalyticsService();

  static DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Monday 00:00 of the week containing [d].
  static DateTime weekStart(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

  static DateTime periodStart(GoalPeriod period, DateTime now) =>
      period == GoalPeriod.weekly ? weekStart(now) : monthStart(now);

  /// Stable key for "this period" used in notification ids, e.g. 20261102.
  static String periodKey(GoalPeriod period, DateTime now) {
    final s = periodStart(period, now);
    return '${s.year}${s.month.toString().padLeft(2, '0')}${s.day.toString().padLeft(2, '0')}';
  }

  // ---------------------------------------------------------------------------

  LifetimeStats lifetime(List<WorkoutSession> sessions) {
    var km = 0.0;
    var sec = 0;
    for (final s in sessions) {
      km += s.distanceKm;
      sec += s.duration.inSeconds;
    }
    return LifetimeStats(
      totalRides: sessions.length,
      totalDistanceKm: km,
      totalActiveTime: Duration(seconds: sec),
    );
  }

  WeeklyStats weekly(List<WorkoutSession> sessions, DateTime now) {
    final start = weekStart(now);
    final end = start.add(const Duration(days: 7));
    final daily = List<double>.filled(7, 0);
    final active = List<bool>.filled(7, false);
    var km = 0.0, sec = 0, count = 0;
    for (final s in sessions) {
      if (s.dateTime.isBefore(start) || !s.dateTime.isBefore(end)) continue;
      final i = s.dateTime.weekday - 1;
      daily[i] += s.distanceKm;
      active[i] = true;
      km += s.distanceKm;
      sec += s.duration.inSeconds;
      count++;
    }
    return WeeklyStats(
      weekStart: start,
      dailyDistanceKm: daily,
      activeDays: active,
      distanceKm: km,
      activeTime: Duration(seconds: sec),
      sessions: count,
    );
  }

  /// Fills in [Goal.current] for the goal's current period.
  List<Goal> goalProgress(
      List<Goal> goals, List<WorkoutSession> sessions, DateTime now) {
    return goals.map((g) {
      final from = periodStart(g.period, now);
      var value = 0.0;
      for (final s in sessions) {
        if (s.dateTime.isBefore(from) || s.dateTime.isAfter(now)) continue;
        value += switch (g.type) {
          GoalType.distance => s.distanceKm,
          GoalType.rides => 1,
          GoalType.activeTime => s.duration.inSeconds / 3600,
        };
      }
      return g.copyWith(current: value);
    }).toList()
      ..sort((a, b) {
        final p = a.period.index.compareTo(b.period.index);
        return p != 0 ? p : a.type.index.compareTo(b.type.index);
      });
  }

  // ---------------------------------------------------------------------------

  AnalyticsSummary summary(
      List<WorkoutSession> sessions, AnalyticsRange range, DateTime now) {
    final buckets = _buckets(range, now);
    final rangeStart = buckets.first.start;
    final rangeEnd = buckets.last.end;
    final rangeLength = rangeEnd.difference(rangeStart);
    final prevStart = rangeStart.subtract(rangeLength);

    final inRange = <WorkoutSession>[];
    var prevDistance = 0.0;
    for (final s in sessions) {
      final t = s.dateTime;
      if (!t.isBefore(rangeStart) && t.isBefore(rangeEnd)) {
        inRange.add(s);
      } else if (!t.isBefore(prevStart) && t.isBefore(rangeStart)) {
        prevDistance += s.distanceKm;
      }
    }

    final distanceTrend = <AnalyticsDataPoint>[];
    final durationTrend = <AnalyticsDataPoint>[];
    final avgSpeed = <AnalyticsDataPoint>[];
    final maxSpeed = <AnalyticsDataPoint>[];
    final avgHr = <AnalyticsDataPoint>[];
    final maxHr = <AnalyticsDataPoint>[];
    var intensity = const IntensitySeconds();
    var totalKm = 0.0;
    var totalSec = 0;

    for (final b in buckets) {
      final items = inRange
          .where((s) =>
              !s.dateTime.isBefore(b.start) && s.dateTime.isBefore(b.end))
          .toList();
      var km = 0.0, sec = 0;
      for (final s in items) {
        km += s.distanceKm;
        sec += s.duration.inSeconds;
        intensity = intensity + s.intensitySeconds;
      }
      totalKm += km;
      totalSec += sec;
      distanceTrend.add(AnalyticsDataPoint(b.start, km));
      durationTrend.add(AnalyticsDataPoint(b.start, sec / 60));
      if (items.isEmpty) continue;

      // Time-weighted average speed for the bucket.
      avgSpeed
          .add(AnalyticsDataPoint(b.start, sec > 0 ? km / (sec / 3600) : 0));
      maxSpeed.add(AnalyticsDataPoint(
          b.start, items.map((s) => s.maxSpeedKmh).reduce(math.max)));
      final withHr = items.where((s) => s.hasHeartRate).toList();
      if (withHr.isNotEmpty) {
        final hrSec = withHr.fold<int>(0, (a, s) => a + s.duration.inSeconds);
        final weighted = withHr.fold<double>(
            0, (a, s) => a + s.avgHeartRate! * s.duration.inSeconds);
        avgHr
            .add(AnalyticsDataPoint(b.start, hrSec > 0 ? weighted / hrSec : 0));
        maxHr.add(AnalyticsDataPoint(
            b.start,
            withHr
                .map((s) => s.maxHeartRate ?? 0)
                .reduce(math.max)
                .toDouble()));
      }
    }

    final dist = intensity.toDistribution();
    final weeks = rangeLength.inHours / (24 * 7);
    return AnalyticsSummary(
      totalDistanceKm: totalKm,
      distanceChangePercent: prevDistance > 0
          ? (totalKm - prevDistance) / prevDistance * 100
          : null,
      workoutsPerWeek: weeks > 0 ? inRange.length / weeks : 0,
      totalActiveHours: totalSec / 3600,
      sessionCount: inRange.length,
      distanceTrend: distanceTrend,
      durationTrendMinutes: durationTrend,
      bucketLabels: buckets.map((b) => b.label).toList(),
      avgSpeedTrend: avgSpeed,
      maxSpeedTrend: maxSpeed,
      avgHeartRateTrend: avgHr,
      maxHeartRateTrend: maxHr,
      intensityLowPercent: dist.lowPercent,
      intensityMediumPercent: dist.mediumPercent,
      intensityHighPercent: dist.highPercent,
    );
  }

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _monthLetters = [
    'J',
    'F',
    'M',
    'A',
    'M',
    'J',
    'J',
    'A',
    'S',
    'O',
    'N',
    'D'
  ];

  List<_Bucket> _buckets(AnalyticsRange range, DateTime now) {
    final today = dayStart(now);
    final tomorrow = today.add(const Duration(days: 1));
    switch (range) {
      case AnalyticsRange.week:
        return List.generate(7, (i) {
          final s = today.subtract(Duration(days: 6 - i));
          return _Bucket(
              s, s.add(const Duration(days: 1)), _dayLetters[s.weekday - 1]);
        });
      case AnalyticsRange.month:
      case AnalyticsRange.threeMonths:
        final count = range == AnalyticsRange.month ? 4 : 13;
        return List.generate(count, (i) {
          final end = tomorrow.subtract(Duration(days: (count - 1 - i) * 7));
          final s = end.subtract(const Duration(days: 7));
          final showLabel = count <= 6 || i.isEven;
          return _Bucket(s, end, showLabel ? '${s.month}/${s.day}' : '');
        });
      case AnalyticsRange.year:
        return List.generate(12, (i) {
          final s = DateTime(now.year, now.month - 11 + i);
          final e = DateTime(s.year, s.month + 1);
          return _Bucket(s, e, _monthLetters[s.month - 1]);
        });
    }
  }
}

class _Bucket {
  final DateTime start;
  final DateTime end;
  final String label;
  const _Bucket(this.start, this.end, this.label);
}
