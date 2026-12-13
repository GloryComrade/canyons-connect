import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../models/models.dart';

/// Thrown when Canvas rejects the access token (401/403): wrong, expired or
/// revoked. The UI should ask the student to paste a fresh token.
class CanvasAuthException implements Exception {
  const CanvasAuthException();
  @override
  String toString() =>
      'Canvas did not accept this access token. It may be mistyped, expired, '
      'or deleted in Canvas. Make a new one and try again.';
}

/// Any other Canvas failure. The message never contains the token.
class CanvasApiException implements Exception {
  const CanvasApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The signed-in Canvas user, from `GET /api/v1/users/self`.
class CanvasUser {
  const CanvasUser({required this.id, required this.name});
  final String id;
  final String name;
}

/// Read-only Canvas REST client authenticated with a student's personal
/// access token.
///
/// SECURITY: the token is only ever placed in the `Authorization` header. It is
/// never logged, never put in a URL, and never included in exception text.
class CanvasApi {
  CanvasApi({
    required String accessToken,
    http.Client? httpClient,
    String? baseUrl,
  })  : _token = accessToken,
        _http = httpClient ?? http.Client(),
        _base = (baseUrl ?? AppConfig.canvasBaseUrl).replaceAll(RegExp(r'/+$'), '');

  final String _token;
  final http.Client _http;
  final String _base;

  /// Assignments due from 7 days ago through 30 days ahead are synced.
  static const pastWindow = Duration(days: 7);
  static const futureWindow = Duration(days: 30);

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_token',
        'Accept': 'application/json',
      };

  /// Checks the token and returns who it belongs to. Throws
  /// [CanvasAuthException] for a bad token.
  Future<CanvasUser> verify() async {
    final res = await _get(Uri.parse('$_base/api/v1/users/self'));
    final body = jsonDecode(res.body);
    if (body is! Map) throw const CanvasApiException('Unexpected reply from Canvas.');
    return CanvasUser(
      id: '${body['id'] ?? ''}',
      name: '${body['short_name'] ?? body['name'] ?? 'Canvas user'}',
    );
  }

  /// Active courses → assignments (with the student's submission), filtered to
  /// the sync window. Ids are `canvas_<assignmentId>` to match the Firestore
  /// docs written by Cloud Functions.
  Future<List<Assignment>> fetchAssignments({
    required String userId,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final start = clock.subtract(pastWindow);
    final end = clock.add(futureWindow);

    final courses = await _getAll(
      Uri.parse('$_base/api/v1/courses?enrollment_state=active&per_page=50'),
    );

    final out = <Assignment>[];
    for (final course in courses) {
      final courseId = course['id'];
      if (courseId == null) continue;
      // Courses with access restrictions (e.g. concluded) can 401/403 even
      // with a good token; skip them instead of failing the whole sync.
      List<Map<String, dynamic>> assignments;
      try {
        assignments = await _getAll(Uri.parse(
          '$_base/api/v1/courses/$courseId/assignments'
          '?include[]=submission&order_by=due_at&per_page=100',
        ));
      } on CanvasAuthException {
        continue;
      } on CanvasApiException {
        continue;
      }

      for (final a in assignments) {
        final id = a['id'];
        final dueRaw = a['due_at'];
        if (id == null || dueRaw is! String || dueRaw.isEmpty) continue;
        final due = DateTime.tryParse(dueRaw);
        if (due == null || due.isBefore(start) || due.isAfter(end)) continue;
        final submission =
            a['submission'] is Map ? Map<String, dynamic>.from(a['submission'] as Map) : null;
        out.add(Assignment(
          id: 'canvas_$id',
          userId: userId,
          source: AssignmentSource.canvas,
          title: '${a['name'] ?? 'Assignment'}',
          course: '${course['name'] ?? ''}',
          dueAt: due.toLocal(),
          externalId: '$id',
          status: submissionDone(submission) ? AssignmentStatus.done : AssignmentStatus.todo,
          url: a['html_url'] as String?,
        ));
      }
    }
    out.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return out;
  }

  static bool submissionDone(Map<String, dynamic>? submission) {
    if (submission == null) return false;
    final state = submission['workflow_state'];
    if (state == 'submitted' || state == 'graded') return true;
    if (submission['submitted_at'] != null) return true;
    if (submission['excused'] == true) return true;
    return false;
  }

  Future<http.Response> _get(Uri uri) async {
    http.Response res;
    try {
      res = await _http.get(uri, headers: _headers);
    } on http.ClientException {
      throw CanvasApiException(kIsWeb
          ? 'Canvas blocks requests from web browsers. Use the iPhone, Mac, '
              'Windows or Android app to connect Canvas with a token.'
          : 'Could not reach Canvas. Check your internet connection.');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const CanvasAuthException();
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      // Never include the body (it may echo request details) or headers.
      throw CanvasApiException('Canvas request failed (${res.statusCode}).');
    }
    return res;
  }

  Future<List<Map<String, dynamic>>> _getAll(Uri start) async {
    final out = <Map<String, dynamic>>[];
    Uri? next = start;
    var pages = 0;
    while (next != null && pages < 20) {
      final res = await _get(next);
      final decoded = jsonDecode(res.body);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map) out.add(Map<String, dynamic>.from(item));
        }
      }
      next = nextLink(res.headers['link']);
      // Only follow pagination on the same Canvas host, so the token is never
      // sent anywhere else.
      if (next != null && next.host != start.host) next = null;
      pages += 1;
    }
    return out;
  }

  /// Parse Canvas `Link: <url>; rel="next"` pagination header.
  static Uri? nextLink(String? linkHeader) {
    if (linkHeader == null || linkHeader.isEmpty) return null;
    for (final part in linkHeader.split(',')) {
      final m = RegExp(r'<([^>]+)>\s*;\s*rel="next"').firstMatch(part);
      if (m != null) return Uri.tryParse(m.group(1)!);
    }
    return null;
  }
}
