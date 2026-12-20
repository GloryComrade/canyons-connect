import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import 'canvas_api.dart';

/// Client-side Canvas assignment sync for Spark / early demos.
///
/// Mirrors `firebase/functions/src/sync.ts` `syncCanvas` behavior:
/// courses → assignments (with submission) → `users/{uid}/assignments/canvas_*`.
///
/// The Bearer token is passed in for the request only — never written to
/// Firestore. Do not log [accessToken].
class CanvasClientSync {
  CanvasClientSync({
    required this._db,
    this._httpClient,
    this._baseUrl,
  });

  final FirebaseFirestore _db;
  final http.Client? _httpClient;
  final String? _baseUrl;

  /// Returns the number of assignments written.
  Future<int> sync({
    required String uid,
    required String accessToken,
    String? accountName,
  }) async {
    final api = CanvasApi(accessToken: accessToken, httpClient: _httpClient, baseUrl: _baseUrl);
    final assignments = await api.fetchAssignments(userId: uid);

    var batch = _db.batch();
    var ops = 0;
    for (final a in assignments) {
      final map = a.toMap()..remove('id');
      batch.set(_db.doc('users/$uid/assignments/${a.id}'), map, SetOptions(merge: true));
      ops += 1;
      if (ops >= 450) {
        await batch.commit();
        batch = _db.batch();
        ops = 0;
      }
    }
    if (ops > 0) await batch.commit();

    await _db.doc('users/$uid/integrations/canvas').set({
      'provider': 'canvas',
      'status': 'connected',
      'last_synced_at': DateTime.now().toUtc().toIso8601String(),
      'detail': '${assignments.length} assignments synced',
      'external_account_id': ?accountName,
      // Never write access_token / refresh_token here.
    }, SetOptions(merge: true));
    return assignments.length;
  }
}
