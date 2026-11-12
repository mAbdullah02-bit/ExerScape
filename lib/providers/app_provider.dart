import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../models/analytics_data.dart';
import '../models/app_notification.dart';
import '../models/body_metrics.dart';
import '../models/goal.dart';
import '../models/user_profile.dart';
import '../models/vr_device.dart';
import '../models/workout_session.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_data_repository.dart';
import '../services/achievement_service.dart';
import '../services/analytics_service.dart';
import '../services/session_generator.dart';

/// Central app-level state for the signed-in user.
///
/// Subscribes to the user's Firestore (or mock) streams, derives every
/// statistic through [AnalyticsService], and raises goal / achievement events.
class AppProvider extends ChangeNotifier {
  AppProvider(
    this._repo, {
    DateTime Function()? clock,
    AnalyticsService analytics = const AnalyticsService(),
    AchievementService achievements = const AchievementService(),
  })  : _clock = clock ?? DateTime.now,
        _analyticsService = analytics,
        _achievementService = achievements;

  final UserDataRepository _repo;
  final DateTime Function() _clock;
  final AnalyticsService _analyticsService;
  final AchievementService _achievementService;
  final List<StreamSubscription<dynamic>> _subs = [];

  /// Unlocks newer than this raise a notification; older ones (e.g. from
  /// imported history) are recorded silently.
  static const Duration _notifyWindow = Duration(days: 2);

  AuthUser? _authUser;
  String? get uid => _authUser?.uid;

  // --- Raw state from the backend ---
  UserProfile? _profile;
  List<WorkoutSession> _sessions = const [];
  List<Goal> _goalDocs = const [];
  Map<String, DateTime> _achievementRecords = const {};
  List<AppNotification> _notifications = const [];
  List<VrDevice> _devices = const [];
  List<WeightEntry> _weights = const [];
  Uint8List? _avatarImage;
  bool _weightsLoaded = false;
  bool _profileLoaded = false;
  bool _sessionsLoaded = false;
  bool _goalsLoaded = false;
  bool _achievementsLoaded = false;
  bool _notificationsLoaded = false;

  // --- Derived state ---
  LifetimeStats _lifetime = LifetimeStats.zero;
  WeeklyStats? _weekly;
  List<Goal> _goals = const [];
  List<Achievement> _achievements = AchievementService.catalog;
  AnalyticsSummary? _analytics;

  final Map<String, Future<SessionDetails?>> _detailsCache = {};
  final Set<String> _pendingEventIds = {};
  Set<String>? _knownNotificationIds;
  final _incoming = StreamController<AppNotification>.broadcast();

  String? _lastError;
  String? get lastError => _lastError;

  // ===================== Binding =====================

