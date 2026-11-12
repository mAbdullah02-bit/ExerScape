import 'dart:async';

import '../auth_repository.dart';

/// In-memory auth for offline demos and tests.
/// Demo account: demo@exerscape.app / demo123
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({bool startSignedIn = false}) {
    if (startSignedIn) _current = _users[demoEmail]!.user;
  }

  static const String demoEmail = 'demo@exerscape.app';
  static const String demoPassword = 'demo123';
  static const String demoUid = 'mock_demo_user';

  final Map<String, ({String password, AuthUser user})> _users = {
    demoEmail: (
      password: demoPassword,
      user: const AuthUser(
          uid: demoUid, email: demoEmail, displayName: 'Alex Johnson'),
    ),
  };

  AuthUser? _current;
  final _changes = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() => Stream.multi((c) {
        c.add(_current);
        final sub = _changes.stream.listen(c.add);
        c.onCancel = sub.cancel;
      });

  @override
  AuthUser? get currentUser => _current;

  void _set(AuthUser? u) {
    _current = u;
    _changes.add(u);
  }

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 350));

  @override
  Future<AuthUser> signIn(
      {required String email, required String password}) async {
    await _latency();
    final entry = _users[email.trim().toLowerCase()];
    if (entry == null || entry.password != password) {
      throw const AuthException('Incorrect email or password.');
    }
    _set(entry.user);
    return entry.user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _latency();
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      throw const AuthException('An account already exists for that email.');
    }
    if (password.length < 6) {
      throw const AuthException(
          'Password is too weak (use at least 6 characters).');
    }
    final user = AuthUser(
        uid: 'mock_${_users.length}', email: key, displayName: displayName);
    _users[key] = (password: password, user: user);
    _set(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) => _latency();

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _latency();
    final u = _current;
    if (u == null) throw const AuthException('You are not signed in.');
    final entry = _users[u.email]!;
    if (entry.password != currentPassword) {
      throw const AuthException('Incorrect email or password.');
    }
    _users[u.email] = (password: newPassword, user: u);
  }

  @override
  Future<void> signOut() async => _set(null);
}
