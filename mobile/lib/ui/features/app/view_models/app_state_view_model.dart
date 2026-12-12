import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../data/services/firebase_sync_service.dart';
import '../../../../data/services/offline_download_service.dart';
import '../../../../domain/models/media_item.dart';

/// Shared application state for user session, Google Sign-In, email activation,
/// genre onboarding, Disney+-style Profile PIN, per-series season resume,
/// watchlist, likes, downloads, and cloud sync.
class AppStateViewModel extends ChangeNotifier {
  AppStateViewModel({
    required MovieRepository repository,
    FirebaseSyncService? firebaseSync,
  })  : _repository = repository,
        _firebase = firebaseSync ?? FirebaseSyncService();

  final MovieRepository _repository;
  final FirebaseSyncService _firebase;
  final OfflineDownloadService _downloader = OfflineDownloadService();
  final Map<String, StreamSource> _activeDownloadStreams = {};
  final Set<String> _cancelledDownloads = {};

  bool get isCloudSyncActive => _firebase.isEnabled;

  bool _initialized = false;
  bool get initialized => _initialized;

  UserProfile? _user;
  UserProfile? get user => _user;
  bool get isLoggedIn => _user != null;

  bool _emailVerified = true;
  bool get isEmailVerified => _emailVerified;
  bool get needsEmailVerification =>
      isLoggedIn && _firebase.isEnabled && !_emailVerified;

  bool get needsGenreOnboarding =>
      isLoggedIn && !needsEmailVerification && !(_user?.onboardingCompleted ?? true);

  bool _pinUnlocked = false;
  bool get hasProfilePin => _user?.hasPin ?? false;
  bool get needsPinUnlock =>
      isLoggedIn &&
      !needsEmailVerification &&
      !needsGenreOnboarding &&
      hasProfilePin &&
      !_pinUnlocked;

  List<MediaItem> _watchlist = const [];
  List<MediaItem> get watchlist => _watchlist;

  Set<String> _likedIds = const {};
  Set<String> get likedIds => _likedIds;

  WatchProgress? _continueWatching;
  WatchProgress? get continueWatching => _continueWatching;

  List<WatchProgress> _watchHistory = const [];
  List<WatchProgress> get watchHistory => _watchHistory;

  Map<String, SeriesResumeState> _seriesResume = const {};
  Map<String, SeriesResumeState> get seriesResume => _seriesResume;

  List<DownloadItem> _downloads = const [];
  List<DownloadItem> get downloads => _downloads;

  bool _wifiOnlyDownloads = true;
  bool get wifiOnlyDownloads => _wifiOnlyDownloads;

  String get baseUrl => _repository.baseUrl;

  double get usedStorageGb => _downloads.fold<double>(
        0,
        (sum, d) =>
            sum +
            (d.downloadedBytes > 0
                ? d.downloadedBytes / (1024 * 1024 * 1024)
                : d.sizeGb * d.progress),
      );

  static String hashPin(String pin) {
    return sha256.convert(utf8.encode('movie_plus_pin_v1::$pin')).toString();
  }

  Future<void> initialize() async {
    await _repository.init();
    _user = await _repository.loadUser();
    _watchlist = await _repository.loadWatchlist();
    _likedIds = await _repository.loadLikedIds();
    _continueWatching = await _repository.loadWatchProgress();
    _watchHistory = await _repository.loadWatchHistory();
    if (_watchHistory.isEmpty && _continueWatching != null) {
      _watchHistory = [_continueWatching!];
    }
    _seriesResume = await _repository.loadSeriesResume();
    _downloads = (await _repository.loadDownloads()).map((d) {
      if (d.status == DownloadStatus.downloading) {
        return d.copyWith(status: DownloadStatus.paused);
      }
      return d;
    }).toList();
    _wifiOnlyDownloads = await _repository.loadWifiOnly();

    if (_firebase.isEnabled && _firebase.currentUid != null) {
      _emailVerified = _firebase.isEmailVerified;
      _user = _firebase.currentUserProfile ?? _user;
      await _hydrateFromCloud();
    } else {
      _emailVerified = true;
    }

    _pinUnlocked = !(_user?.hasPin ?? false);
    _initialized = true;
    notifyListeners();
  }