  /// Called by ChangeNotifierProxyProvider whenever auth changes.
  void bindUser(AuthUser? user) {
    if (user?.uid == _authUser?.uid) return;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _reset();
    _authUser = user;
    if (user != null) _subscribe(user);
    // bindUser runs during a provider update (build phase): notify later.
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  bool _disposed = false;

  void _reset() {
    _profile = null;
    _sessions = const [];
    _goalDocs = const [];
    _achievementRecords = const {};
    _notifications = const [];
    _devices = const [];
    _weights = const [];
    _avatarImage = null;
    _weightsLoaded = false;
    _profileLoaded = _sessionsLoaded = _goalsLoaded = false;
    _achievementsLoaded = _notificationsLoaded = false;
    _detailsCache.clear();
    _pendingEventIds.clear();
    _knownNotificationIds = null;
    _lastError = null;
    _recompute();
  }

  void _subscribe(AuthUser user) {
    final id = user.uid;
    _subs.addAll([
      _repo.watchProfile(id).listen((p) {
        _profile = p;
        _profileLoaded = true;
        _changed();
      }, onError: _onStreamError),
      _repo.watchSessions(id).listen((s) {
        _sessions = s;
        _sessionsLoaded = true;
        _changed();
      }, onError: _onStreamError),
      _repo.watchGoals(id).listen((g) {
        _goalDocs = g;
        _goalsLoaded = true;
        _changed();
      }, onError: _onStreamError),
      _repo.watchAchievements(id).listen((a) {
        _achievementRecords = a;
        _achievementsLoaded = true;
        _changed();
      }, onError: _onStreamError),
      _repo
          .watchNotifications(id)
          .listen(_onNotifications, onError: _onStreamError),
      _repo.watchDevices(id).listen((d) {
        _devices = d;
        notifyListeners();
      }, onError: _onStreamError),
      _repo.watchWeights(id).listen((w) {
        _weights = w;
        _weightsLoaded = true;
        _changed();
      }, onError: _onStreamError),
      _repo.watchAvatarImage(id).listen((img) {
        _avatarImage = img;
        notifyListeners();
      }, onError: _onStreamError),
    ]);
    _run(_repo.ensureProfile(id,
        email: user.email, displayName: user.displayName));
  }

  void _onNotifications(List<AppNotification> list) {
    final known = _knownNotificationIds;
    if (known != null) {
      final now = _clock();
      for (final n in list) {
        if (!known.contains(n.id) &&
            !n.read &&
            now.difference(n.createdAt).inMinutes < 10) {
          _incoming.add(n);
        }
      }
    }
    _knownNotificationIds = list.map((n) => n.id).toSet();
    _notifications = list;
    _notificationsLoaded = true;
    _changed();
  }

  void _onStreamError(Object e) {
    _lastError = e.toString();
    debugPrint('ExerScape stream error: $e');
    notifyListeners();
  }

  void _changed() {
    _recompute();
    _evaluateEvents();
    notifyListeners();
  }

  void _recompute() {
    final now = _clock();
    _lifetime = _analyticsService.lifetime(_sessions);
    _weekly = _analyticsService.weekly(_sessions, now);
    _goals = _analyticsService.goalProgress(_goalDocs, _sessions, now);
    _achievements = _achievementService.merge(_achievementRecords);
    _analytics = _analyticsService.summary(
        _sessions, AnalyticsRange.fromLabel(_analyticsRange), now);
  }

  /// Persists newly earned achievements and goal-completion notifications.
  /// Ids are deterministic, so re-running this never creates duplicates.
  void _evaluateEvents() {
    final id = uid;
    if (id == null ||
        !_sessionsLoaded ||
        !_goalsLoaded ||
        !_achievementsLoaded ||
        !_notificationsLoaded) {
      return;
    }
    final now = _clock();

    final earned = _achievementService.evaluate(_sessions);
    earned.forEach((achievementId, at) {
      if (_achievementRecords.containsKey(achievementId)) return;
      if (!_pendingEventIds.add('ach_$achievementId')) return;
      _run(_repo.unlockAchievement(id, achievementId, at));
      final def = AchievementService.byId(achievementId);
      if (def != null && now.difference(at) < _notifyWindow) {
        _run(_repo.createNotificationIfAbsent(
          id,
          AppNotification(
            id: 'achievement_$achievementId',
            type: NotificationType.achievement,
            title: 'Achievement unlocked: ${def.title}',
            body: def.description,
            read: false,
            createdAt: now,
          ),
        ));
      }
    });

    final existing = _notifications.map((n) => n.id).toSet();
    for (final g in _goals.where((g) => g.isAchieved)) {
      final nid = 'goal_${g.id}_${AnalyticsService.periodKey(g.period, now)}';
      if (existing.contains(nid) || !_pendingEventIds.add(nid)) continue;
      _run(_repo.createNotificationIfAbsent(
        id,
        AppNotification(
          id: nid,
          type: NotificationType.goal,
          title: 'Goal reached: ${g.label}',
          body:
              'You hit ${g.targetFormatted}. ${g.period.currentLabel} is a win!',
          read: false,
          createdAt: now,
        ),
      ));
    }

    // Weight goal reached (one notification per goal, keyed by its start).
    final wg = weightGoal;
    final current = latestWeight;
    if (_weightsLoaded &&
        _profileLoaded &&
        wg != null &&
        current != null &&
        wg.isAchieved(current.kg)) {
      final nid = 'weightgoal_${wg.startedAt.millisecondsSinceEpoch}';
      if (!existing.contains(nid) && _pendingEventIds.add(nid)) {
        _run(_repo.createNotificationIfAbsent(
          id,
          AppNotification(
            id: nid,
            type: NotificationType.goal,
            title: 'Weight goal reached!',
            body: 'You reached your target of ${formatWeight(wg.targetKg)}.',
            read: false,
            createdAt: now,
          ),
        ));
      }
    }
  }

  /// Awaits a backend write. Offline Firestore writes are queued locally and
  /// may not resolve until reconnect, so a timeout is treated as "queued".
  Future<void> _run(Future<dynamic> f) async {
    try {
      await f.timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // Queued offline; Firestore will sync it when the connection returns.
    } catch (e) {
      _lastError = e.toString();
      debugPrint('ExerScape write failed: $e');
    }
  }

  /// Emits notifications that arrive while the app is open (for banners).
  Stream<AppNotification> get incomingNotifications => _incoming.stream;

  // ===================== Loading =====================

  bool get isLoading => uid != null && (!_profileLoaded || !_sessionsLoaded);

  // ===================== User =====================

  UserProfile get user =>
      _profile ?? UserProfile.placeholder(uid ?? '', _authUser?.email ?? '');

  LifetimeStats get lifetime => _lifetime;

  // ===================== Sessions =====================

  List<WorkoutSession> get allSessions => _sessions;
  List<WorkoutSession> get recentSessions => _sessions.take(4).toList();
  WorkoutSession? get latestSession =>
      _sessions.isEmpty ? null : _sessions.first;
  bool get hasSessions => _sessions.isNotEmpty;

  WorkoutSession? sessionById(String id) {
    for (final s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<SessionDetails?> loadSessionDetails(String sessionId) {
    final id = uid;
    if (id == null) return Future.value(null);
    return _detailsCache.putIfAbsent(sessionId, () {
      return _repo.fetchSessionDetails(id, sessionId).catchError((Object e) {
        _detailsCache.remove(sessionId);
        throw e;
      });
    });
  }

  Future<void> deleteSession(String sessionId) async {
    final id = uid;
    if (id == null) return;
    _detailsCache.remove(sessionId);
    await _run(_repo.deleteSession(id, sessionId));
  }

  // ===================== Weekly / Goals =====================

  WeeklyStats get weekly =>
      _weekly ?? _analyticsService.weekly(const [], _clock());

  /// All goals with progress for their current period.
  List<Goal> get goals => _goals;
  List<Goal> get weeklyGoals =>
      _goals.where((g) => g.period == GoalPeriod.weekly).toList();
  List<Goal> get monthlyGoals =>
      _goals.where((g) => g.period == GoalPeriod.monthly).toList();

  /// The goal shown in the Home hero card.
  Goal? get primaryGoal {
    for (final g in _goals) {
      if (g.type == GoalType.distance && g.period == GoalPeriod.weekly) {
        return g;
      }
    }
    return _goals.isEmpty ? null : _goals.first;
  }

  bool hasGoal(GoalType type, GoalPeriod period) =>
      _goalDocs.any((g) => g.id == Goal.idFor(type, period));

  Future<void> saveGoal(GoalType type, GoalPeriod period, double target) async {
    final id = uid;
    if (id == null) return;
    await _run(_repo.saveGoal(
        id,
        Goal(
            id: Goal.idFor(type, period),
            type: type,
            period: period,
            target: target)));
  }

  Future<void> updateGoalTarget(String goalId, double newTarget) async {
    final id = uid;
    if (id == null) return;
    final goal = _goalDocs.where((g) => g.id == goalId).firstOrNull;
    if (goal == null) return;
    await _run(_repo.saveGoal(id, goal.copyWith(target: newTarget)));
  }

  Future<void> deleteGoal(String goalId) async {
    final id = uid;
    if (id == null) return;
    await _run(_repo.deleteGoal(id, goalId));
  }

  /// Mon..Sun ride flags for the current week.
  List<bool> get weeklyConsistency => weekly.activeDays;

  // ===================== Achievements =====================

  List<Achievement> get achievements => _achievements;
  List<Achievement> get milestones =>
      _achievements.where((a) => a.isEarned).toList()
        ..sort((a, b) => b.earnedOn!.compareTo(a.earnedOn!));

  // ===================== Notifications =====================

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.read).length;

  Future<void> markNotificationRead(String notificationId) async {
    final id = uid;
    if (id == null) return;
    await _run(_repo.markNotificationRead(id, notificationId));
  }

  Future<void> markAllNotificationsRead() async {
    final id = uid;
    final unread = _notifications.where((n) => !n.read).map((n) => n.id);
    if (id == null || unread.isEmpty) return;
    await _run(_repo.markAllNotificationsRead(id, unread.toList()));
  }

  Future<void> deleteNotification(String notificationId) async {
    final id = uid;
    if (id == null) return;
    await _run(_repo.deleteNotification(id, notificationId));
  }

  // ===================== VR devices =====================

  List<VrDevice> get devices => _devices;
  VrDevice? get primaryDevice => _devices.isEmpty ? null : _devices.first;

  // ===================== Analytics =====================

  AnalyticsSummary get analytics =>
      _analytics ??
      _analyticsService.summary(const [], AnalyticsRange.week, _clock());
  String _analyticsRange = AnalyticsRange.week.label;
  String get analyticsRange => _analyticsRange;

  void setAnalyticsRange(String range) {
    if (_analyticsRange == range) return;
    _analyticsRange = range;
    _analytics = _analyticsService.summary(
        _sessions, AnalyticsRange.fromLabel(range), _clock());
    notifyListeners();
  }

  // ===================== History filters =====================

  String _historyFilter = 'All'; // All, Week, Month, Year
  String get historyFilter => _historyFilter;
  bool _showHighIntensityOnly = false;
  bool get showHighIntensityOnly => _showHighIntensityOnly;
  DateTimeRange? _customRange;
  DateTimeRange? get customRange => _customRange;

  List<WorkoutSession> get filteredSessions {
    var list = _sessions;
    if (_showHighIntensityOnly) {
      list = list
          .where((s) => s.dominantIntensity == IntensityLevel.high)
          .toList();
    }
    final range = _customRange;
    if (range != null) {
      final end = range.end.add(const Duration(days: 1));
      return list
          .where((s) =>
              !s.dateTime.isBefore(range.start) && s.dateTime.isBefore(end))
          .toList();
    }
    if (_historyFilter != 'All') {
      final now = _clock();
      final days = switch (_historyFilter) {
        'Week' => 7,
        'Month' => 30,
        'Year' => 365,
        _ => 100000,
      };
      list =
          list.where((s) => now.difference(s.dateTime).inDays < days).toList();
    }
    return list;
  }

  void setHistoryFilter(String filter) {
    if (_historyFilter != filter || _customRange != null) {
      _historyFilter = filter;
      _customRange = null;
      notifyListeners();
    }
  }

  void setCustomRange(DateTimeRange? range) {
    _customRange = range;
    notifyListeners();
  }

  void toggleHighIntensityFilter() {
    _showHighIntensityOnly = !_showHighIntensityOnly;
    notifyListeners();
  }

  // ===================== Settings (persisted in profile) =====================

  String get selectedUnit => user.unit.label; // Metric / Imperial
  bool get pushNotifications => user.alertsEnabled;

  bool get usesImperialUnits => user.unit == UnitSystem.imperial;
  String get distanceUnit => usesImperialUnits ? 'mi' : 'km';
  String get speedUnit => usesImperialUnits ? 'mph' : 'km/h';
  double distanceValue(double km) => usesImperialUnits ? km * 0.621371 : km;
  double speedValue(double kmh) => usesImperialUnits ? kmh * 0.621371 : kmh;
  String formatDistance(double km, {int decimals = 1}) =>
      '${distanceValue(km).toStringAsFixed(decimals)} $distanceUnit';
  String formatSpeed(double kmh, {int decimals = 1}) =>
      '${speedValue(kmh).toStringAsFixed(decimals)} $speedUnit';

  void _updateProfile(UserProfile updated) {
    _profile = updated;
    notifyListeners(); // optimistic
    _run(_repo.saveProfile(updated));
  }

  void togglePushNotifications() =>
      _updateProfile(user.copyWith(alertsEnabled: !user.alertsEnabled));

  void setUnit(String unit) {
    final next = unit == UnitSystem.imperial.label
        ? UnitSystem.imperial
        : UnitSystem.metric;
    if (next != user.unit) _updateProfile(user.copyWith(unit: next));
  }

  int get avatarStyle => user.avatarStyle;

  void updateAvatar({required String initials, required int style}) {
    final cleaned = initials.trim().toUpperCase();
    if (cleaned.isEmpty) return;
    _updateProfile(user.copyWith(
      avatarInitials: cleaned.length > 2 ? cleaned.substring(0, 2) : cleaned,
      avatarStyle: style,
    ));
  }

  void updateName({required String firstName, required String lastName}) {
    final first = firstName.trim();
    if (first.isEmpty) return;
    _updateProfile(user.copyWith(firstName: first, lastName: lastName.trim()));
  }

  // ===================== Body: weight, height, BMI =====================

  /// Newest first.
  List<WeightEntry> get weights => _weights;
  WeightEntry? get latestWeight => _weights.isEmpty ? null : _weights.first;
  double? get heightCm => user.heightCm;

  Bmi? get bmi => Bmi.calculate(weightKg: latestWeight?.kg, heightCm: heightCm);

  /// Change from the oldest entry within [window] to the latest (kg).
  double? weightChange({Duration window = const Duration(days: 30)}) {
    final latest = latestWeight;
    if (latest == null || _weights.length < 2) return null;
    final from = latest.recordedAt.subtract(window);
    final older = _weights.lastWhere(
      (w) => !w.recordedAt.isBefore(from),
      orElse: () => _weights.last,
    );
    if (older.id == latest.id) return null;
    return latest.kg - older.kg;
  }

  String get weightUnit => usesImperialUnits ? 'lb' : 'kg';
  double weightValue(double kg) =>
      usesImperialUnits ? BodyUnits.kgToLb(kg) : kg;
  double weightToKg(double value) =>
      usesImperialUnits ? BodyUnits.lbToKg(value) : value;
  String formatWeight(double kg, {int decimals = 1}) =>
      '${weightValue(kg).toStringAsFixed(decimals)} $weightUnit';

  String formatHeight(double cm) {
    if (!usesImperialUnits) return '${cm.round()} cm';
    final fi = BodyUnits.cmToFeetInches(cm);
    return "${fi.feet}' ${fi.inches.round()}\"";
  }

  Future<void> logWeight(double kg, {DateTime? at}) async {
    final id = uid;
    if (id == null) return;
    final now = _clock();
    final when = at ?? now;
    final entry = WeightEntry(
      id: _repo.newId(),
      kg: (kg * 10).roundToDouble() / 10,
      // A past date picked in the calendar keeps the current time of day.
      recordedAt:
          DateTime(when.year, when.month, when.day, now.hour, now.minute),
    );
    await _run(_repo.addWeight(id, entry));
  }

  Future<void> deleteWeight(String entryId) async {
    final id = uid;
    if (id == null) return;
    await _run(_repo.deleteWeight(id, entryId));
  }

  void setHeight(double cm) => _updateProfile(user.copyWith(heightCm: cm));

  /// From the BMI calculator: saves height and logs the weight if it changed.
  Future<void> saveBodyMetrics(
      {required double heightCm, required double weightKg}) async {
    if (heightCm != user.heightCm) setHeight(heightCm);
    final latest = latestWeight;
    if (latest == null || (latest.kg - weightKg).abs() >= 0.05) {
      await logWeight(weightKg);
    }
  }

  WeightGoal? get weightGoal => user.weightGoal;

  /// 0..1, or null without a goal / weigh-in.
  double? get weightGoalProgress {
    final g = weightGoal, w = latestWeight;
    if (g == null || w == null) return null;
    return g.progress(w.kg);
  }

  /// [restart] begins a fresh goal from the current weight; otherwise editing
  /// the target keeps the original starting point and date.
  void setWeightGoal(double targetKg, {bool restart = false}) {
    final start = latestWeight?.kg;
    if (start == null) return;
    final existing = restart ? null : user.weightGoal;
    _updateProfile(user.copyWith(
      weightGoal: WeightGoal(
        startKg: existing?.startKg ?? start,
        targetKg: targetKg,
        startedAt: existing?.startedAt ?? _clock(),
      ),
    ));
  }

  void clearWeightGoal() =>
      _updateProfile(user.copyWith(clearWeightGoal: true));

  // ===================== Profile photo =====================

  Uint8List? get avatarImage => _avatarImage;

  Future<void> setAvatarImage(Uint8List jpegBytes) async {
    final id = uid;
    if (id == null) return;
    _avatarImage = jpegBytes; // optimistic
    notifyListeners();
    await _run(_repo.saveAvatarImage(id, jpegBytes));
  }

  Future<void> removeAvatarImage() async {
    final id = uid;
    if (id == null) return;
    _avatarImage = null;
    notifyListeners();
    await _run(_repo.deleteAvatarImage(id));
  }

  // ===================== Navigation =====================

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  void setTabIndex(int index) {
    if (_currentTabIndex != index) {
      _currentTabIndex = index;
      notifyListeners();
    }
  }

  // ===================== Demo tools =====================

  /// Writes ~8 weeks of generated rides (source: demo).
  Future<int> seedDemoHistory() async {
    final id = uid;
    if (id == null) return 0;
    final generated = SessionGenerator(seed: _clock().millisecondsSinceEpoch)
        .history(now: _clock());
    await Future.wait(generated
        .map((g) => _run(_repo.saveSession(id, g.summary, g.details))));
    return generated.length;
  }

  /// Simulates the Quest finishing a ride right now and uploading it.
  Future<WorkoutSession?> simulateVrSession() async {
    final id = uid;
    if (id == null) return null;
    final gen = SessionGenerator(seed: _clock().microsecondsSinceEpoch);
    final duration = Duration(minutes: 25 + _clock().second % 20);
    final g = gen.generate(
      start: _clock().subtract(duration),
      duration: duration,
      source: SessionSource.simulator,
      deviceName: 'Meta Quest 2 (simulated)',
    );
    final s = g.summary;
    await _run(_repo.saveSession(
      id,
      s,
      g.details,
      notification: AppNotification(
        id: 'session_${s.id}',
        type: NotificationType.session,
        title: 'Ride synced from your headset',
        body:
            '${s.routeName} • ${formatDistance(s.distanceKm)} in ${s.durationFormatted}',
        read: false,
        createdAt: _clock(),
        sessionId: s.id,
      ),
    ));
    return s;
  }

  Future<void> clearActivity() async {
    final id = uid;
    if (id == null) return;
    _detailsCache.clear();
    _pendingEventIds.clear();
    await _run(_repo.clearActivity(id));
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    _incoming.close();
    super.dispose();
  }
}
