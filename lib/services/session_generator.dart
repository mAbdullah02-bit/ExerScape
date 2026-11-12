import 'dart:math' as math;

import '../models/workout_session.dart';
import 'intensity_heuristic.dart';

/// A generated session: the Firestore summary plus its chart details.
class GeneratedSession {
  final WorkoutSession summary;
  final SessionDetails details;
  const GeneratedSession(this.summary, this.details);
}

/// Generates realistic VR cycling sessions.
///
/// This is the single source of mock data for the app (mock backend, demo
/// tools and the `tool/vr_sync_simulator.dart` CLI). It simulates a ride
/// second-by-second, the same way the Quest app records one, then derives the
/// summary from the samples, so every number is internally consistent
/// (distance = integral of speed, intensity seconds add up to duration...).
///
/// Pure Dart: no Flutter imports, so it also runs under `dart run`.
class SessionGenerator {
  SessionGenerator({int? seed, this.heuristic = const IntensityHeuristic()})
      : _rng = math.Random(seed);

  final math.Random _rng;
  final IntensityHeuristic heuristic;

  /// Max points kept per chart series.
  static const int chartPoints = 120;

  /// Intensity labels are smoothed over blocks of this many seconds, like the
  /// rolling inference window on the Quest.
  static const int intensityWindowSec = 10;

  static const _idChars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  /// Firestore-style random 20 char id.
  String newSessionId() =>
      List.generate(20, (_) => _idChars[_rng.nextInt(_idChars.length)]).join();

