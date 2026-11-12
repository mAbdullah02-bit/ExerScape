import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/app_config.dart';
import '../../models/app_notification.dart';
import '../../models/body_metrics.dart';
import '../../models/goal.dart';
import '../../models/user_profile.dart';
import '../../models/vr_device.dart';
import '../../models/workout_session.dart';
import '../user_data_repository.dart';

/// Cloud Firestore implementation. Layout documented in docs/DATA_CONTRACT.md.
class FirebaseUserDataRepository implements UserDataRepository {
  FirebaseUserDataRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const int _notificationLimit = 50;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _sessions(String uid) =>
      _user(uid).collection('sessions');
  CollectionReference<Map<String, dynamic>> _goals(String uid) =>
      _user(uid).collection('goals');
  CollectionReference<Map<String, dynamic>> _achievements(String uid) =>
      _user(uid).collection('achievements');
  CollectionReference<Map<String, dynamic>> _notifications(String uid) =>
      _user(uid).collection('notifications');
  CollectionReference<Map<String, dynamic>> _devices(String uid) =>
      _user(uid).collection('devices');
  CollectionReference<Map<String, dynamic>> _weights(String uid) =>
      _user(uid).collection('weights');
  DocumentReference<Map<String, dynamic>> _avatar(String uid) =>
      _user(uid).collection('media').doc('avatar');
  DocumentReference<Map<String, dynamic>> _details(String uid, String id) =>
      _sessions(uid).doc(id).collection('details').doc('series');

  // ---------------------------------------------------------------------------
  // Timestamp <-> DateTime. Models only know DateTime; Firestore accepts
  // DateTime on write and returns Timestamp on read.
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _read(Map<String, dynamic> data) =>
      data.map((k, v) => MapEntry(k, _convert(v)));

