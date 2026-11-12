import 'intensity_level.dart';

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

/// Downsampled chart data for one session.
///
/// Stored separately from the summary at
/// `users/{uid}/sessions/{id}/details/series` so the history list stays cheap.
///
/// Wire format (parallel arrays, same length):
///   t[]          elapsed seconds
///   speed[]      km/h
///   heartRate[]  bpm, 0 = no reading (strap disconnected)
///   cadence[]    rpm
///   intensitySegments[] {startSec, endSec, level}
class SessionDetails {
  final int durationSec;
  final List<TimeSeriesPoint> speed;
  final List<TimeSeriesPoint> heartRate;
  final List<TimeSeriesPoint> cadence;
  final List<IntensitySegment> intensityTimeline;

  const SessionDetails({
    required this.durationSec,
    required this.speed,
    required this.heartRate,
    required this.cadence,
    required this.intensityTimeline,
  });

  static const SessionDetails empty = SessionDetails(
      durationSec: 0,
      speed: [],
      heartRate: [],
      cadence: [],
      intensityTimeline: []);

  bool get hasHeartRate => heartRate.isNotEmpty;

  Map<String, dynamic> toMap() {
    // Rebuild the parallel-array wire format from the speed series timeline.
    final t = speed.map((p) => p.timeSeconds).toList();
    double valueAt(List<TimeSeriesPoint> series, double time) {
      for (final p in series) {
        if (p.timeSeconds == time) return p.value;
      }
      return 0;
    }

    return {
      'durationSec': durationSec,
      't': t,
      'speed': speed.map((p) => _round1(p.value)).toList(),
      'heartRate': t.map((x) => valueAt(heartRate, x).round()).toList(),
      'cadence': t.map((x) => valueAt(cadence, x).round()).toList(),
      'intensitySegments': intensityTimeline
          .map((s) => {
                'startSec': (s.startPercent * durationSec).round(),
                'endSec': (s.endPercent * durationSec).round(),
                'level': s.level.wire,
              })
          .toList(),
    };
  }

  factory SessionDetails.fromMap(Map<String, dynamic> m) {
    final duration = (m['durationSec'] as num?)?.toInt() ?? 0;
    final t = _nums(m['t']);
    List<TimeSeriesPoint> series(String key, {bool dropZeros = false}) {
      final values = _nums(m[key]);
      final out = <TimeSeriesPoint>[];
      for (var i = 0; i < t.length && i < values.length; i++) {
        if (dropZeros && values[i] <= 0) continue;
        out.add(TimeSeriesPoint(t[i], values[i]));
      }
      return out;
    }

    final segs = (m['intensitySegments'] as List?) ?? const [];
    final span = duration > 0 ? duration.toDouble() : (t.isEmpty ? 1 : t.last);
    return SessionDetails(
      durationSec: duration,
      speed: series('speed'),
      heartRate: series('heartRate', dropZeros: true),
      cadence: series('cadence'),
      intensityTimeline: segs.whereType<Map>().map((s) {
        final start = (s['startSec'] as num?)?.toDouble() ?? 0;
        final end = (s['endSec'] as num?)?.toDouble() ?? 0;
        return IntensitySegment(
          startPercent: (start / span).clamp(0.0, 1.0),
          endPercent: (end / span).clamp(0.0, 1.0),
          level: IntensityLevel.fromWire(s['level']),
        );
      }).toList(),
    );
  }

  static List<double> _nums(Object? v) =>
      (v as List?)?.map((e) => (e as num?)?.toDouble() ?? 0).toList() ??
      const [];

  static double _round1(double v) => (v * 10).roundToDouble() / 10;
}
