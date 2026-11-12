/// ML-classified exercise intensity (output of the Quest-side model).
enum IntensityLevel {
  low('Low'),
  medium('Medium'),
  high('High');

  const IntensityLevel(this.label);
  final String label;

  /// Wire value stored in Firestore ('low' | 'medium' | 'high').
  String get wire => name;

  static IntensityLevel fromWire(Object? value) => IntensityLevel.values
      .firstWhere((l) => l.name == value, orElse: () => IntensityLevel.low);

  /// Index form used in compact telemetry arrays (0 / 1 / 2).
  static IntensityLevel fromIndex(int i) =>
      IntensityLevel.values[i.clamp(0, IntensityLevel.values.length - 1)];
}

/// Seconds spent in each intensity zone during a session.
class IntensitySeconds {
  final int low;
  final int medium;
  final int high;

  const IntensitySeconds({this.low = 0, this.medium = 0, this.high = 0});

  int get total => low + medium + high;

  int of(IntensityLevel level) => switch (level) {
        IntensityLevel.low => low,
        IntensityLevel.medium => medium,
        IntensityLevel.high => high,
      };

  IntensityLevel get dominant {
    if (high >= medium && high >= low && high > 0) return IntensityLevel.high;
    if (medium >= low && medium > 0) return IntensityLevel.medium;
    return IntensityLevel.low;
  }

  IntensitySeconds operator +(IntensitySeconds o) => IntensitySeconds(
        low: low + o.low,
        medium: medium + o.medium,
        high: high + o.high,
      );

  IntensityDistribution toDistribution() {
    final t = total;
    if (t == 0) {
      return const IntensityDistribution(
          lowPercent: 0, mediumPercent: 0, highPercent: 0);
    }
    return IntensityDistribution(
      lowPercent: low * 100 / t,
      mediumPercent: medium * 100 / t,
      highPercent: high * 100 / t,
    );
  }

  Map<String, dynamic> toMap() => {'low': low, 'medium': medium, 'high': high};

  factory IntensitySeconds.fromMap(Map<String, dynamic>? m) => IntensitySeconds(
        low: (m?['low'] as num?)?.toInt() ?? 0,
        medium: (m?['medium'] as num?)?.toInt() ?? 0,
        high: (m?['high'] as num?)?.toInt() ?? 0,
      );
}

/// Distribution of intensity zones for a session or a time range (percent).
class IntensityDistribution {
  final double lowPercent;
  final double mediumPercent;
  final double highPercent;

  const IntensityDistribution({
    required this.lowPercent,
    required this.mediumPercent,
    required this.highPercent,
  });

  bool get isEmpty => lowPercent + mediumPercent + highPercent == 0;

  double of(IntensityLevel level) => switch (level) {
        IntensityLevel.low => lowPercent,
        IntensityLevel.medium => mediumPercent,
        IntensityLevel.high => highPercent,
      };
}
