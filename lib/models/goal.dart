enum GoalType {
  distance('Distance', 'km'),
  rides('Rides', 'sessions'),
  activeTime('Active Time', 'hours');

  const GoalType(this.label, this.unit);
  final String label;
  final String unit;

  static GoalType fromWire(Object? v) => GoalType.values
      .firstWhere((t) => t.name == v, orElse: () => GoalType.distance);

  /// Slider bounds for the goal editor.
  ({double min, double max, int divisions}) sliderRange(GoalPeriod period) {
    final scale = period == GoalPeriod.monthly ? 4.0 : 1.0;
    return switch (this) {
      GoalType.rides => (
          min: 1,
          max: 14 * scale,
          divisions: (14 * scale - 1).round()
        ),
      GoalType.activeTime => (
          min: 0.5,
          max: 20 * scale,
          divisions: ((20 * scale - 0.5) * 2).round()
        ),
      GoalType.distance => (
          min: 10,
          max: 200 * scale,
          divisions: ((200 * scale - 10) / 5).round()
        ),
    };
  }

  double defaultTarget(GoalPeriod period) {
    final base = switch (this) {
      GoalType.distance => 70.0,
      GoalType.rides => 4.0,
      GoalType.activeTime => 3.0,
    };
    return period == GoalPeriod.monthly ? base * 4 : base;
  }
}

enum GoalPeriod {
  weekly('Weekly', 'This week'),
  monthly('Monthly', 'This month');

  const GoalPeriod(this.label, this.currentLabel);
  final String label;
  final String currentLabel;

  static GoalPeriod fromWire(Object? v) =>
      v == 'monthly' ? GoalPeriod.monthly : GoalPeriod.weekly;
}

/// A fitness goal. Stored at `users/{uid}/goals/{period}_{type}` (one goal per
/// type and period). [current] is computed from sessions, never stored.
class Goal {
  final String id;
  final GoalType type;
  final GoalPeriod period;
  final double target;
  final double current;

  const Goal({
    required this.id,
    required this.type,
    required this.period,
    required this.target,
    this.current = 0,
  });

  static String idFor(GoalType type, GoalPeriod period) =>
      '${period.name}_${type.name}';

  String get label => '${period.label} ${type.label.toLowerCase()}';
  String get unit => type.unit;

  double get progressRatio =>
      target <= 0 ? 0 : (current / target).clamp(0.0, 1.0);
  bool get isAchieved => target > 0 && current >= target;

  String get currentFormatted => _format(current, decimals: 1);
  String get targetFormatted => _format(target, decimals: 0);

  String _format(double v, {required int decimals}) {
    switch (type) {
      case GoalType.distance:
        return '${v.toStringAsFixed(decimals)} km';
      case GoalType.rides:
        return '${v.toInt()} sessions';
      case GoalType.activeTime:
        final totalMin = (v * 60).round();
        final h = totalMin ~/ 60;
        final m = totalMin % 60;
        if (m == 0) return '${h}h';
        return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
  }

  Goal copyWith({double? target, double? current}) => Goal(
        id: id,
        type: type,
        period: period,
        target: target ?? this.target,
        current: current ?? this.current,
      );

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'period': period.name,
        'target': target,
      };

  factory Goal.fromMap(String id, Map<String, dynamic> m) => Goal(
        id: id,
        type: GoalType.fromWire(m['type']),
        period: GoalPeriod.fromWire(m['period']),
        target: (m['target'] as num?)?.toDouble() ?? 0,
      );

  static List<Goal> defaults() => [
        for (final t in GoalType.values)
          Goal(
            id: idFor(t, GoalPeriod.weekly),
            type: t,
            period: GoalPeriod.weekly,
            target: t.defaultTarget(GoalPeriod.weekly),
          ),
      ];
}
