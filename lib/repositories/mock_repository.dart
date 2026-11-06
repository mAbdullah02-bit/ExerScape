import '../models/workout_session.dart';
import '../models/user_profile.dart';
import '../models/goal.dart';
import '../models/analytics_data.dart';

/// Mock data repository with Figma-matching demo data
class MockRepository {
  static final MockRepository instance = MockRepository._();
  MockRepository._();

  // ===================== USER =====================
  UserProfile get currentUser => const UserProfile(
    id: 'user_01',
    firstName: 'Alex',
    lastName: 'Johnson',
    email: 'alex.johnson@example.com',
    avatarInitials: 'AJ',
    totalRides: 48,
    totalDistanceKm: 684.7,
    totalActiveHours: 27.4,
    vrDeviceConnected: true,
    vrDeviceName: 'Meta Quest 2',
  );

  // ===================== SESSIONS =====================
  List<WorkoutSession> get allSessions => _sessions;

  List<WorkoutSession> get _sessions => [
    WorkoutSession(
      id: 's_01',
      routeName: 'Alpine Valley',
      routeType: RouteType.mountain,
      dateTime: DateTime(2024, 11, 1, 7, 15),
      duration: const Duration(minutes: 42, seconds: 18),
      distanceKm: 18.6,
      avgSpeedKmh: 26.4,
      maxSpeedKmh: 41.8,
      avgHeartRate: 148,
      maxHeartRate: 176,
      avgCadenceRpm: 82,
      dominantIntensity: IntensityLevel.high,
      intensityDistribution: const IntensityDistribution(
        lowPercent: 34, mediumPercent: 46, highPercent: 20,
      ),
      speedTimeSeries: _alpineSpeedSeries,
      heartRateTimeSeries: _alpineHeartRateSeries,
      intensityTimeline: const [
        IntensitySegment(startPercent: 0.0, endPercent: 0.25, level: IntensityLevel.low),
        IntensitySegment(startPercent: 0.25, endPercent: 0.55, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.55, endPercent: 0.70, level: IntensityLevel.high),
        IntensitySegment(startPercent: 0.70, endPercent: 0.85, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.85, endPercent: 1.0, level: IntensityLevel.low),
      ],
      aiSummary: 'Strong performance on Alpine Valley. Your average speed of 26.4 km/h represents a 3.2% improvement over your last mountain route. Heart rate stayed in an efficient zone for 80% of the ride. Consider pacing the first 10 minutes slower to extend high-intensity output.',
    ),
    WorkoutSession(
      id: 's_02',
      routeName: 'Coastal Breeze',
      routeType: RouteType.coast,
      dateTime: DateTime(2024, 10, 29, 6, 45),
      duration: const Duration(minutes: 38, seconds: 42),
      distanceKm: 15.2,
      avgSpeedKmh: 23.5,
      maxSpeedKmh: 35.1,
      avgHeartRate: 135,
      maxHeartRate: 158,
      avgCadenceRpm: 78,
      dominantIntensity: IntensityLevel.medium,
      intensityDistribution: const IntensityDistribution(
        lowPercent: 45, mediumPercent: 42, highPercent: 13,
      ),
      speedTimeSeries: _coastSpeedSeries,
      heartRateTimeSeries: _coastHeartRateSeries,
      intensityTimeline: const [
        IntensitySegment(startPercent: 0.0, endPercent: 0.35, level: IntensityLevel.low),
        IntensitySegment(startPercent: 0.35, endPercent: 0.65, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.65, endPercent: 0.80, level: IntensityLevel.high),
        IntensitySegment(startPercent: 0.80, endPercent: 1.0, level: IntensityLevel.low),
      ],
      aiSummary: 'A well-paced coastal ride. Your heart rate management was excellent, maintaining aerobic efficiency throughout. The 13% high-intensity effort is appropriate for active recovery sessions.',
    ),
    WorkoutSession(
      id: 's_03',
      routeName: 'Forest Trail',
      routeType: RouteType.forest,
      dateTime: DateTime(2024, 10, 26, 8, 0),
      duration: const Duration(minutes: 55, seconds: 10),
      distanceKm: 22.4,
      avgSpeedKmh: 24.4,
      maxSpeedKmh: 38.6,
      avgHeartRate: 142,
      maxHeartRate: 171,
      avgCadenceRpm: 80,
      dominantIntensity: IntensityLevel.medium,
      intensityDistribution: const IntensityDistribution(
        lowPercent: 25, mediumPercent: 55, highPercent: 20,
      ),
      speedTimeSeries: _forestSpeedSeries,
      heartRateTimeSeries: _forestHeartRateSeries,
      intensityTimeline: const [
        IntensitySegment(startPercent: 0.0, endPercent: 0.15, level: IntensityLevel.low),
        IntensitySegment(startPercent: 0.15, endPercent: 0.50, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.50, endPercent: 0.70, level: IntensityLevel.high),
        IntensitySegment(startPercent: 0.70, endPercent: 0.85, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.85, endPercent: 1.0, level: IntensityLevel.low),
      ],
      aiSummary: 'Your longest ride this week. Forest Trail showed consistent pacing with a solid medium-intensity core. Consider adding interval training on shorter sessions to push into the high zone more sustainably.',
    ),
    WorkoutSession(
      id: 's_04',
      routeName: 'Desert Dunes',
      routeType: RouteType.desert,
      dateTime: DateTime(2024, 10, 22, 7, 30),
      duration: const Duration(minutes: 32, seconds: 45),
      distanceKm: 12.8,
      avgSpeedKmh: 23.5,
      maxSpeedKmh: 36.2,
      avgHeartRate: 139,
      maxHeartRate: 165,
      avgCadenceRpm: 76,
      dominantIntensity: IntensityLevel.low,
      intensityDistribution: const IntensityDistribution(
        lowPercent: 60, mediumPercent: 32, highPercent: 8,
      ),
      speedTimeSeries: _desertSpeedSeries,
      heartRateTimeSeries: _desertHeartRateSeries,
      intensityTimeline: const [
        IntensitySegment(startPercent: 0.0, endPercent: 0.50, level: IntensityLevel.low),
        IntensitySegment(startPercent: 0.50, endPercent: 0.75, level: IntensityLevel.medium),
        IntensitySegment(startPercent: 0.75, endPercent: 0.88, level: IntensityLevel.high),
        IntensitySegment(startPercent: 0.88, endPercent: 1.0, level: IntensityLevel.low),
      ],
      aiSummary: 'Recovery ride well executed. Heart rate stayed mostly aerobic. Desert Dunes is perfect for active recovery between harder efforts.',
    ),
  ];

