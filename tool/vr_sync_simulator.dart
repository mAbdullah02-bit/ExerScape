// ExerScape VR sync simulator.
//
// Pretends to be the Meta Quest app: signs in with Firebase Auth, generates a
// realistic ride with the same SessionGenerator the phone uses, and uploads it
// over the Firestore REST API exactly like the Unity client does (summary +
// chart details + notification + device heartbeat). Use it to test the whole
// VR -> cloud -> phone path without a headset.
//
//   dart run tool/vr_sync_simulator.dart --email you@x.com --password secret
//
// Options:
//   --register          create the account first (also writes profile + goals)
//   --count N           upload N rides (default 1, ending now, 1 day apart)
//   --no-hr             simulate a disconnected heart-rate strap
//   --route ID          alpine_valley | summit_climb | forest_trail |
//                       countryside_road | coastal_highway | city_circuit
//   --minutes N         ride length (default random 20-60)
//   --offline           queue the ride to tool/.vr_queue/ instead of uploading
//   --flush             upload everything waiting in tool/.vr_queue/
//   --verify            re-upload the same session and confirm no duplicate

import 'dart:convert';
import 'dart:io';

import 'package:exerscape/models/goal.dart';
import 'package:exerscape/models/workout_session.dart';
import 'package:exerscape/services/session_generator.dart';

import 'src/firebase_rest.dart';

const _schemaVersion = 1;
const _deviceId = 'cli-simulator';
const _deviceName = 'Meta Quest 2 (CLI simulator)';
final _queueDir = Directory('tool/.vr_queue');

Future<void> main(List<String> argv) async {
  final args = _Args(argv);
  final email = args.value('--email');
  final password = args.value('--password');
  if (email == null || password == null) {
    stderr.writeln('Usage: dart run tool/vr_sync_simulator.dart '
        '--email <email> --password <password> [--register] [--count N] '
        '[--no-hr] [--route id] [--minutes N] [--offline] [--flush] [--verify]');
    exit(64);
  }

  final client = FirebaseRestClient(FirebaseRestConfig.exerscape);
  try {
    final auth = args.flag('--register')
        ? await _register(client, email, password)
        : await client.signIn(email, password);
    stdout.writeln('✓ Signed in as ${auth.email} (uid ${auth.uid})');

    if (args.flag('--flush')) {
      await _flushQueue(client, auth);
      return;
    }

    final count = int.tryParse(args.value('--count') ?? '') ?? 1;
    final minutes = int.tryParse(args.value('--minutes') ?? '');
    final route = args.value('--route') == null
        ? null
        : VrRoute.byId(args.value('--route')!);
    final gen = SessionGenerator(seed: DateTime.now().microsecondsSinceEpoch);
    final now = DateTime.now();

    for (var i = 0; i < count; i++) {
      final duration = Duration(minutes: minutes ?? 20 + (i * 7) % 40);
      final g = gen.generate(
        start: now.subtract(Duration(days: i)).subtract(duration),
        duration: duration,
        route: route,
        source: SessionSource.simulator,
        heartRateAvailable: !args.flag('--no-hr'),
        deviceName: _deviceName,
      );
      final payload = _payload(g);

      if (args.flag('--offline')) {
        _queueDir.createSync(recursive: true);
        File('${_queueDir.path}/${g.summary.id}.json')
            .writeAsStringSync(jsonEncode(payload));
        stdout.writeln('⏸ Queued offline: ${_describe(g.summary)}');
        continue;
      }

      await _upload(client, auth, payload);
      stdout.writeln('✓ Uploaded: ${_describe(g.summary)}');

      if (args.flag('--verify')) {
        await _upload(client, auth, payload); // same id again
        final ids = await client.listIds(auth, 'users/${auth.uid}/sessions');
        final dupes = ids.where((id) => id == g.summary.id).length;
        stdout.writeln(dupes == 1
            ? '✓ Re-upload is idempotent (1 document for ${g.summary.id})'
            : '✗ Found $dupes documents for ${g.summary.id}');
        final back = await client.getDocument(
            auth, 'users/${auth.uid}/sessions/${g.summary.id}');
        stdout.writeln(back?['distanceKm'] == g.summary.distanceKm
            ? '✓ Read-back matches (distanceKm ${back?['distanceKm']})'
            : '✗ Read-back mismatch: $back');
      }
    }
    await _heartbeat(client, auth);
    stdout.writeln('✓ Device heartbeat written ($_deviceName)');
  } on FirebaseRestException catch (e) {
    stderr.writeln('✗ Firebase error: $e');
    if (e.code.contains('CONFIGURATION_NOT_FOUND') ||
        e.code.contains('OPERATION_NOT_ALLOWED')) {
      stderr.writeln('  Enable Email/Password sign-in: Firebase console → '
          'Authentication → Sign-in method.');
    }
    exitCode = 1;
  } finally {
    client.close();
  }
}

