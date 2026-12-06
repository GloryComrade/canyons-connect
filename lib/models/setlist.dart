import '../core/utils/parsing.dart';

/// One song in a [Setlist], in performance order.
class SetlistSong {
  const SetlistSong({
    required this.id,
    required this.title,
    this.artist,
    this.durationSeconds,
    this.musicalKey,
    this.notes,
    this.played = false,
  });

  final String id;
  final String title;

  /// Composer / arranger / original artist.
  final String? artist;
  final int? durationSeconds;
  final String? musicalKey;
  final String? notes;

  /// Checked off during or after the performance.
  final bool played;

  SetlistSong copyWith({
    String? title,
    String? artist,
    int? durationSeconds,
    String? musicalKey,
    String? notes,
    bool? played,
  }) =>
      SetlistSong(
        id: id,
        title: title ?? this.title,
        artist: artist ?? this.artist,
        durationSeconds: durationSeconds ?? this.durationSeconds,
        musicalKey: musicalKey ?? this.musicalKey,
        notes: notes ?? this.notes,
        played: played ?? this.played,
      );

  factory SetlistSong.fromMap(Map<String, dynamic> m) => SetlistSong(
        id: asString(m['id']),
        title: asString(m['title'], 'Untitled'),
        artist: asStringOrNull(m['artist']),
        durationSeconds: m['duration_seconds'] == null ? null : asInt(m['duration_seconds']),
        musicalKey: asStringOrNull(m['key']),
        notes: asStringOrNull(m['notes']),
        played: asBool(m['played']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'artist': artist,
        'duration_seconds': durationSeconds,
        'key': musicalKey,
        'notes': notes,
        'played': played,
      };
}

/// A performance setlist (band, choir, orchestra, club show, etc.).
class Setlist {
  const Setlist({
    required this.id,
    required this.title,
    required this.performedAt,
    this.ensemble,
    this.venue,
    this.notes,
    this.songs = const [],
  });

  final String id;
  final String title;
  final DateTime performedAt;

  /// The group performing, e.g. "Jazz Band" or "Chamber Choir".
  final String? ensemble;
  final String? venue;
  final String? notes;
  final List<SetlistSong> songs;

  bool isUpcoming({DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    return !performedAt.isBefore(today);
  }

  int get totalSeconds =>
      songs.fold(0, (sum, s) => sum + (s.durationSeconds ?? 0));

  int get playedCount => songs.where((s) => s.played).length;

  Setlist copyWith({
    String? title,
    DateTime? performedAt,
    String? ensemble,
    String? venue,
    String? notes,
    List<SetlistSong>? songs,
  }) =>
      Setlist(
        id: id,
        title: title ?? this.title,
        performedAt: performedAt ?? this.performedAt,
        ensemble: ensemble ?? this.ensemble,
        venue: venue ?? this.venue,
        notes: notes ?? this.notes,
        songs: songs ?? this.songs,
      );

  factory Setlist.fromMap(Map<String, dynamic> m) => Setlist(
        id: asString(m['id']),
        title: asString(m['title'], 'Setlist'),
        performedAt: asDate(m['performed_at']),
        ensemble: asStringOrNull(m['ensemble']),
        venue: asStringOrNull(m['venue']),
        notes: asStringOrNull(m['notes']),
        songs: [
          if (m['songs'] is List)
            for (final s in m['songs'] as List) SetlistSong.fromMap(asMap(s)),
        ],
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'performed_at': performedAt.toUtc().toIso8601String(),
        'ensemble': ensemble,
        'venue': venue,
        'notes': notes,
        'songs': [for (final s in songs) s.toMap()],
      };
}

/// "4:05" style. Returns null when [seconds] is null.
String? formatSongLength(int? seconds) {
  if (seconds == null) return null;
  final m = seconds ~/ 60;
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Total show length, e.g. "21 min" or "1 hr 5 min".
String formatRuntime(int seconds) {
  final mins = (seconds / 60).round();
  if (mins < 60) return '$mins min';
  final h = mins ~/ 60;
  final m = mins % 60;
  return m == 0 ? '$h hr' : '$h hr $m min';
}

/// Parses "4:05", "4", or "245s"-ish input into seconds. Null if blank/invalid.
int? parseSongLength(String input) {
  final t = input.trim();
  if (t.isEmpty) return null;
  if (t.contains(':')) {
    final parts = t.split(':');
    if (parts.length != 2) return null;
    final m = int.tryParse(parts[0].trim());
    final s = int.tryParse(parts[1].trim());
    if (m == null || s == null || s < 0 || s >= 60 || m < 0) return null;
    return m * 60 + s;
  }
  final m = int.tryParse(t);
  return m == null || m < 0 ? null : m * 60;
}

/// Songs ranked by how many setlists include them (case-insensitive title).
List<({String title, String? artist, int count})> mostPlayedSongs(
  List<Setlist> setlists, {
  int limit = 5,
}) {
  final counts = <String, ({String title, String? artist, int count})>{};
  for (final sl in setlists) {
    final seen = <String>{};
    for (final s in sl.songs) {
      final k = s.title.trim().toLowerCase();
      if (k.isEmpty || !seen.add(k)) continue;
      final prev = counts[k];
      counts[k] = (
        title: prev?.title ?? s.title.trim(),
        artist: prev?.artist ?? s.artist,
        count: (prev?.count ?? 0) + 1,
      );
    }
  }
  final list = counts.values.toList()
    ..sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : a.title.compareTo(b.title));
  return list.take(limit).toList();
}
