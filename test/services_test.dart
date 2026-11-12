import 'package:exerscape/models/analytics_data.dart';
import 'package:exerscape/models/body_metrics.dart';
import 'package:exerscape/models/goal.dart';
import 'package:exerscape/models/workout_session.dart';
import 'package:exerscape/services/achievement_service.dart';
import 'package:exerscape/services/analytics_service.dart';
import 'package:exerscape/services/session_generator.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutSession _session(
  String id,
  DateTime start, {
  double km = 10,
  int minutes = 30,
  RouteType type = RouteType.road,
  int high = 0,
}) {
  final sec = minutes * 60;
  return WorkoutSession(
    id: id,
    routeId: 'r',
    routeName: 'R',
    routeType: type,
    dateTime: start,
    endedAt: start.add(Duration(seconds: sec)),
    duration: Duration(seconds: sec),
    distanceKm: km,
    avgSpeedKmh: km / (sec / 3600),
    maxSpeedKmh: 40,
    avgHeartRate: 140,
    maxHeartRate: 170,
    avgCadenceRpm: 80,
    intensitySeconds: IntensitySeconds(low: sec - high, high: high),
    dominantIntensity: IntensityLevel.low,
  );
}

void main() {
  group('SessionGenerator', () {
    test('summary is consistent with its samples', () {
      final g = SessionGenerator(seed: 1).generate(
        start: DateTime(2026, 11, 2, 7),
        duration: const Duration(minutes: 40),
      );
      final s = g.summary;
      expect(s.duration.inSeconds, 2400);
      expect(s.intensitySeconds.total, 2400);
      expect(s.endedAt.difference(s.dateTime).inSeconds, 2400);
      // avg speed == distance / time
      expect(s.avgSpeedKmh, closeTo(s.distanceKm / (2400 / 3600), 0.1));
      expect(s.maxSpeedKmh, greaterThanOrEqualTo(s.avgSpeedKmh));
      expect(s.distanceKm, inInclusiveRange(5, 30));
      expect(s.avgHeartRate, isNotNull);
      expect(g.details.speed.length,
          lessThanOrEqualTo(SessionGenerator.chartPoints));
      expect(g.details.intensityTimeline.first.startPercent, 0);
      expect(g.details.intensityTimeline.last.endPercent, closeTo(1, 1e-9));
    });

    test('missing heart-rate strap produces null HR, not zero', () {
      final g = SessionGenerator(seed: 2)
          .generate(start: DateTime(2026, 11, 2), heartRateAvailable: false);
      expect(g.summary.avgHeartRate, isNull);
      expect(g.summary.hasHeartRate, isFalse);
      expect(g.details.heartRate, isEmpty);
      // No HR -> no ML classification (not silently guessed).
      expect(g.summary.intensitySeconds.total, 0);
      expect(g.details.intensityTimeline, isEmpty);
      expect(g.summary.distanceKm, greaterThan(0));
    });

    test('history is newest first and never in the future', () {
      final now = DateTime(2026, 11, 8, 12);
      final h = SessionGenerator(seed: 3).history(now: now, weeks: 4);
      expect(h, isNotEmpty);
      for (var i = 1; i < h.length; i++) {
        expect(
            h[i - 1].summary.dateTime.isAfter(h[i].summary.dateTime) ||
                h[i - 1].summary.dateTime == h[i].summary.dateTime,
            isTrue);
      }
      expect(h.every((g) => g.summary.endedAt.isBefore(now)), isTrue);
    });
  });

  group('Serialization', () {
    test('WorkoutSession round-trips through the Firestore map', () {
      final s = SessionGenerator(seed: 4)
          .generate(start: DateTime(2026, 11, 1, 6, 30))
          .summary;
      final back = WorkoutSession.fromMap(s.id, s.toMap(schemaVersion: 1));
      expect(back.distanceKm, s.distanceKm);
      expect(back.routeType, s.routeType);
      expect(back.intensitySeconds.total, s.intensitySeconds.total);
      expect(back.dominantIntensity, s.dominantIntensity);
      expect(back.avgHeartRate, s.avgHeartRate);
      expect(back.dateTime, s.dateTime);
    });

    test('SessionDetails round-trips through the parallel-array format', () {
      final d = SessionGenerator(seed: 5)
          .generate(start: DateTime(2026, 11, 1))
          .details;
      final back = SessionDetails.fromMap(d.toMap());
      expect(back.speed.length, d.speed.length);
      expect(back.heartRate.length, d.heartRate.length);
      expect(back.intensityTimeline.length, d.intensityTimeline.length);
      expect(
          back.intensityTimeline.first.level, d.intensityTimeline.first.level);
    });
  });

  group('AnalyticsService', () {
    const a = AnalyticsService();
    final now = DateTime(2026, 11, 8, 18); // Sunday

    test('weekly stats bucket rides by weekday', () {
      final w = a.weekly([
        _session('a', DateTime(2026, 11, 2, 7), km: 12), // Mon
        _session('b', DateTime(2026, 11, 6, 7), km: 8), // Fri
        _session('c', DateTime(2026, 10, 30, 7), km: 50), // previous week
      ], now);
      expect(w.distanceKm, 20);
      expect(w.sessions, 2);
      expect(w.dailyDistanceKm[0], 12);
      expect(w.dailyDistanceKm[4], 8);
      expect(w.activeDays, [true, false, false, false, true, false, false]);
    });

    test('goal progress only counts the current period', () {
      final goals = a.goalProgress(
        [
          const Goal(
              id: 'w',
              type: GoalType.distance,
              period: GoalPeriod.weekly,
              target: 30),
          const Goal(
              id: 'm',
              type: GoalType.rides,
              period: GoalPeriod.monthly,
              target: 3),
        ],
        [
          _session('a', DateTime(2026, 11, 3, 7), km: 20),
          _session('b', DateTime(2026, 11, 1, 7), km: 15), // Sunday prev week
          _session('c', DateTime(2026, 10, 31, 7), km: 5), // previous month
        ],
        now,
      );
      expect(goals.firstWhere((g) => g.id == 'w').current, 20);
      expect(goals.firstWhere((g) => g.id == 'm').current, 2);
    });

    test('summary computes change vs previous period', () {
      final s = a.summary([
        _session('a', DateTime(2026, 11, 7, 7), km: 30),
        _session('b', DateTime(2026, 10, 30, 7), km: 20),
      ], AnalyticsRange.week, now);
      expect(s.totalDistanceKm, 30);
      expect(s.distanceChangePercent, closeTo(50, 0.01));
      expect(s.distanceTrend.length, 7);
      expect(s.avgSpeedTrend.length, 1); // only buckets with rides
      expect(s.sessionCount, 1);
    });

    test('summary with no data has null change and empty trends', () {
      final s = a.summary(const [], AnalyticsRange.year, now);
      expect(s.distanceChangePercent, isNull);
      expect(s.distanceTrend.length, 12);
      expect(s.avgSpeedTrend, isEmpty);
    });
  });

  group('AchievementService', () {
    const svc = AchievementService();

    test('unlocks with the date of the qualifying ride', () {
      final rides = [
        _session('1', DateTime(2026, 10, 5, 6), type: RouteType.mountain),
        _session('2', DateTime(2026, 10, 12, 6), type: RouteType.forest),
        _session('3', DateTime(2026, 10, 19, 18),
            type: RouteType.city, minutes: 65),
        _session('4', DateTime(2026, 10, 26, 18),
            type: RouteType.road, high: 700),
      ];
      final earned = svc.evaluate(rides);
      expect(earned['first_ride'], rides[0].endedAt);
      expect(earned['endurance'], rides[2].endedAt);
      expect(earned['red_zone'], rides[3].endedAt);
      expect(earned['explorer'], rides[3].endedAt);
      expect(earned['consistency_king'], rides[3].endedAt);
      expect(earned.containsKey('century_rider'), isFalse);
    });
  });

  group('Body metrics', () {
    test('BMI value and WHO category', () {
      final b = Bmi.calculate(weightKg: 70, heightCm: 175)!;
      expect(b.value, closeTo(22.86, 0.01));
      expect(b.category, BmiCategory.normal);
      expect(Bmi.calculate(weightKg: 95, heightCm: 175)!.category,
          BmiCategory.obese);
      expect(Bmi.calculate(weightKg: 50, heightCm: 180)!.category,
          BmiCategory.underweight);
      expect(BmiCategory.of(25), BmiCategory.overweight);
      expect(BmiCategory.of(24.99), BmiCategory.normal);
    });

    test('BMI is null for missing or impossible input', () {
      expect(Bmi.calculate(weightKg: 70, heightCm: null), isNull);
      expect(Bmi.calculate(weightKg: 5, heightCm: 175), isNull);
      expect(Bmi.calculate(weightKg: 70, heightCm: 900), isNull);
    });

    test('healthy weight range', () {
      final r = Bmi.healthyWeightRange(180);
      expect(r.min, closeTo(59.9, 0.1));
      expect(r.max, closeTo(80.7, 0.1));
    });

    test('weight goal progress for loss and gain', () {
      final loss = WeightGoal(
          startKg: 84, targetKg: 76, startedAt: DateTime(2026, 10, 1));
      expect(loss.isLoss, isTrue);
      expect(loss.progress(80), closeTo(0.5, 1e-9));
      expect(loss.progress(86), 0); // went the wrong way
      expect(loss.isAchieved(75.9), isTrue);
      expect(loss.remaining(79), closeTo(3, 1e-9));

      final gain = WeightGoal(
          startKg: 60, targetKg: 65, startedAt: DateTime(2026, 10, 1));
      expect(gain.isLoss, isFalse);
      expect(gain.progress(62.5), closeTo(0.5, 1e-9));
      expect(gain.isAchieved(65), isTrue);
    });

    test('weight goal survives the profile round-trip', () {
      final g = WeightGoal(
          startKg: 84, targetKg: 76, startedAt: DateTime(2026, 10, 1));
      final back = WeightGoal.fromMap(g.toMap())!;
      expect(back.targetKg, 76);
      expect(WeightGoal.fromMap(null), isNull);
    });

    test('unit conversions', () {
      expect(BodyUnits.kgToLb(100), closeTo(220.46, 0.01));
      expect(BodyUnits.lbToKg(BodyUnits.kgToLb(72.3)), closeTo(72.3, 1e-9));
      final fi = BodyUnits.cmToFeetInches(180);
      expect(fi.feet, 5);
      expect(fi.inches, closeTo(10.87, 0.01));
      expect(BodyUnits.feetInchesToCm(5, 10), closeTo(177.8, 0.01));
    });
  });
}
