// Minimal Firebase Auth + Firestore REST client.
//
// This mirrors ExerScape's Unity VR client (unity/Assets/ExerScape/Scripts/
// Backend/*.cs) line for line, so the CLI simulator exercises the exact same
// requests, document shapes and security rules as the headset.

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class FirebaseRestConfig {
  final String apiKey;
  final String projectId;
  const FirebaseRestConfig({required this.apiKey, required this.projectId});

  /// Public client config of the exerscape-fyp-2026 project (web app
  /// "ExerScape REST clients"). Firebase API keys are identifiers, not
  /// secrets; access is enforced by Auth + firestore.rules.
  static const exerscape = FirebaseRestConfig(
    apiKey: 'AIzaSyAFWmIXM4nXcg8uTgEBOAm2IVrydj-B2L8',
    projectId: 'exerscape-fyp-2026',
  );
}

class RestAuthSession {
  final String uid;
  final String idToken;
  final String refreshToken;
  final String email;
  const RestAuthSession(this.uid, this.idToken, this.refreshToken, this.email);
}

class FirebaseRestException implements Exception {
  final int status;
  final String body;
  FirebaseRestException(this.status, this.body);

  String get code {
    try {
      final e = jsonDecode(body)['error'];
      return (e['message'] ?? e['status'] ?? '').toString();
    } catch (_) {
      return body;
    }
  }

  @override
  String toString() => 'HTTP $status: $code';
}

class FirebaseRestClient {
  FirebaseRestClient(this.config, {http.Client? client})
      : _http = client ?? http.Client();

  final FirebaseRestConfig config;
  final http.Client _http;

  // ---------------------------------------------------------------------------
  // Auth (Identity Toolkit REST)
  // ---------------------------------------------------------------------------

  Future<RestAuthSession> signIn(String email, String password) =>
      _auth('accounts:signInWithPassword', email, password);

  Future<RestAuthSession> signUp(String email, String password) =>
      _auth('accounts:signUp', email, password);

  Future<RestAuthSession> _auth(
      String endpoint, String email, String password) async {
    final res = await _http.post(
      Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/$endpoint?key=${config.apiKey}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(
          {'email': email, 'password': password, 'returnSecureToken': true}),
    );
    if (res.statusCode != 200) {
      throw FirebaseRestException(res.statusCode, res.body);
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return RestAuthSession(j['localId'] as String, j['idToken'] as String,
        j['refreshToken'] as String, email);
  }

  // ---------------------------------------------------------------------------
  // Firestore REST
  // ---------------------------------------------------------------------------

  String get _dbRoot =>
      'projects/${config.projectId}/databases/(default)/documents';

  String docName(String path) => '$_dbRoot/$path';

  /// Atomic batch write (documents:commit). Each entry is a full document
  /// replace, so re-sending the same session id is idempotent.
  Future<void> commit(
      RestAuthSession auth, List<Map<String, dynamic>> writes) async {
    final res = await _http.post(
      Uri.parse('https://firestore.googleapis.com/v1/$_dbRoot:commit'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${auth.idToken}',
      },
      body: jsonEncode({'writes': writes}),
    );
    if (res.statusCode != 200) {
      throw FirebaseRestException(res.statusCode, res.body);
    }
  }

  /// Full replace of a document.
  Map<String, dynamic> setWrite(String path, Map<String, dynamic> data) => {
        'update': {'name': docName(path), 'fields': encodeFields(data)},
      };

  /// Create only if absent (precondition); the commit fails if it exists.
  Map<String, dynamic> createWrite(String path, Map<String, dynamic> data) => {
        'update': {'name': docName(path), 'fields': encodeFields(data)},
        'currentDocument': {'exists': false},
      };

  Future<Map<String, dynamic>?> getDocument(
      RestAuthSession auth, String path) async {
    final res = await _http.get(
      Uri.parse('https://firestore.googleapis.com/v1/${docName(path)}'),
      headers: {'Authorization': 'Bearer ${auth.idToken}'},
    );
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw FirebaseRestException(res.statusCode, res.body);
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return decodeFields(j['fields'] as Map<String, dynamic>? ?? const {});
  }

  /// Lists document ids of a collection (first page).
  Future<List<String>> listIds(RestAuthSession auth, String path) async {
    final res = await _http.get(
      Uri.parse(
          'https://firestore.googleapis.com/v1/${docName(path)}?pageSize=300&mask.fieldPaths=sessionId'),
      headers: {'Authorization': 'Bearer ${auth.idToken}'},
    );
    if (res.statusCode != 200) {
      throw FirebaseRestException(res.statusCode, res.body);
    }
    final docs = (jsonDecode(res.body)['documents'] as List?) ?? const [];
    return docs.map((d) => (d['name'] as String).split('/').last).toList();
  }

  void close() => _http.close();

  // ---------------------------------------------------------------------------
  // Value encoding (Firestore REST "Value" JSON)
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> encodeFields(Map<String, dynamic> data) =>
      data.map((k, v) => MapEntry(k, encodeValue(v)));

  static Map<String, dynamic> encodeValue(Object? v) {
    if (v == null) return {'nullValue': null};
    if (v is bool) return {'booleanValue': v};
    if (v is int) return {'integerValue': v.toString()};
    if (v is double) return {'doubleValue': v};
    if (v is String) return {'stringValue': v};
    if (v is DateTime) {
      return {'timestampValue': v.toUtc().toIso8601String()};
    }
    if (v is Uint8List) return {'bytesValue': base64Encode(v)};
    if (v is List) {
      return {
        'arrayValue': {'values': v.map(encodeValue).toList()}
      };
    }
    if (v is Map) {
      return {
        'mapValue': {
          'fields': encodeFields(v.map((k, val) => MapEntry('$k', val)))
        }
      };
    }
    throw ArgumentError('Unsupported Firestore value: ${v.runtimeType}');
  }

  static Map<String, dynamic> decodeFields(Map<String, dynamic> fields) =>
      fields.map((k, v) => MapEntry(k, decodeValue(v as Map<String, dynamic>)));

  static Object? decodeValue(Map<String, dynamic> v) {
    if (v.containsKey('nullValue')) return null;
    if (v.containsKey('booleanValue')) return v['booleanValue'];
    if (v.containsKey('integerValue')) {
      return int.parse(v['integerValue'] as String);
    }
    if (v.containsKey('doubleValue')) {
      return (v['doubleValue'] as num).toDouble();
    }
    if (v.containsKey('stringValue')) return v['stringValue'];
    if (v.containsKey('timestampValue')) {
      return DateTime.parse(v['timestampValue'] as String);
    }
    if (v.containsKey('arrayValue')) {
      final values = (v['arrayValue']['values'] as List?) ?? const [];
      return values.map((e) => decodeValue(e as Map<String, dynamic>)).toList();
    }
    if (v.containsKey('mapValue')) {
      return decodeFields(
          (v['mapValue']['fields'] as Map<String, dynamic>?) ?? const {});
    }
    return null;
  }
}
