import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../models/app_notification.dart';
import '../../models/body_metrics.dart';
import '../../models/goal.dart';
import '../../models/user_profile.dart';
import '../../models/vr_device.dart';
import '../../models/workout_session.dart';
import '../../services/session_generator.dart';
import '../user_data_repository.dart';

/// In-memory implementation backed by [SessionGenerator]. Behaves like the
/// Firestore repository (streams emit current value + changes) so screens and
/// providers can't tell the difference.
class MockUserDataRepository implements UserDataRepository {
  MockUserDataRepository({this.seedDemoUser = true, int seed = 42})
      : _generator = SessionGenerator(seed: seed);

  /// Pre-fills [MockAuthRepository.demoUid] with 8 weeks of generated rides.
  final bool seedDemoUser;
  final SessionGenerator _generator;
  final Map<String, _UserStore> _stores = {};
  final _changes = StreamController<String>.broadcast();

  _UserStore _store(String uid) => _stores.putIfAbsent(uid, () {
        final store = _UserStore();
        if (seedDemoUser && uid == 'mock_demo_user') _seed(uid, store);
        return store;
      });

  void _seed(String uid, _UserStore store) {
    final now = DateTime.now();
    store.profile = UserProfile(
      id: uid,
      firstName: 'Alex',
      lastName: 'Johnson',
      email: 'demo@exerscape.app',
      avatarInitials: 'AJ',
      createdAt: now.subtract(const Duration(days: 70)),
      heightCm: 178,
      weightGoal: WeightGoal(
        startKg: 84,
        targetKg: 76,
        startedAt: now.subtract(const Duration(days: 56)),
      ),
    );
    // 8 weeks of weigh-ins every ~3 days, slowly trending down.
    final rng = math.Random(7);
    for (var d = 57; d >= 1; d -= 3) {
      final kg = 84 - (56 - d) * 0.075 + (rng.nextDouble() - 0.5) * 0.8;
      final e = WeightEntry(
        id: 'w_$d',
        kg: (kg * 10).roundToDouble() / 10,
        recordedAt: DateTime(now.year, now.month, now.day - d, 7, 30),
      );
      store.weights[e.id] = e;
    }
    for (final g in Goal.defaults()) {
      store.goals[g.id] = g;
    }
    for (final s in _generator.history(now: now)) {
      store.sessions[s.summary.id] = s.summary;
      store.details[s.summary.id] = s.details;
    }
    store.devices['quest_demo'] = VrDevice(
      id: 'quest_demo',
      name: 'Meta Quest 2',
      appVersion: '0.1.0',
      lastSyncAt: now.subtract(const Duration(hours: 3)),
    );
    final latest = store.sessions.values.isEmpty
        ? null
        : (store.sessions.values.toList()
              ..sort((a, b) => b.dateTime.compareTo(a.dateTime)))
            .first;
    if (latest != null) {
      store.notifications['session_${latest.id}'] = AppNotification(
        id: 'session_${latest.id}',
        type: NotificationType.session,
        title: 'Ride synced from your headset',
        body:
            '${latest.routeName} • ${latest.distanceKm.toStringAsFixed(1)} km is now in your history.',
        read: false,
        createdAt: latest.endedAt,
        sessionId: latest.id,
      );
    }
  }

  Stream<T> _watch<T>(String uid, T Function(_UserStore s) read) =>
      Stream.multi((c) {
        c.add(read(_store(uid)));
        final sub = _changes.stream
            .where((changed) => changed == uid)
            .listen((_) => c.add(read(_store(uid))));
        c.onCancel = sub.cancel;
      });

  Future<void> _write(String uid, void Function(_UserStore s) fn) async {
    fn(_store(uid));
    _changes.add(uid);
  }

  // ---- Profile ----
  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _watch(uid, (s) => s.profile);

  @override
  Future<void> ensureProfile(String uid,
      {required String email, String? displayName}) async {
    if (_store(uid).profile != null) return;
    final parts = (displayName ?? email.split('@').first).split(' ');
    final first = parts.first;
    final last = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    await createAccountData(
      UserProfile(
          id: uid,
          firstName: first,
          lastName: last,
          email: email,
          avatarInitials: UserProfile.initialsFor(first, last)),
      Goal.defaults(),
    );
  }

  @override
  Future<void> createAccountData(UserProfile profile, List<Goal> goals) =>
      _write(profile.id, (s) {
        s.profile = profile;
        for (final g in goals) {
          s.goals[g.id] = g;
        }
      });

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _write(profile.id, (s) => s.profile = profile);