Future<RestAuthSession> _register(
    FirebaseRestClient client, String email, String password) async {
  final auth = await client.signUp(email, password);
  final name = email.split('@').first;
  final profile = {
    'firstName': name,
    'lastName': '',
    'email': email,
    'avatarInitials': name.isEmpty ? '?' : name[0].toUpperCase(),
    'avatarStyle': 0,
    'preferences': {'unit': 'metric', 'alertsEnabled': true},
    'createdAt': DateTime.now(),
  };
  await client.commit(auth, [
    client.setWrite('users/${auth.uid}', profile),
    for (final g in Goal.defaults())
      client.setWrite('users/${auth.uid}/goals/${g.id}', g.toMap()),
  ]);
  stdout.writeln('✓ Registered ${auth.email} with profile + default goals');
  return auth;
}

/// Everything the headset uploads for one ride, as plain JSON so it can sit
/// in the offline queue (DateTimes stored as ISO strings).
Map<String, dynamic> _payload(GeneratedSession g) {
  final s = g.summary;
  return {
    'sessionId': s.id,
    'summary': _jsonSafe(s.toMap(schemaVersion: _schemaVersion)),
    'details': g.details.toMap(),
    'notification': {
      'type': 'session',
      'title': 'Ride synced from your headset',
      'body':
          '${s.routeName} • ${s.distanceKm.toStringAsFixed(1)} km in ${s.durationFormatted}',
      'read': false,
      'createdAt': DateTime.now().toIso8601String(),
      'sessionId': s.id,
    },
  };
}

Map<String, dynamic> _jsonSafe(Map<String, dynamic> m) => m.map((k, v) =>
    MapEntry(k, v is DateTime ? {'__ts': v.toUtc().toIso8601String()} : v));

Map<String, dynamic> _restore(Map<String, dynamic> m) => m.map((k, v) {
      if (v is Map && v.containsKey('__ts')) {
        return MapEntry(k, DateTime.parse(v['__ts'] as String));
      }
      if (k == 'createdAt' && v is String) {
        return MapEntry(k, DateTime.parse(v));
      }
      return MapEntry(k, v);
    });

Future<void> _upload(FirebaseRestClient client, RestAuthSession auth,
    Map<String, dynamic> payload) async {
  final id = payload['sessionId'] as String;
  final base = 'users/${auth.uid}/sessions/$id';
  final summary = _restore(payload['summary'] as Map<String, dynamic>)
    ..['syncedAt'] = DateTime.now();

  // 1) Summary + details atomically (idempotent: full replace by id).
  await client.commit(auth, [
    client.setWrite(base, summary),
    client.setWrite('$base/details/series',
        Map<String, dynamic>.from(payload['details'] as Map)),
  ]);

  // 2) Notification: create-only, so a retry never resets "read".
  try {
    await client.commit(auth, [
      client.createWrite('users/${auth.uid}/notifications/session_$id',
          _restore(Map<String, dynamic>.from(payload['notification'] as Map))),
    ]);
  } on FirebaseRestException catch (e) {
    if (e.status != 409 && !e.code.contains('ALREADY_EXISTS')) rethrow;
  }
}

Future<void> _heartbeat(FirebaseRestClient client, RestAuthSession auth) {
  final pending = _queueDir.existsSync()
      ? _queueDir.listSync().whereType<File>().length
      : 0;
  return client.commit(auth, [
    client.setWrite('users/${auth.uid}/devices/$_deviceId', {
      'name': _deviceName,
      'appVersion': 'cli-0.1.0',
      'lastSyncAt': DateTime.now(),
      'pendingUploads': pending,
    }),
  ]);
}

Future<void> _flushQueue(
    FirebaseRestClient client, RestAuthSession auth) async {
  if (!_queueDir.existsSync()) {
    stdout.writeln('Queue is empty.');
    return;
  }
  final files = _queueDir.listSync().whereType<File>().toList();
  for (final f in files) {
    final payload = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    await _upload(client, auth, payload);
    f.deleteSync(); // only removed after a successful upload
    stdout.writeln('✓ Flushed ${payload['sessionId']}');
  }
  await _heartbeat(client, auth);
  stdout.writeln('✓ ${files.length} queued ride(s) synced');
}

String _describe(WorkoutSession s) =>
    '${s.routeName} • ${s.distanceKm.toStringAsFixed(1)} km • '
    '${s.durationFormatted} • HR ${s.avgHeartRate ?? '--'} • ${s.dominantIntensity.label} '
    '(${s.id})';

class _Args {
  final List<String> _a;
  _Args(this._a);
  bool flag(String name) => _a.contains(name);
  String? value(String name) {
    final i = _a.indexOf(name);
    return (i >= 0 && i + 1 < _a.length) ? _a[i + 1] : null;
  }
}