  /// Generates one session starting at [start].
  GeneratedSession generate({
    required DateTime start,
    String? id,
    VrRoute? route,
    Duration? duration,
    SessionSource source = SessionSource.demo,
    bool heartRateAvailable = true,
    String? deviceName,
    double fitness = 1.0,
  }) {
    route ??= VrRoute.catalog[_rng.nextInt(VrRoute.catalog.length)];
    final totalSec =
        (duration ?? Duration(minutes: 20 + _rng.nextInt(41))).inSeconds;

    final profile = _RouteProfile.forType(route.type, _rng);
    final restHr = heuristic.restingHeartRate.toDouble();
    final maxHr = heuristic.maxHeartRate.toDouble();

    final speeds = List<double>.filled(totalSec, 0);
    final cadences = List<double>.filled(totalSec, 0);
    final hrs = List<double>.filled(totalSec, 0);

    var speed = 0.0;
    var hr = restHr + 20;
    var distanceKm = 0.0;

    // Random interval blocks of hard effort.
    final intervals = <(int, int)>[];
    final intervalCount = 1 + _rng.nextInt(3);
    for (var i = 0; i < intervalCount; i++) {
      final s = (totalSec * (0.2 + _rng.nextDouble() * 0.6)).round();
      intervals.add((s, s + 60 + _rng.nextInt(180)));
    }

    for (var t = 0; t < totalSec; t++) {
      final grade = profile.gradeAt(t);

      // Effort: warm-up ramp, base effort, intervals, cool-down.
      var effort = profile.baseEffort * fitness;
      if (t < 300) effort = 0.3 + (effort - 0.3) * (t / 300);
      if (totalSec - t < 180) effort = math.min(effort, 0.35);
      for (final (a, b) in intervals) {
        if (t >= a && t < b) effort = math.max(effort, 0.85 + _noise(0.05));
      }
      effort += grade * 2.5; // climbing costs more effort
      effort = effort.clamp(0.2, 1.0);

      // Target speed falls on climbs, rises on descents.
      var target = profile.baseSpeed * (0.55 + 0.6 * effort) - grade * 120;
      if (profile.isStopped(t)) target = 0; // city traffic lights
      target = math.max(0, target + _noise(1.2));

      speed += (target - speed) / 4; // ~4 s response
      speed = speed.clamp(0.0, 60.0);
      final cadence =
          speed < 1 ? 0.0 : (55 + effort * 40 + _noise(4)).clamp(40.0, 120.0);

      final hrTarget = restHr + (maxHr - restHr) * (0.3 + 0.62 * effort);
      hr += (hrTarget - hr) / 25; // heart rate lags effort by ~25 s

      speeds[t] = speed;
      cadences[t] = cadence;
      hrs[t] = hr + _noise(1.5);
      distanceKm += speed / 3600;
    }

    // Per-second ML labels, smoothed in rolling windows. Without a heart-rate
    // strap the Quest shows "HR sensor disconnected" and does not classify
    // (spec: missing HR must not be treated as a valid reading), so those
    // seconds stay unlabelled (null).
    final labels = List<IntensityLevel?>.filled(totalSec, null);
    if (heartRateAvailable) {
      for (var w = 0; w < totalSec; w += intensityWindowSec) {
        final end = math.min(totalSec, w + intensityWindowSec);
        final level = heuristic.classify(
          speedKmh: _mean(speeds, w, end),
          cadenceRpm: _mean(cadences, w, end),
          heartRate: _mean(hrs, w, end),
        );
        for (var t = w; t < end; t++) {
          labels[t] = level;
        }
      }
    }

    var low = 0, medium = 0, high = 0;
    for (final l in labels) {
      switch (l) {
        case IntensityLevel.low:
          low++;
        case IntensityLevel.medium:
          medium++;
        case IntensityLevel.high:
          high++;
        case null:
          break;
      }
    }
    final intensity = IntensitySeconds(low: low, medium: medium, high: high);

    final pedaling = [
      for (final c in cadences)
        if (c > 0) c
    ];
    final summary = WorkoutSession(
      id: id ?? newSessionId(),
      routeId: route.id,
      routeName: route.name,
      routeType: route.type,
      dateTime: start,
      endedAt: start.add(Duration(seconds: totalSec)),
      duration: Duration(seconds: totalSec),
      distanceKm: _round(distanceKm, 2),
      avgSpeedKmh: _round(distanceKm / (totalSec / 3600), 1),
      maxSpeedKmh: _round(speeds.reduce(math.max), 1),
      avgHeartRate: heartRateAvailable ? _mean(hrs, 0, totalSec).round() : null,
      maxHeartRate: heartRateAvailable ? hrs.reduce(math.max).round() : null,
      avgCadenceRpm:
          pedaling.isEmpty ? 0 : _mean(pedaling, 0, pedaling.length).round(),
      maxCadenceRpm: cadences.reduce(math.max).round(),
      intensitySeconds: intensity,
      dominantIntensity: intensity.dominant,
      source: source,
      deviceName: deviceName,
    );

    return GeneratedSession(
      summary,
      _buildDetails(
        totalSec: totalSec,
        speeds: speeds,
        cadences: cadences,
        hrs: heartRateAvailable ? hrs : null,
        labels: labels,
      ),
    );
  }

  /// A realistic history: [ridesPerWeek] rides per week for [weeks] weeks,
  /// ending before [now]. Newest first.
  List<GeneratedSession> history({
    required DateTime now,
    int weeks = 8,
    int minRidesPerWeek = 2,
    int maxRidesPerWeek = 5,
    SessionSource source = SessionSource.demo,
  }) {
    final out = <GeneratedSession>[];
    final today = DateTime(now.year, now.month, now.day);
    for (var w = 0; w < weeks; w++) {
      final rides =
          minRidesPerWeek + _rng.nextInt(maxRidesPerWeek - minRidesPerWeek + 1);
      final days = <int>{};
      while (days.length < rides) {
        days.add(_rng.nextInt(7));
      }
      for (final d in days) {
        final day = today.subtract(Duration(days: w * 7 + d));
        // Mix of early-morning and evening rides.
        final hour = _rng.nextBool() ? 6 : 17 + _rng.nextInt(3);
        final start = day.add(Duration(hours: hour, minutes: _rng.nextInt(50)));
        if (start.add(const Duration(hours: 1)).isAfter(now)) continue;
        // Fitness slowly improves over the weeks.
        final fitness = 0.92 + (weeks - w) / weeks * 0.12;
        out.add(generate(
          start: start,
          source: source,
          fitness: fitness,
          heartRateAvailable: _rng.nextDouble() > 0.08,
        ));
      }
    }
    out.sort((a, b) => b.summary.dateTime.compareTo(a.summary.dateTime));
    return out;
  }