  // ---- Sessions ----
  @override
  Stream<List<WorkoutSession>> watchSessions(String uid) => _watch(
      uid,
      (s) => s.sessions.values.toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime)));

  @override
  Future<SessionDetails?> fetchSessionDetails(
          String uid, String sessionId) async =>
      _store(uid).details[sessionId];

  @override
  Future<void> saveSession(
          String uid, WorkoutSession session, SessionDetails details,
          {AppNotification? notification}) =>
      _write(uid, (s) {
        s.sessions[session.id] = session;
        s.details[session.id] = details;
        if (notification != null) {
          s.notifications.putIfAbsent(notification.id, () => notification);
        }
      });

  @override
  Future<void> deleteSession(String uid, String sessionId) => _write(uid, (s) {
        s.sessions.remove(sessionId);
        s.details.remove(sessionId);
      });

  // ---- Goals ----
  @override
  Stream<List<Goal>> watchGoals(String uid) =>
      _watch(uid, (s) => s.goals.values.toList());

  @override
  Future<void> saveGoal(String uid, Goal goal) =>
      _write(uid, (s) => s.goals[goal.id] = goal);

  @override
  Future<void> deleteGoal(String uid, String goalId) =>
      _write(uid, (s) => s.goals.remove(goalId));

  // ---- Achievements ----
  @override
  Stream<Map<String, DateTime>> watchAchievements(String uid) =>
      _watch(uid, (s) => Map.of(s.achievements));

  @override
  Future<void> unlockAchievement(String uid, String id, DateTime earnedAt) =>
      _write(uid, (s) => s.achievements.putIfAbsent(id, () => earnedAt));

  // ---- Notifications ----
  @override
  Stream<List<AppNotification>> watchNotifications(String uid) => _watch(
      uid,
      (s) => s.notifications.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<bool> createNotificationIfAbsent(String uid, AppNotification n) async {
    if (_store(uid).notifications.containsKey(n.id)) return false;
    await _write(uid, (s) => s.notifications[n.id] = n);
    return true;
  }

  @override
  Future<void> markNotificationRead(String uid, String id) => _write(uid, (s) {
        final n = s.notifications[id];
        if (n != null) s.notifications[id] = n.markRead();
      });

  @override
  Future<void> markAllNotificationsRead(String uid, Iterable<String> ids) =>
      _write(uid, (s) {
        for (final id in ids) {
          final n = s.notifications[id];
          if (n != null) s.notifications[id] = n.markRead();
        }
      });

  @override
  Future<void> deleteNotification(String uid, String id) =>
      _write(uid, (s) => s.notifications.remove(id));

  // ---- Devices ----
  @override
  Stream<List<VrDevice>> watchDevices(String uid) =>
      _watch(uid, (s) => s.devices.values.toList());

  // ---- Weight log ----
  @override
  Stream<List<WeightEntry>> watchWeights(String uid) => _watch(
      uid,
      (s) => s.weights.values.toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt)));

  @override
  Future<void> addWeight(String uid, WeightEntry entry) =>
      _write(uid, (s) => s.weights[entry.id] = entry);

  @override
  Future<void> deleteWeight(String uid, String entryId) =>
      _write(uid, (s) => s.weights.remove(entryId));

  int _idCounter = 0;
  @override
  String newId() =>
      'mock_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  // ---- Profile photo ----
  @override
  Stream<Uint8List?> watchAvatarImage(String uid) =>
      _watch(uid, (s) => s.avatarImage);

  @override
  Future<void> saveAvatarImage(String uid, Uint8List jpegBytes) =>
      _write(uid, (s) => s.avatarImage = jpegBytes);

  @override
  Future<void> deleteAvatarImage(String uid) =>
      _write(uid, (s) => s.avatarImage = null);

  // ---- Demo tools ----
  @override
  Future<void> clearActivity(String uid) => _write(uid, (s) {
        s.sessions.clear();
        s.details.clear();
        s.achievements.clear();
        s.notifications.clear();
      });
}

class _UserStore {
  UserProfile? profile;
  final Map<String, WorkoutSession> sessions = {};
  final Map<String, SessionDetails> details = {};
  final Map<String, Goal> goals = {};
  final Map<String, DateTime> achievements = {};
  final Map<String, AppNotification> notifications = {};
  final Map<String, VrDevice> devices = {};
  final Map<String, WeightEntry> weights = {};
  Uint8List? avatarImage;
}
