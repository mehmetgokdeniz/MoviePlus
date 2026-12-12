import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/media_item.dart';

/// Persists watchlist, watch progress, downloads, settings, and user session locally.
class LocalStorageService {
  static const _keyBaseUrl = 'movie_plus_base_url';
  static const _keyUser = 'movie_plus_user';
  static const _keyWatchlist = 'movie_plus_watchlist';
  static const _keyProgress = 'movie_plus_watch_progress';
  static const _keyWatchHistory = 'movie_plus_watch_history';
  static const _keyDownloads = 'movie_plus_downloads';
  static const _keyWifiOnly = 'movie_plus_wifi_only';
  static const _keyLikedIds = 'movie_plus_liked_ids';
  static const _keySeriesResume = 'movie_plus_series_resume';

  Future<String?> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyBaseUrl);
  }

  Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, url);
  }

  Future<UserProfile?> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(UserProfile user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUser);
  }

  Future<List<MediaItem>> loadWatchlist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyWatchlist);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(MediaItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWatchlist(List<MediaItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyWatchlist,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<WatchProgress?> loadWatchProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyProgress);
    if (raw == null || raw.isEmpty) return null;
    try {
      return WatchProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWatchProgress(WatchProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProgress, jsonEncode(progress.toJson()));
  }

  Future<List<WatchProgress>> loadWatchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyWatchHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(WatchProgress.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWatchHistory(List<WatchProgress> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyWatchHistory,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<DownloadItem>> loadDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyDownloads);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(DownloadItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDownloads(List<DownloadItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyDownloads,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<bool> loadWifiOnly() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyWifiOnly) ?? true;
  }

  Future<void> saveWifiOnly(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyWifiOnly, value);
  }

  Future<Set<String>> loadLikedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_keyLikedIds) ?? const []).toSet();
  }

  Future<void> saveLikedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyLikedIds, ids.toList());
  }

  Future<Map<String, SeriesResumeState>> loadSeriesResume() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySeriesResume);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final out = <String, SeriesResumeState>{};
      decoded.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          out[k] = SeriesResumeState.fromJson(v);
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveSeriesResume(Map<String, SeriesResumeState> map) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = map.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_keySeriesResume, jsonEncode(encoded));
  }
}