  SessionDetails _buildDetails({
    required int totalSec,
    required List<double> speeds,
    required List<double> cadences,
    required List<double>? hrs,
    required List<IntensityLevel?> labels,
  }) {
    final step = math.max(1, (totalSec / chartPoints).ceil());
    final speed = <TimeSeriesPoint>[];
    final cadence = <TimeSeriesPoint>[];
    final heart = <TimeSeriesPoint>[];
    for (var t = 0; t < totalSec; t += step) {
      final end = math.min(totalSec, t + step);
      final time = t.toDouble();
      speed.add(TimeSeriesPoint(time, _round(_mean(speeds, t, end), 1)));
      cadence
          .add(TimeSeriesPoint(time, _mean(cadences, t, end).roundToDouble()));
      if (hrs != null) {
        heart.add(TimeSeriesPoint(time, _mean(hrs, t, end).roundToDouble()));
      }
    }

    // Merge labels into segments; drop blips shorter than 30 s.
    final segments = <IntensitySegment>[];
    var segStart = 0;
    for (var t = 1; t <= totalSec && labels.first != null; t++) {
      if (t == totalSec || labels[t] != labels[segStart]) {
        final level = labels[segStart]!;
        final tooShort = t - segStart < 30 && segments.isNotEmpty;
        if (tooShort) {
          final prev = segments.removeLast();
          segments.add(IntensitySegment(
              startPercent: prev.startPercent,
              endPercent: t / totalSec,
              level: prev.level));
        } else if (segments.isNotEmpty && segments.last.level == level) {
          final prev = segments.removeLast();
          segments.add(IntensitySegment(
              startPercent: prev.startPercent,
              endPercent: t / totalSec,
              level: level));
        } else {
          segments.add(IntensitySegment(
              startPercent: segStart / totalSec,
              endPercent: t / totalSec,
              level: level));
        }
        segStart = t;
      }
    }

    return SessionDetails(
      durationSec: totalSec,
      speed: speed,
      heartRate: heart,
      cadence: cadence,
      intensityTimeline: segments,
    );
  }

  double _noise(double amplitude) => (_rng.nextDouble() * 2 - 1) * amplitude;

  static double _mean(List<double> v, int from, int to) {
    if (to <= from) return 0;
    var s = 0.0;
    for (var i = from; i < to; i++) {
      s += v[i];
    }
    return s / (to - from);
  }

  static double _round(double v, int decimals) {
    final f = math.pow(10, decimals);
    return (v * f).roundToDouble() / f;
  }
}

/// Terrain / traffic characteristics per environment.
class _RouteProfile {
  final double baseSpeed;
  final double baseEffort;
  final double Function(int t) gradeAt;
  final bool Function(int t) isStopped;

  _RouteProfile(this.baseSpeed, this.baseEffort, this.gradeAt, this.isStopped);

  static bool _never(int _) => false;

  factory _RouteProfile.forType(RouteType type, math.Random rng) {
    final phase = rng.nextDouble() * 1000;
    switch (type) {
      case RouteType.mountain:
        // Long climbs and descents (±6 %).
        return _RouteProfile(
            30, 0.62, (t) => 0.06 * math.sin((t + phase) / 420), _never);
      case RouteType.forest:
        // Rolling trail.
        return _RouteProfile(
            27, 0.55, (t) => 0.03 * math.sin((t + phase) / 150), _never);
      case RouteType.road:
        // Mostly flat and fast.
        return _RouteProfile(
            34, 0.58, (t) => 0.012 * math.sin((t + phase) / 600), _never);
      case RouteType.city:
        // Flat, with a 20 s traffic stop roughly every 4 minutes.
        return _RouteProfile(28, 0.5, (_) => 0,
            (t) => t > 300 && (t + phase.toInt()) % 240 < 20);
    }
  }
}
