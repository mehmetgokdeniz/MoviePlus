import 'package:flutter/foundation.dart';

@immutable
class BrandItem {
  const BrandItem({required this.name, required this.slug, required this.tagline});

  final String name;
  final String slug;
  final String tagline;

  static const List<BrandItem> all = [
    BrandItem(name: 'Marvel', slug: 'marvel', tagline: 'Süper Kahraman'),
    BrandItem(name: 'Anime', slug: 'anime', tagline: 'Japonya'),
    BrandItem(name: 'Disney', slug: 'disney', tagline: 'Pixar & Star Wars'),
    BrandItem(name: 'DC', slug: 'dc', tagline: 'Gotham & Adalet'),
  ];
}

@immutable
class GenreItem {
  const GenreItem({required this.name, required this.slug});

  final String name;
  final String slug;

  /// Canonical genres matching `Api/public/index.html`.
  static const List<GenreItem> all = [
    GenreItem(name: 'Komedi', slug: 'komedi-izle-2'),
    GenreItem(name: 'Romantik', slug: 'romantik-izle-1'),
    GenreItem(name: 'Korku', slug: 'korku-izle-2'),
    GenreItem(name: 'Gerilim', slug: 'gerilim-izle-1'),
    GenreItem(name: 'Aksiyon', slug: 'aksiyon-izle-1'),
    GenreItem(name: 'Dram', slug: 'dram-izle-2'),
    GenreItem(name: 'Bilim Kurgu', slug: 'bilim-kurgu-izle'),
    GenreItem(name: 'Macera', slug: 'macera-izle'),
    GenreItem(name: 'Animasyon', slug: 'animasyon-izle'),
    GenreItem(name: 'Suç', slug: 'suc-izle'),
    GenreItem(name: 'Fantastik', slug: 'fantastik-izle'),
    GenreItem(name: 'Gizem', slug: 'gizem-izle'),
    GenreItem(name: 'Aile', slug: 'aile-izle-1'),
    GenreItem(name: 'Belgesel', slug: 'belgesel-izle'),
    GenreItem(name: 'Biyografi', slug: 'biyografi-izle-1'),
    GenreItem(name: 'Gençlik', slug: 'genclik-izle'),
    GenreItem(name: 'Savaş', slug: 'savas-izle'),
    GenreItem(name: 'Tarih', slug: 'tarih-izle-1'),
    GenreItem(name: 'Western', slug: 'western-izle'),
    GenreItem(name: 'Müzik', slug: 'muzik'),
    GenreItem(name: 'Spor', slug: 'spor'),
  ];

  /// Default 4 quick categories shown on Ana Sayfa (matching Stitch UI).
  static const List<GenreItem> featured = [
    GenreItem(name: 'Komedi', slug: 'komedi-izle-2'),
    GenreItem(name: 'Romantik', slug: 'romantik-izle-1'),
    GenreItem(name: 'Korku', slug: 'korku-izle-2'),
    GenreItem(name: 'Gerilim', slug: 'gerilim-izle-1'),
  ];
}

@immutable
class EpisodeItem {
  const EpisodeItem({
    required this.id,
    required this.season,
    required this.episode,
    this.title,
    this.thumbnail,
  });

  final String id;
  final int season;
  final int episode;
  final String? title;
  final String? thumbnail;

  String get displayLabel => 'Sezon $season - Bölüm $episode';

  factory EpisodeItem.fromJson(Map<String, dynamic> json) {
    return EpisodeItem(
      id: (json['id'] ?? '').toString(),
      season: int.tryParse('${json['season'] ?? 1}') ?? 1,
      episode: int.tryParse('${json['episode'] ?? 1}') ?? 1,
      title: json['title']?.toString(),
      thumbnail: json['thumbnail']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'season': season,
        'episode': episode,
        if (title != null) 'title': title,
        if (thumbnail != null) 'thumbnail': thumbnail,
      };
}

@immutable
class MediaItem {
  const MediaItem({
    required this.id,
    required this.type,
    required this.name,
    this.poster,
    this.background,
    this.description,
    this.releaseInfo,
    this.imdbRating,
    this.runtime,
    this.genres = const [],
    this.director,
    this.cast = const [],
    this.videos = const [],
  });