  Future<void> _hydrateFromCloud() async {
    final cloud = await _firebase.loadUserDocument();
    if (cloud == null) return;
    if (cloud.profile != null) {
      _user = cloud.profile;
      await _repository.saveUser(_user!);
    }
    if (cloud.watchlist != null) {
      _watchlist = cloud.watchlist!;
      await _repository.saveWatchlist(_watchlist);
    }
    if (cloud.likedIds != null) {
      _likedIds = cloud.likedIds!;
      await _repository.saveLikedIds(_likedIds);
    }
    if (cloud.continueWatching != null) {
      _continueWatching = cloud.continueWatching;
      await _repository.saveWatchProgress(_continueWatching!);
    }
    if (cloud.seriesResume != null) {
      _seriesResume = cloud.seriesResume!;
      await _repository.saveSeriesResume(_seriesResume);
    }
  }

  Future<void> signIn({
    required String emailOrPhone,
    String? password,
    String? displayName,
    bool isRegister = false,
  }) async {
    final cleaned = emailOrPhone.trim();

    if (_firebase.isEnabled) {
      if (!cleaned.contains('@')) {
        throw Exception('Lütfen geçerli bir e-posta adresi girin.');
      }
      if (password == null || password.length < 6) {
        throw Exception('Şifre en az 6 karakter olmalıdır.');
      }
      _user = isRegister
          ? await _firebase.registerWithEmail(
              email: cleaned,
              password: password,
              displayName: displayName,
            )
          : await _firebase.signInWithEmail(
              email: cleaned,
              password: password,
            );
      _emailVerified = _firebase.isEmailVerified;
      await _repository.saveUser(_user!);
      if (!isRegister) {
        await _hydrateFromCloud();
      }
      _pinUnlocked = !(_user?.hasPin ?? false);
      notifyListeners();
      return;
    }

    final inferredName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : _inferName(cleaned);
    _user = UserProfile(
      name: inferredName,
      email: cleaned.isEmpty ? 'kullanici@movieplus.app' : cleaned,
      isPremium: true,
      onboardingCompleted: !isRegister,
    );
    _emailVerified = true;
    _pinUnlocked = true;
    await _repository.saveUser(_user!);
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    final googleProfile = await _firebase.signInWithGoogle();
    _user = googleProfile;
    _emailVerified = true;
    await _hydrateFromCloud();
    _user ??= googleProfile;
    await _repository.saveUser(_user!);
    _pinUnlocked = !(_user?.hasPin ?? false);
    notifyListeners();
  }

  Future<void> resendVerificationEmail() async {
    await _firebase.sendEmailVerification();
  }

  Future<bool> checkEmailVerified() async {
    final verified = await _firebase.reloadAndCheckVerified();
    _emailVerified = verified;
    notifyListeners();
    return verified;
  }

  Future<void> saveFavoriteGenres(List<String> genres) async {
    if (_user == null) return;
    _user = _user!.copyWith(
      favoriteGenres: genres,
      onboardingCompleted: true,
    );
    await _repository.saveUser(_user!);
    await _firebase.saveUserDocument(profile: _user);
    notifyListeners();
  }

  Future<void> updateAvatar(String avatarId) async {
    if (_user == null) return;
    _user = _user!.copyWith(avatarId: avatarId);
    await _repository.saveUser(_user!);
    await _firebase.saveUserDocument(profile: _user);
    notifyListeners();
  }

  Future<void> updateProfileName(String fullName) async {
    final clean = fullName.trim();
    if (_user == null || clean.isEmpty) return;
    await _firebase.updateDisplayName(clean);
    _user = _user!.copyWith(name: clean);
    await _repository.saveUser(_user!);
    await _firebase.saveUserDocument(profile: _user);
    notifyListeners();
  }

