/// Body measurements: weight log entries, BMI and the weight goal.
/// Pure Dart; values are always stored in metric (kg, cm).
library;

/// One weigh-in. Stored at `users/{uid}/weights/{id}`.
class WeightEntry {
  final String id;
  final double kg;
  final DateTime recordedAt;

  const WeightEntry(
      {required this.id, required this.kg, required this.recordedAt});

  Map<String, dynamic> toMap() => {'kg': kg, 'recordedAt': recordedAt};

  factory WeightEntry.fromMap(String id, Map<String, dynamic> m) => WeightEntry(
        id: id,
        kg: (m['kg'] as num?)?.toDouble() ?? 0,
        recordedAt: m['recordedAt'] as DateTime? ?? DateTime.now(),
      );
}

/// WHO adult BMI categories.
enum BmiCategory {
  underweight('Underweight', 0, 18.5),
  normal('Healthy', 18.5, 25),
  overweight('Overweight', 25, 30),
  obese('Obese', 30, 100);

  const BmiCategory(this.label, this.min, this.max);
  final String label;
  final double min;
  final double max;

  String get range => switch (this) {
        BmiCategory.underweight => '< 18.5',
        BmiCategory.normal => '18.5 – 24.9',
        BmiCategory.overweight => '25 – 29.9',
        BmiCategory.obese => '≥ 30',
      };

  static BmiCategory of(double bmi) => BmiCategory.values
      .firstWhere((c) => bmi < c.max, orElse: () => BmiCategory.obese);
}

class Bmi {
  final double value;
  const Bmi(this.value);

  BmiCategory get category => BmiCategory.of(value);

  /// Returns null if either measurement is missing or implausible.
  static Bmi? calculate({double? weightKg, double? heightCm}) {
    if (weightKg == null || heightCm == null) return null;
    if (weightKg < 20 || weightKg > 400 || heightCm < 50 || heightCm > 260) {
      return null;
    }
    final m = heightCm / 100;
    return Bmi(weightKg / (m * m));
  }

  /// Weight range (kg) that gives a healthy BMI at [heightCm].
  static ({double min, double max}) healthyWeightRange(double heightCm) {
    final m2 = (heightCm / 100) * (heightCm / 100);
    return (min: 18.5 * m2, max: 24.9 * m2);
  }
}

/// Target weight. Stored inside the profile document as `weightGoal`.
class WeightGoal {
  final double startKg;
  final double targetKg;
  final DateTime startedAt;

  const WeightGoal({
    required this.startKg,
    required this.targetKg,
    required this.startedAt,
  });

  bool get isLoss => targetKg < startKg;

  /// 0..1 progress from start towards target.
  double progress(double currentKg) {
    final total = startKg - targetKg;
    if (total.abs() < 0.05) return 1;
    return ((startKg - currentKg) / total).clamp(0.0, 1.0);
  }

  bool isAchieved(double currentKg) =>
      isLoss ? currentKg <= targetKg : currentKg >= targetKg;

  /// kg still to lose (positive) or gain (negative).
  double remaining(double currentKg) => currentKg - targetKg;

  Map<String, dynamic> toMap() =>
      {'startKg': startKg, 'targetKg': targetKg, 'startedAt': startedAt};

  static WeightGoal? fromMap(Object? m) {
    if (m is! Map) return null;
    final start = (m['startKg'] as num?)?.toDouble();
    final target = (m['targetKg'] as num?)?.toDouble();
    if (start == null || target == null) return null;
    return WeightGoal(
      startKg: start,
      targetKg: target,
      startedAt: m['startedAt'] as DateTime? ?? DateTime.now(),
    );
  }
}

/// Unit conversion helpers.
class BodyUnits {
  BodyUnits._();
  static const double kgPerLb = 0.45359237;
  static const double cmPerInch = 2.54;

  static double kgToLb(double kg) => kg / kgPerLb;
  static double lbToKg(double lb) => lb * kgPerLb;

  static ({int feet, double inches}) cmToFeetInches(double cm) {
    final totalIn = cm / cmPerInch;
    final feet = totalIn ~/ 12;
    return (feet: feet, inches: totalIn - feet * 12);
  }

  static double feetInchesToCm(int feet, double inches) =>
      (feet * 12 + inches) * cmPerInch;
}