  final String id;
  final String type; // 'movie' | 'series'
  final String name;
  final String? poster;
  final String? background;
  final String? description;
  final String? releaseInfo;
  final String? imdbRating;
  final String? runtime;
  final List<String> genres;
  final String? director;
  final List<String> cast;
  final List<EpisodeItem> videos;

  bool get isSeries => type == 'series';

  String get cleanName => name.replaceAll(RegExp(r'\s+Poster$'), '').trim();

  String get cardSubtitle {
    final parts = <String>[];
    if (genres.isNotEmpty) {
      parts.add(genres.first);
    } else {
      parts.add(isSeries ? 'Dizi' : 'Film');
    }
    if (imdbRating != null && imdbRating!.isNotEmpty) {
      parts.add(imdbRating!);
    } else if (releaseInfo != null && releaseInfo!.isNotEmpty) {
      parts.add(releaseInfo!);
    }
    return parts.join(' • ');
  }

  String get detailMetaLine {
    final parts = <String>[];
    if (genres.isNotEmpty) {
      parts.addAll(genres.take(2));
    } else {
      parts.add(isSeries ? 'Dizi' : 'Film');
    }
    if (releaseInfo != null && releaseInfo!.isNotEmpty) {
      parts.add(releaseInfo!);
    }
    return parts.join(' • ');
  }

  String get formattedRating =>
      (imdbRating != null && imdbRating!.isNotEmpty) ? '$imdbRating / 10' : '8.4 / 10';

  String get formattedRuntime {
    if (runtime != null && runtime!.isNotEmpty) return runtime!;
    if (isSeries && videos.isNotEmpty) {
      final seasons = videos.map((v) => v.season).toSet().length;
      return '$seasons Sezon';
    }
    return isSeries ? 'Dizi' : '2s 05dk';
  }

  MediaItem copyWith({
    String? id,
    String? type,
    String? name,
    String? poster,
    String? background,
    String? description,
    String? releaseInfo,
    String? imdbRating,
    String? runtime,
    List<String>? genres,
    String? director,
    List<String>? cast,
    List<EpisodeItem>? videos,
  }) {
    return MediaItem(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      poster: poster ?? this.poster,
      background: background ?? this.background,
      description: description ?? this.description,
      releaseInfo: releaseInfo ?? this.releaseInfo,
      imdbRating: imdbRating ?? this.imdbRating,
      runtime: runtime ?? this.runtime,
      genres: genres ?? this.genres,
      director: director ?? this.director,
      cast: cast ?? this.cast,
      videos: videos ?? this.videos,
    );
  }

  factory MediaItem.fromJson(Map<String, dynamic> json, {String? fallbackType}) {
    final rawGenres = json['genres'];
    final genres = rawGenres is List
        ? rawGenres.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final rawDirector = json['director'];
    String? director;
    if (rawDirector is List && rawDirector.isNotEmpty) {
      director = rawDirector.map((e) => e.toString()).join(', ');
    } else if (rawDirector is String && rawDirector.isNotEmpty) {
      director = rawDirector;
    }

    final rawCast = json['cast'];
    final cast = rawCast is List
        ? rawCast.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final rawVideos = json['videos'];
    final videos = rawVideos is List
        ? rawVideos
            .whereType<Map<String, dynamic>>()
            .map(EpisodeItem.fromJson)
            .toList()
        : <EpisodeItem>[];

    return MediaItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? fallbackType ?? 'movie').toString(),
      name: (json['name'] ?? 'Başlıksız').toString(),
      poster: json['poster']?.toString(),
      background: json['background']?.toString(),
      description: json['description']?.toString(),
      releaseInfo: json['releaseInfo']?.toString(),
      imdbRating: json['imdbRating']?.toString(),
      runtime: json['runtime']?.toString(),
      genres: genres,
      director: director,
      cast: cast,
      videos: videos,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        if (poster != null) 'poster': poster,
        if (background != null) 'background': background,
        if (description != null) 'description': description,
        if (releaseInfo != null) 'releaseInfo': releaseInfo,
        if (imdbRating != null) 'imdbRating': imdbRating,
        if (runtime != null) 'runtime': runtime,
        'genres': genres,
        if (director != null) 'director': director,
        'cast': cast,
        'videos': videos.map((v) => v.toJson()).toList(),
      };
}

