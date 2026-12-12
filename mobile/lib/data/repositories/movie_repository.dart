import '../../domain/models/media_item.dart';
import '../services/local_storage_service.dart';
import '../services/movie_api_service.dart';

/// Single source of truth combining live API requests, in-memory metadata caching,
/// and local persistence.
class MovieRepository {
  MovieRepository({
    required MovieApiService apiService,
    required LocalStorageService storageService,
  })  : _api = apiService,
        _storage = storageService;

  final MovieApiService _api;
  final LocalStorageService _storage;

  final Map<String, MediaItem> _metaCache = {};
  final Map<String, Future<MediaItem>> _inFlightMeta = {};
  final Map<String, List<StreamSource>> _streamCache = {};
  final Map<String, List<MediaItem>> _brandCache = {};

  String get baseUrl => _api.baseUrl;

  Future<void> init() async {
    final savedUrl = await _storage.loadBaseUrl();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      final isLegacyLocal = savedUrl.contains('10.0.2.2:7000') ||
          savedUrl.contains('192.168.') ||
          savedUrl.contains('127.0.0.1:7000') ||
          savedUrl.contains('localhost:7000');
      if (isLegacyLocal && MovieApiService.defaultBaseUrl.startsWith('https://')) {
        await _storage.saveBaseUrl(MovieApiService.defaultBaseUrl);
        _api.updateBaseUrl(MovieApiService.defaultBaseUrl);
      } else {
        _api.updateBaseUrl(savedUrl);
      }
    }
  }

  Future<void> setBaseUrl(String url) async {
    _api.updateBaseUrl(url);
    await _storage.saveBaseUrl(_api.baseUrl);
    _metaCache.clear();
    _streamCache.clear();
  }

  Future<({List<MediaItem> movies, List<MediaItem> series})> getHomeCatalog({
    int skip = 0,
  }) async {
    final results = await Future.wait([
      _api.fetchCatalog('movie', skip: skip),
      _api.fetchCatalog('series', skip: skip),
    ]);
    return (movies: results[0], series: results[1]);
  }

  Future<List<MediaItem>> getGenreCatalog(String slug, {int skip = 0}) {
    return _api.fetchGenreCatalog(slug, skip: skip);
  }

  Future<List<MediaItem>> getBrandCatalog(String brandSlug, {int skip = 0}) async {
    final cacheKey = '$brandSlug::$skip';
    final cached = _brandCache[cacheKey];
    if (cached != null && cached.isNotEmpty) return cached;

    final results = await Future.wait([
      _api.fetchBrandCatalog('movie', brandSlug, skip: skip).catchError((_) => <MediaItem>[]),
      _api.fetchBrandCatalog('series', brandSlug, skip: skip).catchError((_) => <MediaItem>[]),
    ]);
    final out = <MediaItem>[];
    final seen = <String>{};
    final maxLen = results[0].length > results[1].length
        ? results[0].length
        : results[1].length;
    for (var i = 0; i < maxLen; i++) {
      if (i < results[0].length && seen.add(results[0][i].id)) {
        out.add(results[0][i]);
      }
      if (i < results[1].length && seen.add(results[1][i].id)) {
        out.add(results[1][i]);
      }
    }
    if (out.isNotEmpty) {
      _brandCache[cacheKey] = out;
    }
    return out;
  }

  Future<List<MediaItem>> search(String query, {int skip = 0}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final results = await Future.wait([
      _api.fetchCatalog('movie', skip: skip, searchQuery: trimmed),
      _api.fetchCatalog('series', skip: skip, searchQuery: trimmed),
    ]);

    final isImdb = RegExp(r'^tt\d{7,8}$').hasMatch(trimmed);
    final term = trimmed.toLowerCase();
    final seen = <String>{};
    final merged = <MediaItem>[];

    for (final item in [...results[0], ...results[1]]) {
      if (seen.contains(item.id)) continue;
      if (isImdb || item.cleanName.toLowerCase().contains(term)) {
        seen.add(item.id);
        merged.add(item);
      }
    }
    return merged;
  }

  Future<MediaItem> getDetails(MediaItem item) async {
    final cached = _metaCache[item.id];
    if (cached != null && (!cached.isSeries || cached.videos.isNotEmpty)) {
      return cached;
    }

    final pending = _inFlightMeta[item.id];
    if (pending != null) return pending;

    final future = _fetchAndResolveDetails(item);
    _inFlightMeta[item.id] = future;
    try {
      return await future;
    } finally {
      _inFlightMeta.remove(item.id);
    }
  }

  Future<MediaItem> _fetchAndResolveDetails(MediaItem item) async {
    MediaItem current = item;
    try {
      final fetched = await _api.fetchMeta(item.type, item.id);
      if (fetched != null) {
        current = item.copyWith(
          name: fetched.name.isNotEmpty ? fetched.name : item.name,
          poster: (fetched.poster != null && fetched.poster!.isNotEmpty)
              ? fetched.poster
              : item.poster,
          background: fetched.background ?? item.background,
          description: fetched.description ?? item.description,
          releaseInfo: fetched.releaseInfo ?? item.releaseInfo,
          imdbRating: fetched.imdbRating ?? item.imdbRating,
          runtime: fetched.runtime ?? item.runtime,
          genres: fetched.genres.isNotEmpty ? fetched.genres : item.genres,
          director: fetched.director ?? item.director,
          cast: fetched.cast.isNotEmpty ? fetched.cast : item.cast,
          videos: fetched.videos.isNotEmpty ? fetched.videos : item.videos,
        );
      }
    } catch (_) {
      // Continue to fallback below for series if needed.
    }

    // If a series returned 0 episodes from its primary catalog card, search other
    // active series entries with the same title and adopt their episode list.
    if (current.isSeries && current.videos.isEmpty) {
      try {
        final targetName = current.cleanName.toLowerCase();
        final candidates = await _api.fetchCatalog(
          'series',
          searchQuery: current.cleanName,
        );
        for (final alt in candidates) {
          if (alt.id == current.id) continue;
          if (!alt.cleanName.toLowerCase().contains(targetName) &&
              !targetName.contains(alt.cleanName.toLowerCase())) {
            continue;
          }
          final altMeta = await _api.fetchMeta('series', alt.id);
          if (altMeta != null && altMeta.videos.isNotEmpty) {
            current = current.copyWith(
              videos: altMeta.videos,
              description: (current.description == null ||
                      current.description!.isEmpty)
                  ? altMeta.description
                  : current.description,
            );
            break;
          }
        }
      } catch (_) {
        // Ignore fallback search failure.
      }
    }

    if (!current.isSeries || current.videos.isNotEmpty) {
      _metaCache[item.id] = current;
    }
    return current;
  }

  Future<List<StreamSource>> getStreams(String type, String streamId) async {
    final key = '$type::$streamId';
    final cached = _streamCache[key];
    if (cached != null && cached.isNotEmpty) return cached;

    final streams = await _api.fetchStreams(type, streamId);
    if (streams.isNotEmpty) {
      _streamCache[key] = streams;
    }
    return streams;
  }

  // --- Local state delegation ---
  Future<UserProfile?> loadUser() => _storage.loadUser();
  Future<void> saveUser(UserProfile user) => _storage.saveUser(user);
  Future<void> clearUser() => _storage.clearUser();

  Future<List<MediaItem>> loadWatchlist() => _storage.loadWatchlist();
  Future<void> saveWatchlist(List<MediaItem> items) => _storage.saveWatchlist(items);

  Future<WatchProgress?> loadWatchProgress() => _storage.loadWatchProgress();
  Future<void> saveWatchProgress(WatchProgress progress) =>
      _storage.saveWatchProgress(progress);

  Future<List<WatchProgress>> loadWatchHistory() => _storage.loadWatchHistory();
  Future<void> saveWatchHistory(List<WatchProgress> items) =>
      _storage.saveWatchHistory(items);

  Future<List<DownloadItem>> loadDownloads() => _storage.loadDownloads();
  Future<void> saveDownloads(List<DownloadItem> items) =>
      _storage.saveDownloads(items);

  Future<bool> loadWifiOnly() => _storage.loadWifiOnly();
  Future<void> saveWifiOnly(bool value) => _storage.saveWifiOnly(value);

  Future<Set<String>> loadLikedIds() => _storage.loadLikedIds();
  Future<void> saveLikedIds(Set<String> ids) => _storage.saveLikedIds(ids);

  Future<Map<String, SeriesResumeState>> loadSeriesResume() =>
      _storage.loadSeriesResume();
  Future<void> saveSeriesResume(Map<String, SeriesResumeState> map) =>
      _storage.saveSeriesResume(map);
}
