import 'dart:typed_data';

import '../models/app_notification.dart';
import '../models/body_metrics.dart';
import '../models/goal.dart';
import '../models/user_profile.dart';
import '../models/vr_device.dart';
import '../models/workout_session.dart';

/// Everything stored for one user. Implemented by Firestore
/// (FirebaseUserDataRepository) and in-memory (MockUserDataRepository).
///
/// All `watch*` streams emit the current value immediately and then on every
/// change. Writes resolve once the backend accepted them; with Firestore
/// offline persistence the UI updates instantly from the local cache anyway.
abstract class UserDataRepository {
  // ---- Profile ----
  Stream<UserProfile?> watchProfile(String uid);

  /// Creates profile + default goals if the user has no profile yet
  /// (e.g. the account was created on the headset).
  Future<void> ensureProfile(String uid,
      {required String email, String? displayName});

  /// Creates a brand new account's documents (profile + default goals).
  Future<void> createAccountData(UserProfile profile, List<Goal> goals);

  Future<void> saveProfile(UserProfile profile);

  // ---- Sessions ----
  Stream<List<WorkoutSession>> watchSessions(String uid);

  Future<SessionDetails?> fetchSessionDetails(String uid, String sessionId);

  /// Idempotent: writing the same session id twice overwrites, never duplicates.
  Future<void> saveSession(
    String uid,
    WorkoutSession session,
    SessionDetails details, {
    AppNotification? notification,
  });

  Future<void> deleteSession(String uid, String sessionId);

  // ---- Goals ----
  Stream<List<Goal>> watchGoals(String uid);
  Future<void> saveGoal(String uid, Goal goal);
  Future<void> deleteGoal(String uid, String goalId);

  // ---- Achievements (id -> earnedAt) ----
  Stream<Map<String, DateTime>> watchAchievements(String uid);
  Future<void> unlockAchievement(String uid, String id, DateTime earnedAt);

  // ---- Notifications ----
  Stream<List<AppNotification>> watchNotifications(String uid);

  /// Returns true if the notification was created, false if it already existed.
  Future<bool> createNotificationIfAbsent(String uid, AppNotification n);
  Future<void> markNotificationRead(String uid, String id);
  Future<void> markAllNotificationsRead(String uid, Iterable<String> ids);
  Future<void> deleteNotification(String uid, String id);

  // ---- Linked VR headsets ----
  Stream<List<VrDevice>> watchDevices(String uid);

  // ---- Weight log ----
  /// Newest first.
  Stream<List<WeightEntry>> watchWeights(String uid);
  Future<void> addWeight(String uid, WeightEntry entry);
  Future<void> deleteWeight(String uid, String entryId);

  // ---- Profile photo (small JPEG, stored with the account) ----
  /// Emits null when the user has no photo.
  Stream<Uint8List?> watchAvatarImage(String uid);
  Future<void> saveAvatarImage(String uid, Uint8List jpegBytes);
  Future<void> deleteAvatarImage(String uid);

  /// Generates a new document id for [addWeight].
  String newId();

  // ---- Demo tools ----
  /// Deletes sessions (+details), achievements and notifications.
  Future<void> clearActivity(String uid);
}
