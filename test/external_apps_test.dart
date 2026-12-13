import 'dart:convert';
import 'dart:io';

import 'package:canyons_connect/data/external/photo_drop_client.dart';
import 'package:canyons_connect/data/external/utah_view_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('UtahViewClient', () {
    final stories = File('test/fixtures/utah_view/stories.json').readAsStringSync();
    final detail = File('test/fixtures/utah_view/story_detail.json').readAsStringSync();

    UtahViewClient client() => UtahViewClient(
          apiBase: 'https://api.example',
          siteBase: 'https://site.example',
          client: MockClient((req) async {
            if (req.url.path == '/api/stories') {
              return http.Response.bytes(utf8.encode(stories), 200);
            }
            if (req.url.path.startsWith('/api/stories/')) {
              return http.Response.bytes(utf8.encode(detail), 200);
            }
            if (req.url.path == '/api/subscribe') {
              final email = (jsonDecode(req.body) as Map)['email'];
              return _json({'message': email == 'old@x.org' ? 'Already subscribed' : 'Subscribed'});
            }
            return http.Response('nope', 404);
          }),
        );

    test('maps live stories onto NewsItem, newest first, with deep links', () async {
      final items = await client().fetchStories();
      expect(items, isNotEmpty);
      for (var i = 1; i < items.length; i++) {
        expect(items[i - 1].publishedAt.isBefore(items[i].publishedAt), isFalse);
      }
      final first = items.first;
      expect(first.category, isNotNull);
      expect(first.externalUrl, startsWith('https://site.example/article.html?id='));
      expect(Uri.parse(first.externalUrl!).queryParameters['id'], first.id);
    });

    test('loads the full body as plain text', () async {
      final text = await client().fetchBody('x');
      expect(text, isNotNull);
      expect(text, isNot(contains('<p>')));
      expect(text, contains('Batanes'));
    });

    test('subscribe returns the server message', () async {
      expect(await client().subscribe('new@x.org'), 'Subscribed');
      expect(await client().subscribe('old@x.org'), 'Already subscribed');
    });

    test('relative image paths resolve against the API host', () {
      final c = UtahViewClient(apiBase: 'https://api.example', siteBase: 'https://s');
      expect(c.resolveUrl('/images/a.jpg'), 'https://api.example/images/a.jpg');
      expect(c.resolveUrl('https://cdn/x.jpg'), 'https://cdn/x.jpg');
      expect(c.resolveUrl('  '), isNull);
    });

    test('htmlToText keeps paragraphs and decodes entities', () {
      expect(htmlToText('<p>A &amp; B</p><p>C<br>D</p>'), 'A & B\n\nC\nD');
    });
  });

  group('PhotoDropClient', () {
    final now = DateTime.now().toUtc();
    PhotoDropClient client({int status = 200}) => PhotoDropClient(
          origin: 'https://pd.example',
          rootAlbum: 'root',
          client: MockClient((req) async {
            if (status != 200) return _json({'error': 'x'}, status);
            if (req.url.path == '/api/albums/root') {
              return _json({
                'album': {'id': 'root', 'name': 'Canyons'},
                'children': [
                  {'id': 'old', 'name': 'Fall Concert', 'photo_count': 0, 'created_at': '2026-10-01T00:00:00Z'},
                  {'id': 'game', 'name': 'Homecoming', 'photo_count': 3, 'created_at': '2026-11-01T00:00:00Z'},
                ],
              });
            }
            if (req.url.path == '/api/photos' && req.url.queryParameters['album'] == 'game') {
              return _json({
                'photos': [
                  {'id': 'p1', 'album_id': 'game', 'uploader_email': 'a@x', 'uploader_name': 'A', 'content_type': 'image/jpeg', 'created_at': now.toIso8601String()},
                  {'id': 'p2', 'album_id': 'game', 'uploader_email': 'b@x', 'uploader_name': 'B', 'content_type': 'image/png', 'created_at': '2026-11-02T00:00:00Z'},
                  {'id': 'v1', 'album_id': 'game', 'uploader_email': 'a@x', 'uploader_name': 'A', 'content_type': 'video/mp4', 'created_at': '2026-11-02T00:00:00Z'},
                ],
              });
            }
            return http.Response('nope', 404);
          }),
        );

    test('sub-folders become events with cover, contributors and live flag', () async {
      final events = await client().fetchEvents();
      expect(events.map((e) => e.id), ['game', 'old']);
      final game = events.first;
      expect(game.title, 'Homecoming');
      expect(game.photoCount, 3);
      expect(game.contributorCount, 2);
      expect(game.coverUrl, 'https://pd.example/api/photos/p1/file?width=800');
      expect(game.isLive, isTrue); // newest upload is from just now
      expect(events.last.isLive, isFalse);
      expect(events.last.coverUrl, isNull);
    });

    test('photos skip videos and use resized file URLs', () async {
      final photos = await client().fetchPhotos('game');
      expect(photos.map((p) => p.id), ['p1', 'p2']);
      expect(photos.first.displayUrl, 'https://pd.example/api/photos/p1/file?width=1200');
      expect(photos.first.uploaderName, 'A');
    });

    test('a private folder gives a clear error', () async {
      expect(client(status: 401).fetchEvents(), throwsA(isA<PhotoDropException>()));
    });

    test('album deep link points at the Photo Drop web app', () {
      expect(client().albumUri('game').toString(), 'https://pd.example/album/game');
    });
  });
}
