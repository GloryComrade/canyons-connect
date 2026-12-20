import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/utils/parsing.dart';
import '../../models/models.dart';

/// Reads Photo Drop (Ryan's photo-sharing app, Cloudflare Pages + D1 + R2)
/// through its public, link-shared API.
///
/// Canyons Connect event drops are the sub-folders of one Photo Drop folder
/// ([AppConfig.photoDropRootAlbum]) shared as "anyone with the link". Reading
/// needs no sign-in:
///
///  * `GET /api/albums/:id` — folder info + its child folders (events)
///  * `GET /api/photos?album=:id` — photos in a folder, newest first
///  * `GET /api/photos/:id/file?width=N` — the image (resized by Cloudflare)
///
/// Uploading needs a Photo Drop sign-in, so "Add photos" opens the folder in
/// Photo Drop itself ([albumUri]) where the student signs in and uploads.
class PhotoDropClient {
  PhotoDropClient({http.Client? client, String? origin, String? rootAlbum})
      : _http = client ?? http.Client(),
        _origin = origin ?? AppConfig.photoDropOrigin,
        _root = rootAlbum ?? AppConfig.photoDropRootAlbum;

  final http.Client _http;
  final String _origin;
  final String _root;

  static const _timeout = Duration(seconds: 15);

  /// Events newer than this show as LIVE.
  static const liveWindow = Duration(days: 3);

  /// Photo Drop's own page for a folder (works on web; on phones it opens in
  /// the browser, where the Photo Drop web app handles upload).
  Uri albumUri(String albumId) => Uri.parse('$_origin/album/${Uri.encodeComponent(albumId)}');

  String fileUrl(String photoId, {int? width}) =>
      '$_origin/api/photos/${Uri.encodeComponent(photoId)}/file${width != null ? '?width=$width' : ''}';

  Future<Map<String, dynamic>> _getJson(String path) async {
    final res = await _http.get(Uri.parse('$_origin/api$path')).timeout(_timeout);
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw PhotoDropException(
          'This Photo Drop folder is private. Share it "anyone with the link" in Photo Drop.');
    }
    if (res.statusCode != 200) {
      throw PhotoDropException('Photo Drop request failed (${res.statusCode})');
    }
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
  }

  /// The root folder's sub-folders, each with a cover (its newest photo) and
  /// contributor count. Newest first.
  Future<List<PhotoEvent>> fetchEvents() async {
    final data = await _getJson('/albums/${Uri.encodeComponent(_root)}');
    final children = data['children'];
    if (children is! List) return const [];
    final rows = [for (final c in children) if (c is Map) Map<String, dynamic>.from(c)];

    final events = await Future.wait(rows.map((row) async {
      final id = asString(row['id']);
      List<Photo> photos = const [];
      if (asInt(row['photo_count']) > 0) {
        try {
          photos = await fetchPhotos(id);
        } catch (_) {/* cover is optional */}
      }
      return albumToEvent(row, photos);
    }));
    events.sort((a, b) => b.startsAt.compareTo(a.startsAt));
    return events;
  }

  Future<List<Photo>> fetchPhotos(String albumId) async {
    final data = await _getJson('/photos?album=${Uri.encodeQueryComponent(albumId)}');
    final list = data['photos'];
    if (list is! List) return const [];
    return [
      for (final p in list)
        if (p is Map && !asString(p['content_type']).startsWith('video/'))
          photoFromRow(Map<String, dynamic>.from(p)),
    ];
  }

  PhotoEvent albumToEvent(Map<String, dynamic> row, List<Photo> photos) {
    final created = asDate(row['created_at']);
    // Newest upload makes the drop "live" again (e.g. a folder made earlier
    // that's being filled at tonight's game).
    final latest = photos.isEmpty ? created : photos.first.createdAt;
    final count = asInt(row['photo_count'], photos.length);
    return PhotoEvent(
      id: asString(row['id']),
      title: asString(row['name'], 'Photo drop'),
      startsAt: created,
      coverUrl: photos.isEmpty ? null : fileUrl(photos.first.id, width: 800),
      photoCount: count,
      contributorCount: {for (final p in photos) p.uploaderId}.length,
      subtitle: 'Photo Drop',
      isLive: DateTime.now().difference(latest) < liveWindow,
    );
  }

  Photo photoFromRow(Map<String, dynamic> p) {
    final id = asString(p['id']);
    return Photo(
      id: id,
      eventId: asString(p['album_id']),
      uploaderId: asString(p['uploader_email'], asString(p['uploader_name'])),
      storagePath: fileUrl(id),
      publicUrl: fileUrl(id, width: 1200),
      createdAt: asDate(p['created_at']),
      uploaderName: asStringOrNull(p['uploader_name']),
    );
  }
}

class PhotoDropException implements Exception {
  PhotoDropException(this.message);
  final String message;
  @override
  String toString() => message;
}
