import 'dart:convert';

import 'package:canyons_connect/data/canvas/canvas_api.dart';
import 'package:canyons_connect/data/canvas/canvas_token_store.dart';
import 'package:canyons_connect/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryVault implements TokenVault {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async => value = token;
  @override
  Future<void> delete() async => value = null;
}

const _base = 'https://canvas.test';
const _token = 'secret-token-123';

void main() {
  final now = DateTime.utc(2026, 12, 13, 12);

  MockClient fakeCanvas({int status = 200, List<String>? seenHosts}) {
    return MockClient((req) async {
      seenHosts?.add(req.url.host);
      expect(req.headers['Authorization'], 'Bearer $_token');
      expect(req.url.toString(), isNot(contains(_token)));
      if (status != 200) return http.Response('{"errors":[]}', status);
      final path = req.url.path;
      if (path == '/api/v1/users/self') {
        return http.Response(jsonEncode({'id': 7, 'name': 'Ryan Cheng', 'short_name': 'Ryan'}), 200);
      }
      if (path == '/api/v1/courses') {
        if (req.url.queryParameters['page'] == '2') {
          return http.Response(jsonEncode([{'id': 2, 'name': 'AP Chemistry'}]), 200);
        }
        return http.Response(
          jsonEncode([{'id': 1, 'name': 'AP Calculus BC'}]),
          200,
          headers: {
            'link': '<$_base/api/v1/courses?page=1>; rel="current",'
                '<$_base/api/v1/courses?page=2>; rel="next"',
          },
        );
      }
      if (path == '/api/v1/courses/1/assignments') {
        return http.Response(
          jsonEncode([
            {
              'id': 11,
              'name': 'Unit 3 Problem Set',
              'due_at': '2026-12-15T06:59:00Z',
              'html_url': '$_base/courses/1/assignments/11',
              'submission': {'workflow_state': 'unsubmitted'},
            },
            {
              'id': 12,
              'name': 'Homework 7',
              'due_at': '2026-12-10T06:59:00Z',
              'submission': {'workflow_state': 'graded'},
            },
            {'id': 13, 'name': 'Way old', 'due_at': '2026-09-01T06:59:00Z'},
            {'id': 14, 'name': 'No due date', 'due_at': null},
          ]),
          200,
        );
      }
      if (path == '/api/v1/courses/2/assignments') {
        return http.Response('{"message":"unauthorized"}', 403);
      }
      return http.Response('not found', 404);
    });
  }

  group('CanvasApi', () {
    test('verify returns the Canvas user name', () async {
      final api = CanvasApi(accessToken: _token, httpClient: fakeCanvas(), baseUrl: _base);
      final user = await api.verify();
      expect(user.name, 'Ryan');
      expect(user.id, '7');
    });

    test('bad token throws CanvasAuthException without leaking the token', () async {
      final api = CanvasApi(accessToken: _token, httpClient: fakeCanvas(status: 401), baseUrl: _base);
      await expectLater(api.verify(), throwsA(isA<CanvasAuthException>()));
      try {
        await api.verify();
      } catch (e) {
        expect(e.toString(), isNot(contains(_token)));
      }
    });

    test('server error message never includes the token', () async {
      final api = CanvasApi(accessToken: _token, httpClient: fakeCanvas(status: 500), baseUrl: _base);
      try {
        await api.verify();
        fail('should throw');
      } on CanvasApiException catch (e) {
        expect(e.toString(), contains('500'));
        expect(e.toString(), isNot(contains(_token)));
      }
    });

    test('fetches assignments across pages, filters the window, maps status', () async {
      final api = CanvasApi(accessToken: _token, httpClient: fakeCanvas(), baseUrl: _base);
      final list = await api.fetchAssignments(userId: 'u1', now: now);
      expect(list.map((a) => a.id), ['canvas_12', 'canvas_11']);
      final ps = list.last;
      expect(ps.title, 'Unit 3 Problem Set');
      expect(ps.course, 'AP Calculus BC');
      expect(ps.source, AssignmentSource.canvas);
      expect(ps.status, AssignmentStatus.todo);
      expect(ps.url, '$_base/courses/1/assignments/11');
      expect(list.first.status, AssignmentStatus.done);
    });

    test('never follows pagination to another host', () async {
      final hosts = <String>[];
      final client = MockClient((req) async {
        hosts.add(req.url.host);
        return http.Response('[]', 200,
            headers: {'link': '<https://evil.example/api/v1/courses?page=2>; rel="next"'});
      });
      final api = CanvasApi(accessToken: _token, httpClient: client, baseUrl: _base);
      await api.fetchAssignments(userId: 'u1', now: now);
      expect(hosts, ['canvas.test']);
    });
  });

  group('CanvasTokenStore', () {
    test('saves to the secure vault and restores on next launch', () async {
      final vault = _MemoryVault();
      final store = CanvasTokenStore(vault: vault, persist: true);
      await store.save('  $_token  ');
      expect(store.token, _token);
      expect(vault.value, _token);

      final nextLaunch = CanvasTokenStore(vault: vault, persist: true);
      expect(nextLaunch.hasToken, isFalse);
      await nextLaunch.load();
      expect(nextLaunch.token, _token);

      await nextLaunch.clear();
      expect(nextLaunch.hasToken, isFalse);
      expect(vault.value, isNull);
    });

    test('web mode keeps the token in memory only', () async {
      final vault = _MemoryVault();
      final store = CanvasTokenStore(vault: vault, persist: false);
      await store.save(_token);
      expect(store.hasToken, isTrue);
      expect(vault.value, isNull);
    });

    test('rejects an empty token', () async {
      final store = CanvasTokenStore(vault: _MemoryVault(), persist: true);
      expect(() => store.save('   '), throwsArgumentError);
    });
  });
}
