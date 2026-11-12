import '../models/intensity_level.dart';

/// Rule-based intensity classifier used until the trained ML model
/// (Random Forest / KNN / SVM) is exported to the Quest.
///
/// IMPORTANT: The Unity app's `HeuristicIntensityClassifier.cs` implements the
/// exact same thresholds, so simulated sessions generated on the phone look
/// like the ones the headset uploads.
class IntensityHeuristic {
  final int restingHeartRate;
  final int maxHeartRate;

  const IntensityHeuristic({
    this.restingHeartRate = 62,
    this.maxHeartRate = 188,
  });

  /// Heart-rate-reserve thresholds (Karvonen).
  static const double hrrMedium = 0.55;
  static const double hrrHigh = 0.75;

  /// Fallback effort-score thresholds when no heart rate is available.
  static const double effortMedium = 0.55;
  static const double effortHigh = 0.80;

  /// Classifies one rolling window. [heartRate] is null/0 when the strap is
  /// disconnected.
  IntensityLevel classify({
    required double speedKmh,
    required double cadenceRpm,
    double? heartRate,
  }) {
    if (heartRate != null && heartRate > 0) {
      final hrr =
          (heartRate - restingHeartRate) / (maxHeartRate - restingHeartRate);
      if (hrr >= hrrHigh) return IntensityLevel.high;
      if (hrr >= hrrMedium) return IntensityLevel.medium;
      return IntensityLevel.low;
    }
    final effort = 0.6 * (speedKmh / 35.0) + 0.4 * (cadenceRpm / 100.0);
    if (effort >= effortHigh) return IntensityLevel.high;
    if (effort >= effortMedium) return IntensityLevel.medium;
    return IntensityLevel.low;
  }
}
