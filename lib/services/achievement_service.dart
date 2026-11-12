import '../models/achievement.dart';
import '../models/workout_session.dart';
import 'analytics_service.dart';

/// Achievement catalog + unlock rules, evaluated against the session history.
///
/// The earned date is the end time of the ride that first satisfied the rule,
/// so evaluation is deterministic: any device computes the same result.
class AchievementService {
  const AchievementService();

  static const List<Achievement> catalog = [
    Achievement(
        id: 'first_ride',
        title: 'First Pedal',
        description: 'Complete your first VR ride',
        icon: 'bike'),
    Achievement(
        id: 'endurance',
        title: 'Endurance',
        description: 'Ride for 60 minutes in a single session',
        icon: 'timer'),
    Achievement(
        id: 'red_zone',
        title: 'Red Zone',
        description: 'Spend 10 minutes in high intensity in one ride',
        icon: 'fire'),
    Achievement(
        id: 'explorer',
        title: 'Explorer',
        description: 'Ride in every environment: mountain, forest, road, city',
        icon: 'explore'),
    Achievement(
        id: 'mountain_goat',
        title: 'Mountain Goat',
        description: 'Complete 5 mountain rides',
        icon: 'mountain'),
    Achievement(
        id: 'early_bird',
        title: 'Early Bird',
        description: '10 rides started before 7 AM',
        icon: 'sunrise'),
    Achievement(
        id: 'century_rider',
        title: 'Century Rider',
        description: 'Ride 100 km in a single week',
        icon: 'trophy'),
    Achievement(
        id: 'consistency_king',
        title: 'Consistency King',
        description: 'Ride at least once a week for 4 weeks in a row',
        icon: 'crown'),
    Achievement(
        id: 'road_warrior',
        title: 'Road Warrior',
        description: 'Ride 500 km in total',
        icon: 'road'),
  ];

  /// Returns achievement id -> earned date for every satisfied rule.
  Map<String, DateTime> evaluate(List<WorkoutSession> sessions) {
    final ordered = [...sessions]
      ..sort((a, b) => a.endedAt.compareTo(b.endedAt));
    final earned = <String, DateTime>{};
    void award(String id, DateTime at) => earned.putIfAbsent(id, () => at);

    var totalKm = 0.0;
    var earlyRides = 0;
    var mountainRides = 0;
    final routeTypes = <RouteType>{};
    final weeklyKm = <DateTime, double>{};
    final weeksRidden = <DateTime>{};

    for (final s in ordered) {
      final at = s.endedAt;
      award('first_ride', at);
      if (s.duration.inMinutes >= 60) award('endurance', at);
      if (s.intensitySeconds.high >= 600) award('red_zone', at);

      routeTypes.add(s.routeType);
      if (routeTypes.length == RouteType.values.length) award('explorer', at);

      if (s.routeType == RouteType.mountain && ++mountainRides >= 5) {
        award('mountain_goat', at);
      }
      if (s.dateTime.hour < 7 && ++earlyRides >= 10) award('early_bird', at);

      final week = AnalyticsService.weekStart(s.dateTime);
      weeklyKm[week] = (weeklyKm[week] ?? 0) + s.distanceKm;
      if (weeklyKm[week]! >= 100) award('century_rider', at);

      weeksRidden.add(week);
      if (_hasStreak(weeksRidden, week, 4)) award('consistency_king', at);

      totalKm += s.distanceKm;
      if (totalKm >= 500) award('road_warrior', at);
    }
    return earned;
  }

  /// Catalog entries merged with stored unlock dates.
  List<Achievement> merge(Map<String, DateTime> earned) => catalog
      .map((a) => earned[a.id] != null ? a.earned(earned[a.id]!) : a)
      .toList();

  static Achievement? byId(String id) {
    for (final a in catalog) {
      if (a.id == id) return a;
    }
    return null;
  }

  bool _hasStreak(Set<DateTime> weeks, DateTime last, int length) {
    var w = last;
    for (var i = 0; i < length; i++) {
      if (!weeks.contains(w)) return false;
      w = AnalyticsService.weekStart(w.subtract(const Duration(days: 1)));
    }
    return true;
  }
}