@immutable
class SubtitleTrack {
  const SubtitleTrack({
    required this.id,
    required this.url,
    required this.lang,
  });

  final String id;
  final String url;
  final String lang;

  factory SubtitleTrack.fromJson(Map<String, dynamic> json) {
    return SubtitleTrack(
      id: (json['id'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      lang: (json['lang'] ?? 'tr').toString(),
    );
  }
}

@immutable
class StreamSource {
  const StreamSource({
    required this.name,
    required this.url,
    this.title,
    this.subtitles = const [],
    this.headers = const {},
  });

  final String name;
  final String url;
  final String? title;
  final List<SubtitleTrack> subtitles;
  final Map<String, String> headers;

  String get cleanLabel => name
      .replaceAll('🇹🇷 ', '')
      .replaceAll('💬 ', '')
      .replaceAll('\n', ' • ')
      .trim();

  bool get isHls {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') || lower.contains('/proxy/hls');
  }

  factory StreamSource.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['subtitles'];
    final subs = rawSubs is List
        ? rawSubs
            .whereType<Map<String, dynamic>>()
            .map(SubtitleTrack.fromJson)
            .toList()
        : <SubtitleTrack>[];

    final parsedHeaders = <String, String>{};
    final hints = json['behaviorHints'];
    if (hints is Map<String, dynamic>) {
      final proxyHeaders = hints['proxyHeaders'];
      if (proxyHeaders is Map<String, dynamic>) {
        final reqHeaders = proxyHeaders['request'];
        if (reqHeaders is Map) {
          for (final entry in reqHeaders.entries) {
            parsedHeaders[entry.key.toString()] = entry.value.toString();
          }
        }
      }
    }

    return StreamSource(
      name: (json['name'] ?? 'Kaynak').toString(),
      url: (json['url'] ?? '').toString(),
      title: json['title']?.toString(),
      subtitles: subs,
      headers: parsedHeaders,
    );
  }
}

@immutable
class WatchProgress {
  const WatchProgress({
    required this.item,
    required this.positionSeconds,
    required this.durationSeconds,
    this.episodeId,
    this.episodeLabel,
  });

  final MediaItem item;
  final int positionSeconds;
  final int durationSeconds;
  final String? episodeId;
  final String? episodeLabel;

  double get ratio =>
      durationSeconds > 0 ? (positionSeconds / durationSeconds).clamp(0.0, 1.0) : 0.0;

  String get summaryText {
    final watchedMin = (positionSeconds / 60).round();
    final remainingMin = ((durationSeconds - positionSeconds).clamp(0, durationSeconds) / 60).round();
    String fmt(int mins) {
      final h = mins ~/ 60;
      final m = mins % 60;
      return h > 0 ? '${h}s ${m}dk' : '${m}dk';
    }

    return '${fmt(watchedMin)} izlendi • ${fmt(remainingMin)} kaldı';
  }

