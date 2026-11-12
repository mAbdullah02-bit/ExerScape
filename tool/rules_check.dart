// Checks the deployed firestore.rules against the live project:
// valid writes pass, malformed or cross-user writes are rejected.
//
//   dart run tool/rules_check.dart --email you@x.com --password secret

import 'dart:io';
import 'dart:typed_data';

import 'package:exerscape/services/session_generator.dart';

import 'src/firebase_rest.dart';

Future<void> main(List<String> argv) async {
  final email = argv.length > 1 ? argv[argv.indexOf('--email') + 1] : null;
  final pass = argv.length > 3 ? argv[argv.indexOf('--password') + 1] : null;
  if (email == null || pass == null) {
    stderr.writeln(
        'Usage: dart run tool/rules_check.dart --email E --password P');
    exit(64);
  }
  final c = FirebaseRestClient(FirebaseRestConfig.exerscape);
  final auth = await c.signIn(email, pass);
  final s = SessionGenerator(seed: 7)
      .generate(start: DateTime.now().subtract(const Duration(hours: 1)))
      .summary;
  final good = s.toMap(schemaVersion: 1);
  final path = 'users/${auth.uid}/sessions/${s.id}';
  var failures = 0;

  Future<void> expectResult(
      String name, bool shouldPass, List<Map<String, dynamic>> writes) async {
    try {
      await c.commit(auth, writes);
      if (!shouldPass) failures++;
      stdout.writeln('${shouldPass ? '✓' : '✗'} $name: accepted');
    } on FirebaseRestException catch (e) {
      if (shouldPass) failures++;
      stdout.writeln('${shouldPass ? '✗' : '✓'} $name: rejected (${e.status})');
    }
  }

  await expectResult('valid session', true, [c.setWrite(path, good)]);
  await expectResult('unknown routeType', false, [
    c.setWrite(path, {...good, 'routeType': 'ocean'})
  ]);
  await expectResult('negative distance', false, [
    c.setWrite(path, {...good, 'distanceKm': -5.0})
  ]);
  await expectResult('sessionId != document id', false, [
    c.setWrite(path, {...good, 'sessionId': 'other'})
  ]);
  await expectResult('endedAt before startedAt', false, [
    c.setWrite(path, {
      ...good,
      'endedAt': s.dateTime.subtract(const Duration(minutes: 1)),
    })
  ]);
  await expectResult('write into another user', false,
      [c.setWrite('users/someone-else/sessions/${s.id}', good)]);
  await expectResult('bad goal period', false, [
    c.setWrite('users/${auth.uid}/goals/x',
        {'type': 'distance', 'period': 'daily', 'target': 10.0})
  ]);
  await expectResult('valid goal', true, [
    c.setWrite('users/${auth.uid}/goals/monthly_distance',
        {'type': 'distance', 'period': 'monthly', 'target': 250.0})
  ]);

  // ---- Weight log ----
  final now = DateTime.now();
  await expectResult('valid weight entry', true, [
    c.setWrite('users/${auth.uid}/weights/probe', {'kg': 78.4, 'recordedAt': now})
  ]);
  await expectResult('impossible weight (5 kg)', false, [
    c.setWrite('users/${auth.uid}/weights/probe', {'kg': 5.0, 'recordedAt': now})
  ]);
  await expectResult('weight entry with extra fields', false, [
    c.setWrite('users/${auth.uid}/weights/probe',
        {'kg': 78.4, 'recordedAt': now, 'hack': true})
  ]);

  // ---- Profile height / weight goal (restored afterwards) ----
  final profilePath = 'users/${auth.uid}';
  final original = await c.getDocument(auth, profilePath);
  if (original != null) {
    await expectResult('valid height + weight goal', true, [
      c.setWrite(profilePath, {
        ...original,
        'heightCm': 178.0,
        'weightGoal': {'startKg': 84.0, 'targetKg': 76.0, 'startedAt': now},
      })
    ]);
    await expectResult('height 999 cm', false,
        [c.setWrite(profilePath, {...original, 'heightCm': 999.0})]);
    await expectResult('weight goal target 2 kg', false, [
      c.setWrite(profilePath, {
        ...original,
        'weightGoal': {'startKg': 84.0, 'targetKg': 2.0, 'startedAt': now},
      })
    ]);
    await c.commit(auth, [c.setWrite(profilePath, original)]);
  }

  // ---- Profile photo ----
  final avatarPath = 'users/${auth.uid}/media/avatar';
  final hadAvatar = await c.getDocument(auth, avatarPath) != null;
  await expectResult('small profile photo', true, [
    c.setWrite(avatarPath, {
      'image': Uint8List.fromList(List.filled(2048, 7)),
      'contentType': 'image/jpeg',
    })
  ]);
  await expectResult('900 KB profile photo', false, [
    c.setWrite(avatarPath, {
      'image': Uint8List(900 * 1024),
      'contentType': 'image/jpeg',
    })
  ]);
  await expectResult('photo with wrong document id', false, [
    c.setWrite('users/${auth.uid}/media/other', {
      'image': Uint8List(10),
      'contentType': 'image/jpeg',
    })
  ]);

  // Clean up the probe documents.
  await c.commit(auth, [
    {'delete': c.docName('users/${auth.uid}/weights/probe')},
    if (!hadAvatar) {'delete': c.docName(avatarPath)},
    {'delete': c.docName(path)},
    {'delete': c.docName('users/${auth.uid}/goals/monthly_distance')},
  ]);
  c.close();
  stdout.writeln(failures == 0
      ? '\nAll rule checks behaved as expected.'
      : '\n$failures rule check(s) did NOT behave as expected.');
  exitCode = failures == 0 ? 0 : 1;
}