  bool verifyPin(String pin) {
    final expected = _user?.pinHash;
    if (expected == null || expected.isEmpty) {
      _pinUnlocked = true;
      notifyListeners();
      return true;
    }
    final ok = hashPin(pin) == expected;
    if (ok) {
      _pinUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  Future<void> setProfilePin(String? pin) async {
    if (_user == null) return;
    if (pin == null || pin.isEmpty) {
      _user = _user!.copyWith(clearPin: true);
      _pinUnlocked = true;
    } else {
      _user = _user!.copyWith(pinHash: hashPin(pin));
      _pinUnlocked = true;
    }
    await _repository.saveUser(_user!);
    await _firebase.saveUserDocument(profile: _user);
    notifyListeners();
  }

  SeriesResumeState? getSeriesResume(String seriesId) => _seriesResume[seriesId];

  Future<void> saveSeriesResume(String seriesId, EpisodeItem episode) async {
    final next = Map<String, SeriesResumeState>.from(_seriesResume);
    next[seriesId] = SeriesResumeState(
      season: episode.season,
      episode: episode.episode,
      episodeId: episode.id,
    );
    _seriesResume = next;
    await _repository.saveSeriesResume(_seriesResume);
    await _firebase.saveUserDocument(seriesResume: _seriesResume);
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    await _firebase.sendPasswordReset(email);
  }

  Future<void> signOut() async {
    await _firebase.signOut();
    _user = null;
    _emailVerified = true;
    _pinUnlocked = false;
    await _repository.clearUser();
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    await _repository.setBaseUrl(url);
    notifyListeners();
  }

  bool isInWatchlist(String id) => _watchlist.any((item) => item.id == id);

  Future<bool> toggleWatchlist(MediaItem item) async {
    final exists = isInWatchlist(item.id);
    if (exists) {
      _watchlist = _watchlist.where((e) => e.id != item.id).toList();
    } else {
      _watchlist = [item, ..._watchlist];
    }
    await _repository.saveWatchlist(_watchlist);
    await _firebase.saveUserDocument(watchlist: _watchlist);
    notifyListeners();
    return !exists;
  }

  bool isLiked(String id) => _likedIds.contains(id);

  Future<bool> toggleLike(String id) async {
    final next = Set<String>.from(_likedIds);
    final added = next.add(id);
    if (!added) {
      next.remove(id);
    }
    _likedIds = next;
    await _repository.saveLikedIds(_likedIds);
    await _firebase.saveUserDocument(likedIds: _likedIds);
    notifyListeners();
    return added;
  }

  Future<void> saveProgress(WatchProgress progress) async {
    _continueWatching = progress;
    final filtered =
        _watchHistory.where((e) => e.item.id != progress.item.id).toList();
    _watchHistory = [progress, ...filtered].take(25).toList();
    await _repository.saveWatchProgress(progress);
    await _repository.saveWatchHistory(_watchHistory);
    await _firebase.saveUserDocument(continueWatching: progress);
    notifyListeners();
  }

  Future<void> toggleWifiOnly() async {
    _wifiOnlyDownloads = !_wifiOnlyDownloads;
    await _repository.saveWifiOnly(_wifiOnlyDownloads);
    notifyListeners();
  }

  bool isDownloadedOrQueued(String id) =>
      _downloads.any((d) => d.item.id == id && d.status != DownloadStatus.failed);

  DownloadItem? getCompletedDownload(String id) {
    for (final d in _downloads) {
      if (d.item.id == id &&
          d.status == DownloadStatus.completed &&
          d.localPath != null &&
          File(d.localPath!).existsSync()) {
        return d;
      }
    }
    return null;
  }

  Future<void> startDownload(
    MediaItem item, {
    StreamSource? stream,
    EpisodeItem? episode,
  }) async {
    final existingIdx = _downloads.indexWhere((d) => d.item.id == item.id);
    if (existingIdx != -1 &&
        _downloads[existingIdx].status == DownloadStatus.downloading) {
      return;
    }

    final entry = DownloadItem(
      item: item,
      qualityLabel: stream?.cleanLabel ??
          (item.isSeries ? '1080p • Dizi' : '1080p • Çevrimdışı'),
      sizeGb: 0.4,
      progress: 0.01,
      status: DownloadStatus.downloading,
      episodeId: episode?.id,
      episodeLabel: episode?.displayLabel,
      downloadedBytes: 0,
    );

    if (existingIdx != -1) {
      _downloads = List.of(_downloads)..[existingIdx] = entry;
    } else {
      _downloads = [entry, ..._downloads];
    }
    _cancelledDownloads.remove(item.id);
    await _repository.saveDownloads(_downloads);
    notifyListeners();

    unawaited(_executeRealDownload(item, stream: stream, episode: episode));
  }

  Future<void> _executeRealDownload(
    MediaItem item, {
    StreamSource? stream,
    EpisodeItem? episode,
  }) async {
    try {
      var resolvedStream = stream ?? _activeDownloadStreams[item.id];
      if (resolvedStream == null) {
        final streamId = episode?.id ?? item.id;
        final list = await _repository.getStreams(item.type, streamId);
        if (list.isEmpty) {
          throw Exception('İndirilecek video kaynağı bulunamadı.');
        }
        resolvedStream = list.first;
      }
      _activeDownloadStreams[item.id] = resolvedStream;

      final result = await _downloader.downloadStream(
        downloadKey: episode?.id ?? item.id,
        source: resolvedStream,
        isCancelled: () => _cancelledDownloads.contains(item.id),
        onProgress: (ratio, bytes) {
          final idx = _downloads.indexWhere((d) => d.item.id == item.id);
          if (idx == -1) return;
          final current = _downloads[idx];
          if (current.status != DownloadStatus.downloading) return;
          final estGb = bytes > 0 && ratio > 0.02
              ? (bytes / ratio) / (1024 * 1024 * 1024)
              : current.sizeGb;
          _downloads = List.of(_downloads)
            ..[idx] = current.copyWith(
              progress: ratio,
              downloadedBytes: bytes,
              sizeGb: estGb.clamp(0.05, 20.0),
            );
          notifyListeners();
        },
      );

      final idx = _downloads.indexWhere((d) => d.item.id == item.id);
      if (idx == -1) return;
      _downloads = List.of(_downloads)
        ..[idx] = _downloads[idx].copyWith(
          progress: 1.0,
          status: DownloadStatus.completed,
          localPath: result.localPath,
          downloadedBytes: result.totalBytes,
          sizeGb: (result.totalBytes / (1024 * 1024 * 1024)).clamp(0.01, 20.0),
          clearError: true,
        );
      await _repository.saveDownloads(_downloads);
      notifyListeners();
    } catch (e) {
      final idx = _downloads.indexWhere((d) => d.item.id == item.id);
      if (idx == -1) return;
      if (_cancelledDownloads.contains(item.id)) {
        _downloads = List.of(_downloads)
          ..[idx] = _downloads[idx].copyWith(status: DownloadStatus.paused);
      } else {
        _downloads = List.of(_downloads)
          ..[idx] = _downloads[idx].copyWith(
            status: DownloadStatus.failed,
            errorMessage: e.toString().replaceFirst('Exception: ', ''),
          );
      }
      await _repository.saveDownloads(_downloads);
      notifyListeners();
    }
  }

  void togglePauseDownload(String id) {
    final idx = _downloads.indexWhere((d) => d.item.id == id);
    if (idx == -1) return;
    final current = _downloads[idx];
    if (current.status == DownloadStatus.completed) return;

    if (current.status == DownloadStatus.downloading) {
      _cancelledDownloads.add(id);
      _downloads = List.of(_downloads)
        ..[idx] = current.copyWith(status: DownloadStatus.paused);
      _repository.saveDownloads(_downloads);
      notifyListeners();
    } else {
      _cancelledDownloads.remove(id);
      _downloads = List.of(_downloads)
        ..[idx] = current.copyWith(
          status: DownloadStatus.downloading,
          clearError: true,
        );
      _repository.saveDownloads(_downloads);
      notifyListeners();
      unawaited(
        _executeRealDownload(
          current.item,
          stream: _activeDownloadStreams[id],
        ),
      );
    }
  }

  Future<void> removeDownload(String id) async {
    _cancelledDownloads.add(id);
    _activeDownloadStreams.remove(id);
    final target = _downloads.where((d) => d.item.id == id).firstOrNull;
    if (target != null) {
      await _downloader.deleteLocalMedia(target.localPath);
    }
    _downloads = _downloads.where((d) => d.item.id != id).toList();
    await _repository.saveDownloads(_downloads);
    notifyListeners();
  }

  String _inferName(String raw) {
    if (raw.contains('@')) {
      final local = raw.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
      if (local.isNotEmpty) {
        return local
            .split(' ')
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
            .join(' ');
      }
    }
    return 'Emre Arslan';
  }

  @override
  void dispose() {
    _cancelledDownloads.addAll(_downloads.map((d) => d.item.id));
    super.dispose();
  }
}
