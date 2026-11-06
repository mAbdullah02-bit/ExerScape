enum GoalType { distance, rides, activeTime }

/// A single weekly fitness goal
class Goal {
  final String id;
  final GoalType type;
  final String label;
  final String unit;
  final double target;
  final double current;
  final String iconPath; // emoji or SF symbol name

  const Goal({
    required this.id,
    required this.type,
    required this.label,
    required this.unit,
    required this.target,
    required this.current,
    required this.iconPath,
  });

  double get progressRatio => (current / target).clamp(0.0, 1.0);
  bool get isAchieved => current >= target;

  String get currentFormatted {
    switch (type) {
      case GoalType.distance:
        return '${current.toStringAsFixed(1)} km';
      case GoalType.rides:
        return '${current.toInt()} sessions';
      case GoalType.activeTime:
        final h = current.toInt();
        final m = ((current - h) * 60).toInt();
        return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
  }

  String get targetFormatted {
    switch (type) {
      case GoalType.distance:
        return '${target.toStringAsFixed(0)} km';
      case GoalType.rides:
        return '${target.toInt()} sessions';
      case GoalType.activeTime:
        final h = target.toInt();
        final m = ((target - h) * 60).toInt();
        return '${h}h ${m > 0 ? ' ${m}m' : ''}';
    }
  }
}

/// Earned milestone badge
class Milestone {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final DateTime earnedOn;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.earnedOn,
  });
}