  // Time series data
  static const List<TimeSeriesPoint> _alpineSpeedSeries = [
    TimeSeriesPoint(0, 0), TimeSeriesPoint(120, 18), TimeSeriesPoint(300, 24),
    TimeSeriesPoint(600, 28), TimeSeriesPoint(900, 32), TimeSeriesPoint(1200, 29),
    TimeSeriesPoint(1500, 35), TimeSeriesPoint(1800, 38), TimeSeriesPoint(2100, 41),
    TimeSeriesPoint(2400, 36), TimeSeriesPoint(2538, 26),
  ];

  static const List<TimeSeriesPoint> _alpineHeartRateSeries = [
    TimeSeriesPoint(0, 90), TimeSeriesPoint(120, 110), TimeSeriesPoint(300, 130),
    TimeSeriesPoint(600, 142), TimeSeriesPoint(900, 150), TimeSeriesPoint(1200, 155),
    TimeSeriesPoint(1500, 162), TimeSeriesPoint(1800, 170), TimeSeriesPoint(2100, 176),
    TimeSeriesPoint(2400, 165), TimeSeriesPoint(2538, 148),
  ];

  static const List<TimeSeriesPoint> _coastSpeedSeries = [
    TimeSeriesPoint(0, 0), TimeSeriesPoint(120, 15), TimeSeriesPoint(400, 22),
    TimeSeriesPoint(800, 25), TimeSeriesPoint(1200, 28), TimeSeriesPoint(1600, 24),
    TimeSeriesPoint(2000, 30), TimeSeriesPoint(2322, 20),
  ];

  static const List<TimeSeriesPoint> _coastHeartRateSeries = [
    TimeSeriesPoint(0, 85), TimeSeriesPoint(120, 105), TimeSeriesPoint(400, 125),
    TimeSeriesPoint(800, 138), TimeSeriesPoint(1200, 145), TimeSeriesPoint(1600, 150),
    TimeSeriesPoint(2000, 158), TimeSeriesPoint(2322, 135),
  ];

  static const List<TimeSeriesPoint> _forestSpeedSeries = [
    TimeSeriesPoint(0, 0), TimeSeriesPoint(200, 20), TimeSeriesPoint(600, 25),
    TimeSeriesPoint(1200, 27), TimeSeriesPoint(1800, 30), TimeSeriesPoint(2400, 35),
    TimeSeriesPoint(2800, 38), TimeSeriesPoint(3200, 32), TimeSeriesPoint(3310, 24),
  ];

  static const List<TimeSeriesPoint> _forestHeartRateSeries = [
    TimeSeriesPoint(0, 88), TimeSeriesPoint(200, 112), TimeSeriesPoint(600, 132),
    TimeSeriesPoint(1200, 142), TimeSeriesPoint(1800, 152), TimeSeriesPoint(2400, 162),
    TimeSeriesPoint(2800, 171), TimeSeriesPoint(3200, 158), TimeSeriesPoint(3310, 142),
  ];