  static dynamic _convert(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is Map<String, dynamic>) return _read(v);
    if (v is List) return v.map(_convert).toList();
    return v;
  }

  // ---- Profile ---------------------------------------------------------------

  @override
  Stream<UserProfile?> watchProfile(String uid) => _user(uid)
      .snapshots()
      .map((s) => s.exists ? UserProfile.fromMap(uid, _read(s.data()!)) : null);

  @override
  Future<void> ensureProfile(String uid,
      {required String email, String? displayName}) async {
    final snap = await _user(uid).get();
    if (snap.exists) return;
    final parts = (displayName ?? email.split('@').first).trim().split(' ');
    final first = parts.first;
    final last = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    await createAccountData(
      UserProfile(
        id: uid,
        firstName: first,
        lastName: last,
        email: email,
        avatarInitials: UserProfile.initialsFor(first, last),
      ),
      Goal.defaults(),
    );
  }

  @override
  Future<void> createAccountData(UserProfile profile, List<Goal> goals) {
    final batch = _db.batch();
    batch.set(_user(profile.id), {
      ...profile.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    for (final g in goals) {
      batch.set(_goals(profile.id).doc(g.id), {
        ...g.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  @override
  Future<void> saveProfile(UserProfile profile) => _user(profile.id).set({
        ...profile.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  // ---- Sessions --------------------------------------------------------------

  @override
  Stream<List<WorkoutSession>> watchSessions(String uid) => _sessions(uid)
      .orderBy('startedAt', descending: true)
      .snapshots()
      .map((q) => q.docs
          .map((d) => WorkoutSession.fromMap(d.id, _read(d.data())))
          .toList());

  @override
  Future<SessionDetails?> fetchSessionDetails(
      String uid, String sessionId) async {
    final snap = await _details(uid, sessionId).get();
    if (!snap.exists) return null;
    return SessionDetails.fromMap(_read(snap.data()!));
  }

  @override
  Future<void> saveSession(
    String uid,
    WorkoutSession session,
    SessionDetails details, {
    AppNotification? notification,
  }) {
    final batch = _db.batch();
    batch.set(_sessions(uid).doc(session.id), {
      ...session.toMap(schemaVersion: AppConfig.sessionSchemaVersion),
      'syncedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_details(uid, session.id), details.toMap());
    if (notification != null) {
      batch.set(_notifications(uid).doc(notification.id), notification.toMap());
    }
    return batch.commit();
  }

  @override
  Future<void> deleteSession(String uid, String sessionId) async {
    final ref = _sessions(uid).doc(sessionId);
    final batch = _db.batch();
    for (final sub in ['details', 'telemetry']) {
      final docs = await ref.collection(sub).get();
      for (final d in docs.docs) {
        batch.delete(d.reference);
      }
    }
    batch.delete(ref);
    await batch.commit();
  }

  // ---- Goals -----------------------------------------------------------------

  @override
  Stream<List<Goal>> watchGoals(String uid) => _goals(uid).snapshots().map(
      (q) => q.docs.map((d) => Goal.fromMap(d.id, _read(d.data()))).toList());

  @override
  Future<void> saveGoal(String uid, Goal goal) => _goals(uid).doc(goal.id).set({
        ...goal.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> deleteGoal(String uid, String goalId) =>
      _goals(uid).doc(goalId).delete();

  // ---- Achievements ----------------------------------------------------------

  @override
  Stream<Map<String, DateTime>> watchAchievements(String uid) =>
      _achievements(uid).snapshots().map((q) => {
            for (final d in q.docs)
              d.id: (d.data()['earnedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
          });

  @override
  Future<void> unlockAchievement(String uid, String id, DateTime earnedAt) =>
      _achievements(uid).doc(id).set({'earnedAt': earnedAt});

  // ---- Notifications ---------------------------------------------------------

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      _notifications(uid)
          .orderBy('createdAt', descending: true)
          .limit(_notificationLimit)
          .snapshots()
          .map((q) => q.docs
              .map((d) => AppNotification.fromMap(d.id, _read(d.data())))
              .toList());

  @override
  Future<bool> createNotificationIfAbsent(String uid, AppNotification n) async {
    final ref = _notifications(uid).doc(n.id);
    final existing = await ref.get();
    if (existing.exists) return false;
    await ref.set(n.toMap());
    return true;
  }

  @override
  Future<void> markNotificationRead(String uid, String id) =>
      _notifications(uid).doc(id).update({'read': true});

  @override
  Future<void> markAllNotificationsRead(String uid, Iterable<String> ids) {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_notifications(uid).doc(id), {'read': true});
    }
    return batch.commit();
  }

  @override
  Future<void> deleteNotification(String uid, String id) =>
      _notifications(uid).doc(id).delete();

  // ---- Devices ---------------------------------------------------------------

  @override
  Stream<List<VrDevice>> watchDevices(String uid) =>
      _devices(uid).snapshots().map((q) =>
          q.docs.map((d) => VrDevice.fromMap(d.id, _read(d.data()))).toList()
            ..sort((a, b) => (b.lastSyncAt ?? DateTime(0))
                .compareTo(a.lastSyncAt ?? DateTime(0))));

  // ---- Weight log ------------------------------------------------------------

  static const int _weightLimit = 400;

  @override
  Stream<List<WeightEntry>> watchWeights(String uid) => _weights(uid)
      .orderBy('recordedAt', descending: true)
      .limit(_weightLimit)
      .snapshots()
      .map((q) => q.docs
          .map((d) => WeightEntry.fromMap(d.id, _read(d.data())))
          .toList());

  @override
  Future<void> addWeight(String uid, WeightEntry entry) =>
      _weights(uid).doc(entry.id).set(entry.toMap());

  @override
  Future<void> deleteWeight(String uid, String entryId) =>
      _weights(uid).doc(entryId).delete();

  @override
  String newId() => _db.collection('_').doc().id;

  // ---- Profile photo ---------------------------------------------------------
  // Stored as a Firestore Blob (Cloud Storage needs the Blaze plan for new
  // projects). Images are resized to ~384 px JPEG before upload (< 300 KB).

  @override
  Stream<Uint8List?> watchAvatarImage(String uid) =>
      _avatar(uid).snapshots().map((s) {
        final blob = s.data()?['image'];
        return blob is Blob ? blob.bytes : null;
      });

  @override
  Future<void> saveAvatarImage(String uid, Uint8List jpegBytes) =>
      _avatar(uid).set({
        'image': Blob(jpegBytes),
        'contentType': 'image/jpeg',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> deleteAvatarImage(String uid) => _avatar(uid).delete();

  // ---- Demo tools ------------------------------------------------------------

  @override
  Future<void> clearActivity(String uid) async {
    final refs = <DocumentReference>[];
    final sessions = await _sessions(uid).get();
    for (final s in sessions.docs) {
      for (final sub in ['details', 'telemetry']) {
        final docs = await s.reference.collection(sub).get();
        refs.addAll(docs.docs.map((d) => d.reference));
      }
      refs.add(s.reference);
    }
    for (final col in [_achievements(uid), _notifications(uid)]) {
      final docs = await col.get();
      refs.addAll(docs.docs.map((d) => d.reference));
    }
    // Firestore batches are limited to 500 operations.
    for (var i = 0; i < refs.length; i += 400) {
      final batch = _db.batch();
      for (final r in refs.skip(i).take(400)) {
        batch.delete(r);
      }
      await batch.commit();
    }
  }
}