  factory WatchProgress.fromJson(Map<String, dynamic> json) {
    return WatchProgress(
      item: MediaItem.fromJson(json['item'] as Map<String, dynamic>),
      positionSeconds: (json['positionSeconds'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      episodeId: json['episodeId']?.toString(),
      episodeLabel: json['episodeLabel']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'positionSeconds': positionSeconds,
        'durationSeconds': durationSeconds,
        if (episodeId != null) 'episodeId': episodeId,
        if (episodeLabel != null) 'episodeLabel': episodeLabel,
      };
}

enum DownloadStatus { downloading, paused, completed, failed }

@immutable
class DownloadItem {
  const DownloadItem({
    required this.item,
    required this.qualityLabel,
    required this.sizeGb,
    required this.progress,
    required this.status,
    this.localPath,
    this.episodeId,
    this.episodeLabel,
    this.downloadedBytes = 0,
    this.errorMessage,
  });

  final MediaItem item;
  final String qualityLabel;
  final double sizeGb;
  final double progress; // 0.0 - 1.0
  final DownloadStatus status;
  final String? localPath;
  final String? episodeId;
  final String? episodeLabel;
  final int downloadedBytes;
  final String? errorMessage;

  String get formattedSize {
    if (downloadedBytes > 0) {
      final mb = downloadedBytes / (1024 * 1024);
      if (mb >= 1024) {
        return '${(mb / 1024).toStringAsFixed(2)} GB';
      }
      return '${mb.toStringAsFixed(0)} MB';
    }
    return '${sizeGb.toStringAsFixed(1)} GB';
  }

  DownloadItem copyWith({
    double? progress,
    DownloadStatus? status,
    double? sizeGb,
    String? localPath,
    int? downloadedBytes,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DownloadItem(
      item: item,
      qualityLabel: qualityLabel,
      sizeGb: sizeGb ?? this.sizeGb,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      localPath: localPath ?? this.localPath,
      episodeId: episodeId,
      episodeLabel: episodeLabel,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  factory DownloadItem.fromJson(Map<String, dynamic> json) {
    final statusName = (json['status'] ?? 'completed').toString();
    final status = DownloadStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => DownloadStatus.completed,
    );
    return DownloadItem(
      item: MediaItem.fromJson(json['item'] as Map<String, dynamic>),
      qualityLabel: (json['qualityLabel'] ?? '1080p').toString(),
      sizeGb: (json['sizeGb'] as num?)?.toDouble() ?? 0.5,
      progress: (json['progress'] as num?)?.toDouble() ?? 1.0,
      status: status,
      localPath: json['localPath']?.toString(),
      episodeId: json['episodeId']?.toString(),
      episodeLabel: json['episodeLabel']?.toString(),
      downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
      errorMessage: json['errorMessage']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'qualityLabel': qualityLabel,
        'sizeGb': sizeGb,
        'progress': progress,
        'status': status.name,
        if (localPath != null) 'localPath': localPath,
        if (episodeId != null) 'episodeId': episodeId,
        if (episodeLabel != null) 'episodeLabel': episodeLabel,
        'downloadedBytes': downloadedBytes,
        if (errorMessage != null) 'errorMessage': errorMessage,
      };
}

@immutable
class SeriesResumeState {
  const SeriesResumeState({
    required this.season,
    required this.episode,
    required this.episodeId,
  });

  final int season;
  final int episode;
  final String episodeId;

  factory SeriesResumeState.fromJson(Map<String, dynamic> json) {
    return SeriesResumeState(
      season: (json['season'] as num?)?.toInt() ?? 1,
      episode: (json['episode'] as num?)?.toInt() ?? 1,
      episodeId: (json['episodeId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'season': season,
        'episode': episode,
        'episodeId': episodeId,
      };
}

@immutable
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    this.isPremium = true,
    this.favoriteGenres = const [],
    this.pinHash,
    this.onboardingCompleted = false,
    this.avatarId = 'samurai',
  });

  final String name;
  final String email;
  final bool isPremium;
  final List<String> favoriteGenres;
  final String? pinHash;
  final bool onboardingCompleted;
  final String avatarId;

  bool get hasPin => pinHash != null && pinHash!.isNotEmpty;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M+';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? email,
    bool? isPremium,
    List<String>? favoriteGenres,
    String? pinHash,
    bool clearPin = false,
    bool? onboardingCompleted,
    String? avatarId,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      isPremium: isPremium ?? this.isPremium,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      pinHash: clearPin ? null : (pinHash ?? this.pinHash),
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawFav = json['favoriteGenres'];
    final favs = rawFav is List
        ? rawFav.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    return UserProfile(
      name: (json['name'] ?? 'Emre Arslan').toString(),
      email: (json['email'] ?? 'emre@movieplus.app').toString(),
      isPremium: json['isPremium'] != false,
      favoriteGenres: favs,
      pinHash: json['pinHash']?.toString(),
      onboardingCompleted: json['onboardingCompleted'] == true || favs.isNotEmpty,
      avatarId: (json['avatarId'] ?? 'hero').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'isPremium': isPremium,
        'favoriteGenres': favoriteGenres,
        if (pinHash != null) 'pinHash': pinHash,
        'onboardingCompleted': onboardingCompleted,
        'avatarId': avatarId,
      };
}
