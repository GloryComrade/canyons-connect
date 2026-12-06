import 'package:canyons_connect/data/mock/mock_repository.dart';
import 'package:canyons_connect/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('song length', () {
    test('parses m:ss and bare minutes', () {
      expect(parseSongLength('3:45'), 225);
      expect(parseSongLength('4'), 240);
      expect(parseSongLength(' 0:30 '), 30);
    });
    test('rejects bad input', () {
      expect(parseSongLength(''), isNull);
      expect(parseSongLength('3:75'), isNull);
      expect(parseSongLength('abc'), isNull);
      expect(parseSongLength('1:2:3'), isNull);
    });
    test('formats seconds', () {
      expect(formatSongLength(225), '3:45');
      expect(formatSongLength(65), '1:05');
      expect(formatSongLength(null), isNull);
      expect(formatRuntime(1285), '21 min');
      expect(formatRuntime(3900), '1 hr 5 min');
    });
  });

  test('Setlist round-trips through a map', () {
    final s = Setlist(
      id: 'x',
      title: 'Winter Concert',
      ensemble: 'Jazz Band',
      performedAt: DateTime(2026, 12, 15, 19),
      songs: const [
        SetlistSong(id: 'a', title: 'Autumn Leaves', durationSeconds: 270, played: true),
        SetlistSong(id: 'b', title: 'Watermelon Man', durationSeconds: 245),
      ],
    );
    final back = Setlist.fromMap({...s.toMap(), 'id': 'x'});
    expect(back.title, 'Winter Concert');
    expect(back.ensemble, 'Jazz Band');
    expect(back.songs.length, 2);
    expect(back.songs.first.played, isTrue);
    expect(back.totalSeconds, 515);
    expect(back.playedCount, 1);
  });

  test('mostPlayedSongs counts each song once per setlist', () {
    Setlist sl(String id, List<String> titles) => Setlist(
          id: id,
          title: id,
          performedAt: DateTime(2026),
          songs: [for (final t in titles) SetlistSong(id: '$id$t', title: t)],
        );
    final top = mostPlayedSongs([
      sl('a', ['Autumn Leaves', 'autumn leaves', 'Moanin']),
      sl('b', ['Autumn Leaves']),
    ]);
    expect(top.first.title, 'Autumn Leaves');
    expect(top.first.count, 2);
  });

  test('mock repository saves, updates, and deletes setlists', () async {
    final repo = MockRepository();
    final before = (await repo.watchSetlists().first).length;
    final id = await repo.saveSetlist(Setlist(id: '', title: 'Spring Show', performedAt: DateTime(2027, 4, 1)));
    var list = await repo.watchSetlists().first;
    expect(list.length, before + 1);
    final created = list.firstWhere((s) => s.id == id);
    await repo.saveSetlist(created.copyWith(title: 'Spring Showcase'));
    list = await repo.watchSetlists().first;
    expect(list.firstWhere((s) => s.id == id).title, 'Spring Showcase');
    expect(list.length, before + 1);
    await repo.deleteSetlist(id);
    expect((await repo.watchSetlists().first).length, before);
  });
}
