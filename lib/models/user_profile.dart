import 'body_metrics.dart';

enum UnitSystem {
  metric('Metric'),
  imperial('Imperial');

  const UnitSystem(this.label);
  final String label;

  static UnitSystem fromWire(Object? v) =>
      v == 'imperial' ? UnitSystem.imperial : UnitSystem.metric;
}

/// User profile and preferences. Stored at `users/{uid}`.
///
/// Lifetime totals are *not* stored here; they are derived from the session
/// summaries (see AnalyticsService) so they can never drift out of sync.
class UserProfile {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String avatarInitials;
  final int avatarStyle;
  final UnitSystem unit;
  final bool alertsEnabled;
  final DateTime? createdAt;

  /// Height for BMI. Null until the user enters it.
  final double? heightCm;
  final WeightGoal? weightGoal;

  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.avatarInitials,
    this.avatarStyle = 0,
    this.unit = UnitSystem.metric,
    this.alertsEnabled = true,
    this.createdAt,
    this.heightCm,
    this.weightGoal,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  static String initialsFor(String first, String last) {
    final a = first.trim().isNotEmpty ? first.trim()[0] : '';
    final b = last.trim().isNotEmpty ? last.trim()[0] : '';
    final s = '$a$b'.toUpperCase();
    return s.isEmpty ? '?' : s;
  }

  /// Placeholder used while the profile document is loading / being created.
  factory UserProfile.placeholder(String uid, String email) => UserProfile(
        id: uid,
        firstName: email.split('@').first,
        lastName: '',
        email: email,
        avatarInitials: email.isNotEmpty ? email[0].toUpperCase() : '?',
      );

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    String? avatarInitials,
    int? avatarStyle,
    UnitSystem? unit,
    bool? alertsEnabled,
    double? heightCm,
    WeightGoal? weightGoal,
    bool clearWeightGoal = false,
  }) =>
      UserProfile(
        id: id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email,
        avatarInitials: avatarInitials ?? this.avatarInitials,
        avatarStyle: avatarStyle ?? this.avatarStyle,
        unit: unit ?? this.unit,
        alertsEnabled: alertsEnabled ?? this.alertsEnabled,
        createdAt: createdAt,
        heightCm: heightCm ?? this.heightCm,
        weightGoal: clearWeightGoal ? null : (weightGoal ?? this.weightGoal),
      );

  Map<String, dynamic> toMap() => {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'avatarInitials': avatarInitials,
        'avatarStyle': avatarStyle,
        'preferences': {
          'unit': unit.name,
          'alertsEnabled': alertsEnabled,
        },
        'heightCm': heightCm,
        // Explicit null clears it (profile writes use merge).
        'weightGoal': weightGoal?.toMap(),
      };

  factory UserProfile.fromMap(String id, Map<String, dynamic> m) {
    final prefs = (m['preferences'] as Map<String, dynamic>?) ?? const {};
    final first = m['firstName'] as String? ?? '';
    final last = m['lastName'] as String? ?? '';
    return UserProfile(
      id: id,
      firstName: first,
      lastName: last,
      email: m['email'] as String? ?? '',
      avatarInitials:
          m['avatarInitials'] as String? ?? initialsFor(first, last),
      avatarStyle: (m['avatarStyle'] as num?)?.toInt() ?? 0,
      unit: UnitSystem.fromWire(prefs['unit']),
      alertsEnabled: prefs['alertsEnabled'] as bool? ?? true,
      createdAt: m['createdAt'] as DateTime?,
      heightCm: (m['heightCm'] as num?)?.toDouble(),
      weightGoal: WeightGoal.fromMap(m['weightGoal']),
    );
  }
}

/// Lifetime totals derived from all sessions.
class LifetimeStats {
  final int totalRides;
  final double totalDistanceKm;
  final Duration totalActiveTime;

  const LifetimeStats({
    required this.totalRides,
    required this.totalDistanceKm,
    required this.totalActiveTime,
  });

  double get totalActiveHours => totalActiveTime.inSeconds / 3600;

  static const LifetimeStats zero = LifetimeStats(
      totalRides: 0, totalDistanceKm: 0, totalActiveTime: Duration.zero);
}
