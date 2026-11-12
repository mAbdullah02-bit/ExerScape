import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/goal.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_data_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Owns the signed-in user. GoRouter listens to this for redirects.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._data) {
    _sub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final AuthRepository _auth;
  final UserDataRepository _data;
  late final StreamSubscription<AuthUser?> _sub;

  AuthStatus _status = AuthStatus.unknown;
  AuthStatus get status => _status;

  AuthUser? _user;
  AuthUser? get user => _user;

  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// While registering, auth-state events are held back until the profile
  /// document exists, so the app never binds to a half-created account.
  bool _registering = false;

  void _onAuthChanged(AuthUser? u) {
    if (_registering) return;
    _setUser(u);
  }

  void _setUser(AuthUser? u) {
    _user = u;
    _status = u == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _auth.signIn(email: email, password: password);

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    _registering = true;
    try {
      final displayName = '${firstName.trim()} ${lastName.trim()}'.trim();
      final user = await _auth.register(
          email: email, password: password, displayName: displayName);
      await _data
          .createAccountData(
            UserProfile(
              id: user.uid,
              firstName: firstName.trim(),
              lastName: lastName.trim(),
              email: user.email,
              avatarInitials: UserProfile.initialsFor(firstName, lastName),
            ),
            Goal.defaults(),
          )
          // Offline: the write is queued locally; don't block the UI on it.
          .timeout(const Duration(seconds: 8), onTimeout: () {});
      _registering = false;
      _setUser(user);
    } finally {
      if (_registering) {
        _registering = false;
        _setUser(_auth.currentUser);
      }
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email);

  Future<void> changePassword(String current, String next) =>
      _auth.changePassword(currentPassword: current, newPassword: next);

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