  static const List<TimeSeriesPoint> _desertSpeedSeries = [
    TimeSeriesPoint(0, 0), TimeSeriesPoint(180, 18), TimeSeriesPoint(600, 22),
    TimeSeriesPoint(1200, 25), TimeSeriesPoint(1600, 28), TimeSeriesPoint(1965, 23),
  ];

  static const List<TimeSeriesPoint> _desertHeartRateSeries = [
    TimeSeriesPoint(0, 80), TimeSeriesPoint(180, 100), TimeSeriesPoint(600, 120),
    TimeSeriesPoint(1200, 135), TimeSeriesPoint(1600, 145), TimeSeriesPoint(1965, 139),
  ];

  // ===================== WEEKLY ACTIVITY =====================
  /// Bar chart data: [Mon, Tue, Wed, Thu, Fri, Sat, Sun]
  List<double> get weeklyDistances => [8.2, 0, 12.4, 0, 18.6, 0, 0];
  List<String> get weekDayLabels => ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  int get weeklyHighlightIndex => 4; // Friday

  // ===================== GOALS =====================
  List<Goal> get weeklyGoals => [
    const Goal(
      id: 'g_01',
      type: GoalType.distance,
      label: 'Weekly Distance',
      unit: 'km',
      target: 70,
      current: 57.2,
      iconPath: '🚴',
    ),
    const Goal(
      id: 'g_02',
      type: GoalType.rides,
      label: 'Rides This Week',
      unit: 'sessions',
      target: 4,
      current: 4,
      iconPath: '⚡',
    ),
    const Goal(
      id: 'g_03',
      type: GoalType.activeTime,
      label: 'Active Time',
      unit: 'hours',
      target: 3,
      current: 2.3,
      iconPath: '⏱️',
    ),
  ];

  List<bool> get weeklyConsistency => [true, false, true, false, true, false, false];

  List<Milestone> get milestones => [
    Milestone(
      id: 'm_01',
      title: 'Century Rider',
      description: 'Completed 100+ km in a week',
      emoji: '🏆',
      earnedOn: DateTime(2024, 10, 1),
    ),
    Milestone(
      id: 'm_02',
      title: 'Early Bird',
      description: '10 rides before 7 AM',
      emoji: '🌅',
      earnedOn: DateTime(2024, 10, 15),
    ),
    Milestone(
      id: 'm_03',
      title: 'Mountain Goat',
      description: 'Completed all mountain routes',
      emoji: '⛰️',
      earnedOn: DateTime(2024, 10, 20),
    ),
    Milestone(
      id: 'm_04',
      title: 'Consistency King',
      description: '4-week streak',
      emoji: '👑',
      earnedOn: DateTime(2024, 11, 1),
    ),
  ];

  // ===================== ANALYTICS =====================
  AnalyticsSummary get weeklyAnalytics => AnalyticsSummary(
    totalDistanceKm: 57.2,
    distanceChangePercent: 14.2,
    workoutsPerWeek: 3.2,
    totalActiveHours: 8.7,
    distanceTrend: _last7DaysDistance,
    avgSpeedTrend: _last7DaysAvgSpeed,
    maxSpeedTrend: _last7DaysMaxSpeed,
    avgHeartRateTrend: _last7DaysAvgHR,
    maxHeartRateTrend: _last7DaysMaxHR,
    intensityLowPercent: 36,
    intensityMediumPercent: 44,
    intensityHighPercent: 20,
  );

  static final List<AnalyticsDataPoint> _last7DaysDistance = List.generate(
    7,
    (i) => AnalyticsDataPoint(
      DateTime.now().subtract(Duration(days: 6 - i)),
      [8.2, 0.0, 12.4, 0.0, 18.6, 15.2, 2.8][i],
    ),
  );

  static final List<AnalyticsDataPoint> _last7DaysAvgSpeed = List.generate(
    7,
    (i) => AnalyticsDataPoint(
      DateTime.now().subtract(Duration(days: 6 - i)),
      [24.1, 0.0, 22.8, 0.0, 26.4, 23.5, 20.1][i],
    ),
  );

  static final List<AnalyticsDataPoint> _last7DaysMaxSpeed = List.generate(
    7,
    (i) => AnalyticsDataPoint(
      DateTime.now().subtract(Duration(days: 6 - i)),
      [38.5, 0.0, 35.2, 0.0, 41.8, 35.1, 31.4][i],
    ),
  );

  static final List<AnalyticsDataPoint> _last7DaysAvgHR = List.generate(
    7,
    (i) => AnalyticsDataPoint(
      DateTime.now().subtract(Duration(days: 6 - i)),
      [144.0, 0.0, 142.0, 0.0, 148.0, 135.0, 128.0][i],
    ),
  );

  static final List<AnalyticsDataPoint> _last7DaysMaxHR = List.generate(
    7,
    (i) => AnalyticsDataPoint(
      DateTime.now().subtract(Duration(days: 6 - i)),
      [168.0, 0.0, 171.0, 0.0, 176.0, 158.0, 150.0][i],
    ),
  );
}
