import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/models/media_item.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Stateless HTTP service talking directly to the Movie+ backend (`Api/`).
class MovieApiService {
  MovieApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = _normalizeBaseUrl(baseUrl ?? defaultBaseUrl);

  final http.Client _client;
  String _baseUrl;

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String fallbackBaseUrl = 'http://127.0.0.1:7000';

  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    return fallbackBaseUrl;
  }

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String url) {
    _baseUrl = _normalizeBaseUrl(url);
  }

  static String _normalizeBaseUrl(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return defaultBaseUrl;
    while (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    return cleaned;
  }

  static bool _isInternalOrLoopbackHost(String host) {
    final h = host.toLowerCase();
    if (h == 'localhost' || h == '127.0.0.1' || h == '0.0.0.0' || h == '::1') {
      return true;
    }
    if (h.startsWith('10.') || h.startsWith('192.168.')) return true;
    final m172 = RegExp(r'^172\.(\d{1,3})\.').firstMatch(h);
    if (m172 != null) {
      final second = int.tryParse(m172.group(1)!) ?? 0;
      if (second >= 16 && second <= 31) return true;
    }
    return false;
  }

  /// Rewrites `/proxy/...` endpoints and internal/loopback hosts returned by the backend
  /// so mobile clients always stream through the configured HTTPS/LAN API origin.
  String rewriteStreamUrl(String rawUrl) {
    try {
      final trimmed = rawUrl.trim();
      if (trimmed.isEmpty) return rawUrl;
      if (trimmed.startsWith('/')) {
        return '$_baseUrl$trimmed';
      }
      final parsed = Uri.parse(trimmed);
      if (parsed.path.startsWith('/proxy/') ||
          _isInternalOrLoopbackHost(parsed.host)) {
        final queryPart = parsed.hasQuery ? '?${parsed.query}' : '';
        final fragPart = parsed.hasFragment ? '#${parsed.fragment}' : '';
        return '$_baseUrl${parsed.path}$queryPart$fragPart';
      }
      return rawUrl;
    } catch (_) {
      return rawUrl;
    }
  }

  Future<List<MediaItem>> fetchCatalog(
    String type, {
    int skip = 0,
    String? searchQuery,
  }) async {
    final extraParts = <String>[];
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      extraParts.add('search=${Uri.encodeComponent(searchQuery.trim())}');
    }
    if (skip > 0) {
      extraParts.add('skip=$skip');
    }
    final extra = extraParts.isEmpty ? '' : '/${extraParts.join('&')}';
    final uri = Uri.parse('$_baseUrl/catalog/$type/tr-all$extra.json');

    final data = await _getJson(
      uri,
      timeout: const Duration(seconds: 35),
      retries: 1,
    );
    final rawList = (data['metas'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .where((m) => !(m['id'] ?? '').toString().startsWith('tr:blender-demo'))
        .map((m) => MediaItem.fromJson(m, fallbackType: type))
        .toList();
  }

  Future<List<MediaItem>> fetchGenreCatalog(
    String slug, {
    int skip = 0,
  }) async {
    final extra = skip > 0 ? '/skip=$skip' : '';
    final uri = Uri.parse('$_baseUrl/catalog/movie/tr-genre-$slug$extra.json');

    final data = await _getJson(
      uri,
      timeout: const Duration(seconds: 35),
      retries: 1,
    );
    final rawList = (data['metas'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((m) => MediaItem.fromJson(m, fallbackType: 'movie'))
        .toList();
  }

  Future<List<MediaItem>> fetchBrandCatalog(
    String type,
    String brandSlug, {
    int skip = 0,
  }) async {
    final extra = skip > 0 ? '/skip=$skip' : '';
    final uri =
        Uri.parse('$_baseUrl/catalog/$type/tr-brand-$brandSlug$extra.json');

    final data = await _getJson(
      uri,
      timeout: const Duration(seconds: 35),
      retries: 1,
    );
    final rawList = (data['metas'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((m) => MediaItem.fromJson(m, fallbackType: type))
        .toList();
  }

  Future<MediaItem?> fetchMeta(String type, String id) async {
    final uri =
        Uri.parse('$_baseUrl/meta/$type/${Uri.encodeComponent(id)}.json');
    final data = await _getJson(
      uri,
      timeout: const Duration(seconds: 35),
      retries: 1,
    );
    final meta = data['meta'];
    if (meta is Map<String, dynamic>) {
      return MediaItem.fromJson(meta, fallbackType: type);
    }
    return null;
  }

  Future<List<StreamSource>> fetchStreams(String type, String streamId) async {
    final encodedId = Uri.encodeComponent(streamId);
    final uri = Uri.parse('$_baseUrl/stream/$type/$encodedId.json');
    final data = await _getJson(
      uri,
      timeout: const Duration(seconds: 55),
      retries: 1,
    );
    final rawStreams = (data['streams'] as List?) ?? const [];
    return rawStreams
        .whereType<Map<String, dynamic>>()
        .where((s) => (s['url'] ?? '').toString().isNotEmpty)
        .map((s) {
          final parsed = StreamSource.fromJson(s);
          return StreamSource(
            name: parsed.name,
            url: rewriteStreamUrl(parsed.url),
            title: parsed.title,
            headers: parsed.headers,
            subtitles: parsed.subtitles
                .map(
                  (sub) => SubtitleTrack(
                    id: sub.id,
                    url: rewriteStreamUrl(sub.url),
                    lang: sub.lang,
                  ),
                )
                .toList(),
          );
        })
        .toList();
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 30),
    int retries = 0,
  }) async {
    var attempt = 0;
    while (true) {
      attempt++;
      try {
        final response = await _client.get(uri).timeout(timeout);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          if (attempt <= retries && response.statusCode >= 500) {
            await Future<void>.delayed(const Duration(seconds: 2));
            continue;
          }
          throw ApiException(
            'Sunucu yanıt vermedi (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) return decoded;
        throw const ApiException('Beklenmeyen veri biçimi alındı.');
      } on ApiException {
        rethrow;
      } catch (_) {
        if (attempt <= retries) {
          await Future<void>.delayed(const Duration(seconds: 2));
          continue;
        }
        throw ApiException(
          'Sunucuya bağlanılamadı ($_baseUrl). Sunucu uykudan uyanıyor olabilir, lütfen tekrar deneyin.',
        );
      }
    }
  }
}
