import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/utils/parsing.dart';
import '../../models/models.dart';

/// Reads The Utah View (theutahview.com) straight from its public API, the
/// same Cloudflare Worker the website and the Utah View app use.
///
///  * `GET /api/stories` — published stories (no body), newest first
///  * `GET /api/stories/:id` — one story, with its HTML `body`
///  * `POST /api/subscribe` — `{email}` joins the monthly newsletter
///
/// All are public and send `Access-Control-Allow-Origin: *`, so this works on
/// web as well as mobile.
class UtahViewClient {
  UtahViewClient({http.Client? client, String? apiBase, String? siteBase})
      : _http = client ?? http.Client(),
        _api = apiBase ?? AppConfig.utahViewApi,
        _site = siteBase ?? AppConfig.utahViewSite;

  final http.Client _http;
  final String _api;
  final String _site;

  static const _timeout = Duration(seconds: 15);

  /// The website's article URL. Shared and opened as a deep link, so it
  /// lands in The Utah View app when that's installed.
  Uri articleUri(String id) =>
      Uri.parse('$_site/article.html').replace(queryParameters: {'id': id});

  Future<List<NewsItem>> fetchStories() async {
    final res = await _http.get(Uri.parse('$_api/api/stories')).timeout(_timeout);
    if (res.statusCode != 200) {
      throw UtahViewException('Stories request failed (${res.statusCode})');
    }
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final list = decoded is Map ? decoded['stories'] : null;
    if (list is! List) return const [];
    return [
      for (final raw in list)
        if (raw is Map) storyToNewsItem(Map<String, dynamic>.from(raw)),
    ]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  }

  /// Full article text (HTML converted to plain paragraphs), or null.
  Future<String?> fetchBody(String id) async {
    final res = await _http
        .get(Uri.parse('$_api/api/stories/${Uri.encodeComponent(id)}'))
        .timeout(_timeout);
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is! Map) return null;
    final html = asStringOrNull(decoded['body']);
    if (html == null || html.trim().isEmpty) return null;
    final text = htmlToText(html);
    return text.isEmpty ? null : text;
  }

  /// Returns the server's message ("Subscribed" / "Already subscribed").
  Future<String> subscribe(String email) async {
    final res = await _http
        .post(
          Uri.parse('$_api/api/subscribe'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email}),
        )
        .timeout(_timeout);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 200) {
      final err = decoded is Map ? asStringOrNull(decoded['error']) : null;
      throw UtahViewException(err ?? 'Subscribe failed (${res.statusCode})');
    }
    return (decoded is Map ? asStringOrNull(decoded['message']) : null) ?? 'Subscribed';
  }

  /// Maps an API story row onto the app's [NewsItem].
  NewsItem storyToNewsItem(Map<String, dynamic> m) {
    final id = asString(m['id']);
    final summary = asStringOrNull(m['summary'])?.trim();
    return NewsItem(
      id: id,
      title: asString(m['title'], 'Story').trim(),
      kind: NewsKind.article,
      publishedAt: asDate(m['date']),
      body: (summary == null || summary.isEmpty) ? null : summary,
      mediaUrl: resolveUrl(asStringOrNull(m['image_url'])),
      externalUrl: articleUri(id).toString(),
      category: _blankToNull(asStringOrNull(m['region'])),
      author: _blankToNull(asStringOrNull(m['author'])),
    );
  }

  /// Relative CMS paths (`/images/...`) are served from the API host.
  String? resolveUrl(String? raw) {
    final v = raw?.trim() ?? '';
    if (v.isEmpty) return null;
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    if (v.startsWith('//')) return 'https:$v';
    return Uri.parse('$_api/').resolve(v).toString();
  }

  static String? _blankToNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}

class UtahViewException implements Exception {
  UtahViewException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Minimal HTML → text for article bodies: block tags become paragraph
/// breaks, other tags are dropped, common entities are decoded.
String htmlToText(String html) {
  var s = html
      .replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(
          RegExp(r'</(p|div|h[1-6]|blockquote|li|ul|ol|figure|figcaption)>', caseSensitive: false),
          '\n\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&rsquo;', '’')
      .replaceAll('&lsquo;', '‘')
      .replaceAll('&rdquo;', '”')
      .replaceAll('&ldquo;', '“')
      .replaceAll('&mdash;', '—')
      .replaceAll('&ndash;', '–')
      .replaceAllMapped(RegExp(r'&#(\d+);'), (m) => String.fromCharCode(int.parse(m[1]!)));
  return s
      .split('\n')
      .map((l) => l.trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
