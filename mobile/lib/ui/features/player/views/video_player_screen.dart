import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../data/services/offline_download_service.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/movie_poster_card.dart';
import '../../app/view_models/app_state_view_model.dart';
import '../../home/view_models/home_view_model.dart';
import '../view_models/player_view_model.dart';

/// 1-to-1 Flutter implementation of `stitch_movie_ticket_app_ui/video_oynat_c_movie/code.html`
/// backed by real HLS video playback via `video_player`.
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.item,
    this.initialEpisode,
    this.startPositionSeconds = 0,
    this.localFilePath,
    required this.onOpenDownloads,
  });

  final MediaItem item;
  final EpisodeItem? initialEpisode;
  final int startPositionSeconds;
  final String? localFilePath;
  final VoidCallback onOpenDownloads;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with WidgetsBindingObserver {
  late final PlayerViewModel _viewModel;
  VideoPlayerController? _controller;
  bool _showOverlay = true;
  bool _isFullscreen = false;
  bool _playerError = false;
  bool _subtitlesEnabled = true;
  bool _isDisposed = false;
  int _initSeq = 0;
  String? _loadedUrl;
  int _selectedSeason = 1;
  String? _lastSavedEpisodeId;
  int _lastProgressSavedSec = -10;
  final OfflineMediaServer _offlineServer = OfflineMediaServer();
  bool _isPlayingOffline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final appState = context.read<AppStateViewModel>();
    final savedResume = appState.getSeriesResume(widget.item.id);
    EpisodeItem? resolvedInitial = widget.initialEpisode;
    if (resolvedInitial == null &&
        widget.item.isSeries &&
        savedResume != null &&
        widget.item.videos.isNotEmpty) {
      resolvedInitial = widget.item.videos
              .where((v) => v.id == savedResume.episodeId)
              .firstOrNull ??
          widget.item.videos
              .where((v) => v.season == savedResume.season)
              .firstOrNull;
    }
    _selectedSeason =
        resolvedInitial?.season ?? savedResume?.season ?? 1;
    _viewModel = PlayerViewModel(
      repository: context.read<MovieRepository>(),
      item: widget.item,
      initialEpisode: resolvedInitial,
    );
    _viewModel.addListener(_onViewModelChanged);

    final offlinePath = widget.localFilePath ??
        appState.getCompletedDownload(widget.item.id)?.localPath;
    if (offlinePath != null && File(offlinePath).existsSync()) {
      _isPlayingOffline = true;
      _initOfflineController(offlinePath);
    } else {
      _viewModel.load();
    }
  }

  Future<void> _initOfflineController(String localPath) async {
    if (_isDisposed) return;
    final seq = ++_initSeq;
    _playerError = false;
    VideoPlayerController? controller;
    try {
      if (localPath.toLowerCase().endsWith('.m3u8')) {
        final localUrl = await _offlineServer.start(localPath);
        controller = VideoPlayerController.networkUrl(
          Uri.parse(localUrl),
          formatHint: VideoFormat.hls,
        );
      } else {
        controller = VideoPlayerController.file(File(localPath));
      }
      await controller.initialize();
      if (_isDisposed || !mounted || seq != _initSeq) {
        await controller.pause();
        await controller.dispose();
        return;
      }
      if (widget.startPositionSeconds > 0 &&
          controller.value.duration.inSeconds > widget.startPositionSeconds) {
        await controller.seekTo(Duration(seconds: widget.startPositionSeconds));
      }
      controller.addListener(_onPlayerTick);
      await controller.play();
      if (_isDisposed || !mounted || seq != _initSeq) {
        controller.removeListener(_onPlayerTick);
        await controller.pause();
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
      });
      _saveCurrentProgress(force: true);
    } catch (_) {
      try {
        await controller?.dispose();
      } catch (_) {}
      if (!_isDisposed && mounted) {
        _isPlayingOffline = false;
        _viewModel.load();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveCurrentProgress(force: true);
      _controller?.pause();
    }
  }

  Future<void> _stopAndReleaseController() async {
    _saveCurrentProgress(force: true);
    _initSeq++;
    final c = _controller;
    _controller = null;
    if (c != null) {
      c.removeListener(_onPlayerTick);
      try {
        await c.setVolume(0);
        await c.pause();
      } catch (_) {}
      try {
        await c.dispose();
      } catch (_) {}
    }
    await _offlineServer.stop();
  }

  static const String _defaultUa =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  final Set<int> _failedStreamIndices = <int>{};

  void _onViewModelChanged() {
    if (_isDisposed) return;
    final ep = _viewModel.activeEpisode;
    if (_viewModel.item.isSeries &&
        ep != null &&
        ep.id != _lastSavedEpisodeId) {
      _lastSavedEpisodeId = ep.id;
      if (_selectedSeason != ep.season && mounted) {
        setState(() => _selectedSeason = ep.season);
      }
      if (mounted) {
        context
            .read<AppStateViewModel>()
            .saveSeriesResume(_viewModel.item.id, ep);
      }
    }
    if (_viewModel.isLoading) {
      _failedStreamIndices.clear();
      return;
    }
    final active = _viewModel.activeStream;
    if (active != null && active.url.isNotEmpty && active.url != _loadedUrl) {
      _initVideoController(active);
    }
  }

  List<int> _seasonsOf(MediaItem item) {
    final set = item.videos.map((v) => v.season).toSet().toList()..sort();
    return set.isEmpty ? [1] : set;
  }

  void _showPlayerSeasonPicker(MediaItem item, List<int> seasons, int activeSeason) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              AppSpacing.gutterLg,
              AppSpacing.pageMargin,
              AppSpacing.gutterXl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outline,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.gutterLg),
                Text('Sezon Seç', style: AppTypography.headlineMd()),
                const SizedBox(height: AppSpacing.gutterMd),
                ...seasons.map((season) {
                  final active = season == activeSeason;
                  final count =
                      item.videos.where((v) => v.season == season).length;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '$season. Sezon',
                      style: AppTypography.titleMd(
                        color: active ? AppColors.primary : AppColors.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      '$count Bölüm',
                      style: AppTypography.labelMd(
                        color: AppColors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                    trailing: active
                        ? AppIcons.check(size: 18, color: AppColors.primary)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _selectedSeason = season);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _initVideoController(StreamSource source) async {
    if (_isDisposed) return;
    final seq = ++_initSeq;
    final url = source.url;
    _loadedUrl = url;
    _playerError = false;

    final old = _controller;
    _controller = null;
    if (mounted) setState(() {});
    if (old != null) {
      old.removeListener(_onPlayerTick);
      try {
        await old.pause();
        await old.dispose();
      } catch (_) {}
    }

    if (_isDisposed || seq != _initSeq) return;

    VideoPlayerController? controller;
    try {
      final headers = <String, String>{
        'User-Agent': _defaultUa,
        ...source.headers,
      };
      controller = VideoPlayerController.networkUrl(
        Uri.parse(url),
        formatHint: source.isHls ? VideoFormat.hls : null,
        httpHeaders: headers,
      );
      await controller.initialize();
      if (_isDisposed || !mounted || seq != _initSeq) {
        await controller.pause();
        await controller.dispose();
        return;
      }
      if (widget.startPositionSeconds > 0 &&
          controller.value.duration.inSeconds > widget.startPositionSeconds) {
        await controller.seekTo(Duration(seconds: widget.startPositionSeconds));
      }
      if (_isDisposed || !mounted || seq != _initSeq) {
        await controller.pause();
        await controller.dispose();
        return;
      }
      controller.addListener(_onPlayerTick);
      await controller.play();
      if (_isDisposed || !mounted || seq != _initSeq) {
        controller.removeListener(_onPlayerTick);
        await controller.pause();
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
      });
      _saveCurrentProgress(force: true);
    } catch (_) {
      try {
        await controller?.dispose();
      } catch (_) {}
      if (!_isDisposed && seq == _initSeq) {
        _tryFallbackOrFail();
      }
    }
  }

  void _tryFallbackOrFail() {
    if (!mounted) return;
    _failedStreamIndices.add(_viewModel.selectedStreamIndex);
    for (var i = 0; i < _viewModel.streams.length; i++) {
      if (!_failedStreamIndices.contains(i)) {
        _loadedUrl = null;
        _viewModel.selectStream(i);
        return;
      }
    }
    setState(() {
      _playerError = true;
    });
  }

  void _onPlayerTick() {
    if (!mounted) return;
    final c = _controller;
    if (c != null && c.value.hasError && !_playerError) {
      _tryFallbackOrFail();
      return;
    }
    if (c != null && c.value.isInitialized) {
      final pos = c.value.position.inSeconds;
      if ((pos - _lastProgressSavedSec).abs() >= 10) {
        _saveCurrentProgress();
      }
    }
    setState(() {});
  }

  void _saveCurrentProgress({bool force = false}) {
    if (!mounted) return;
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final pos = c.value.position.inSeconds;
    final dur = c.value.duration.inSeconds;
    if (dur <= 0) return;
    if (!force && (pos - _lastProgressSavedSec).abs() < 10) return;
    _lastProgressSavedSec = pos;

    context.read<AppStateViewModel>().saveProgress(
          WatchProgress(
            item: _viewModel.item,
            positionSeconds: pos,
            durationSeconds: dur,
            episodeId: _viewModel.activeEpisode?.id,
            episodeLabel: _viewModel.activeEpisode?.displayLabel,
          ),
        );
  }

  Future<void> _toggleFullscreen() async {
    final next = !_isFullscreen;
    setState(() => _isFullscreen = next);
    if (next) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _seekRelative(int seconds) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final target = c.value.position + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > c.value.duration ? c.value.duration : target);
    c.seekTo(clamped);
  }

  void _togglePlayPause() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
    setState(() {});
  }

  void _showSourceAndSubtitleSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kaynak ve Altyazı Seçimi',
                  style: AppTypography.headlineMd(),
                ),
                const SizedBox(height: AppSpacing.gutterSm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primary,
                  title: Text(
                    'Altyazıları Göster',
                    style: AppTypography.titleMd(),
                  ),
                  subtitle: Text(
                    'Altyazılı kaynaklarda Türkçe altyazıyı ekranda gösterir',
                    style: AppTypography.labelMd(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  value: _subtitlesEnabled,
                  onChanged: (val) {
                    setState(() => _subtitlesEnabled = val);
                    Navigator.pop(ctx);
                  },
                ),
                const Divider(color: AppColors.outlineVariant),
                const SizedBox(height: AppSpacing.gutterSm),
                if (_viewModel.streams.isEmpty)
                  Text(
                    'Henüz kaynak yüklenmedi.',
                    style: AppTypography.bodyMd(
                      color: AppColors.onSurfaceVariant,
                    ),
                  )
                else
                  ...List.generate(_viewModel.streams.length, (i) {
                    final s = _viewModel.streams[i];
                    final active = i == _viewModel.selectedStreamIndex;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        s.cleanLabel,
                        style: AppTypography.titleMd(
                          color:
                              active ? AppColors.primary : AppColors.onSurface,
                        ),
                      ),
                      subtitle: s.subtitles.isNotEmpty
                          ? Text(
                              '${s.subtitles.length} altyazı mevcut',
                              style: AppTypography.labelMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            )
                          : null,
                      trailing: active
                          ? AppIcons.check(size: 18, color: AppColors.primary)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        _viewModel.selectStream(i);
                      },
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _saveCurrentProgress();
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    _stopAndReleaseController();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateViewModel>();
    final homeVm = context.read<HomeViewModel>();

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final item = _viewModel.item;
        final isLiked = appState.isLiked(item.id);
        final isInList = appState.isInWatchlist(item.id);
        final isDownloaded = appState.isDownloadedOrQueued(item.id);
        final similar = homeVm.getSimilarFor(item);

        if (_isFullscreen) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) async {
              if (!didPop) {
                await _toggleFullscreen();
              }
            },
            child: Scaffold(
              backgroundColor: Colors.black,
              body: Center(child: _buildViewport(item)),
            ),
          );
        }

        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              _isDisposed = true;
              _stopAndReleaseController();
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.surface,
            body: SafeArea(
              child: Column(
                children: [
                  // Contextual Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageMargin,
                      vertical: AppSpacing.gutterLg,
                    ),
                    child: Row(
                      children: [
                        AppIconButton(
                          tooltip: 'Geri dön',
                          icon: AppIcons.chevronLeft(
                            size: 20,
                            color: AppColors.onSurface,
                          ),
                          onPressed: () async {
                            _isDisposed = true;
                            await _stopAndReleaseController();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                        ),
                      const SizedBox(width: AppSpacing.gutterMd),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              item.cleanName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.titleMd(),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isPlayingOffline
                                  ? 'Çevrimdışı Oynatılıyor'
                                  : (_viewModel.activeStream?.cleanLabel ??
                                      (_viewModel.activeEpisode?.displayLabel ??
                                          'HD • Movie+')),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.labelSm(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterMd),
                      AppIconButton(
                        tooltip: "TV'ye yansıt",
                        icon: AppIcons.cast(
                          size: 20,
                          color: AppColors.onSurface,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Yakındaki yayın cihazları taranıyor...',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Main Scrollable Player & Below-the-Fold Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.gutterXl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 16:9 Widescreen Video Viewport
                        _buildViewport(item),

                        const SizedBox(height: AppSpacing.gutterXl),

                        // Quick Actions Row (4 columns: Beğen, Listem, İndir, Paylaş)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageMargin,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _QuickActionTile(
                                  label: 'Beğen',
                                  icon: AppIcons.thumbsUp(
                                    size: 20,
                                    filled: isLiked,
                                    color: isLiked
                                        ? AppColors.primary
                                        : AppColors.onSurface,
                                  ),
                                  onTap: () => appState.toggleLike(item.id),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.gutterSm),
                              Expanded(
                                child: _QuickActionTile(
                                  label: 'Listem',
                                  icon: AppIcons.bookmark(
                                    size: 20,
                                    filled: isInList,
                                    color: isInList
                                        ? AppColors.primary
                                        : AppColors.onSurface,
                                  ),
                                  onTap: () => appState.toggleWatchlist(item),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.gutterSm),
                              Expanded(
                                child: _QuickActionTile(
                                  label: isDownloaded ? 'İndirildi' : 'İndir',
                                  icon: isDownloaded
                                      ? AppIcons.checkCircle(
                                          size: 20,
                                          color: AppColors.primary,
                                        )
                                      : AppIcons.download(
                                          size: 20,
                                          color: AppColors.onSurface,
                                        ),
                                  onTap: () async {
                                    if (!isDownloaded) {
                                      await appState.startDownload(
                                        item,
                                        stream: _viewModel.activeStream,
                                        episode: _viewModel.activeEpisode,
                                      );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${item.cleanName} çevrimdışı indirme başlatıldı.',
                                          ),
                                          action: SnackBarAction(
                                            label: 'Görüntüle',
                                            textColor: AppColors.primary,
                                            onPressed: widget.onOpenDownloads,
                                          ),
                                        ),
                                      );
                                    } else {
                                      widget.onOpenDownloads();
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.gutterSm),
                              Expanded(
                                child: _QuickActionTile(
                                  label: 'Paylaş',
                                  icon: AppIcons.share(
                                    size: 20,
                                    color: AppColors.onSurface,
                                  ),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text:
                                            'movie+ üzerinde izliyorum: ${item.cleanName}',
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Paylaşım metni panoya kopyalandı.',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Stream source chips when multiple sources exist
                        if (_viewModel.streams.length > 1) ...[
                          const SizedBox(height: AppSpacing.gutterLg),
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.pageMargin,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: _viewModel.streams.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: AppSpacing.gutterSm),
                              itemBuilder: (_, idx) {
                                final s = _viewModel.streams[idx];
                                final selected =
                                    idx == _viewModel.selectedStreamIndex;
                                return InkWell(
                                  onTap: () => _viewModel.selectStream(idx),
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.regular),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.gutterMd,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primaryContainer
                                          : AppColors.surfaceContainer,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.regular,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.outlineVariant,
                                      ),
                                    ),
                                    child: Text(
                                      s.cleanLabel,
                                      style: AppTypography.labelSm(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: AppSpacing.gutterXl),

                        // Up Next / Similar Content
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageMargin,
                          ),
                          child: Builder(
                            builder: (context) {
                              final seasons = _seasonsOf(item);
                              final activeSeason =
                                  seasons.contains(_selectedSeason)
                                      ? _selectedSeason
                                      : seasons.first;
                              final seasonEpisodes = item.videos
                                  .where((v) => v.season == activeSeason)
                                  .toList()
                                ..sort(
                                  (a, b) => a.episode.compareTo(b.episode),
                                );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        item.isSeries && item.videos.isNotEmpty
                                            ? 'Diğer Bölümler'
                                            : 'Benzer Yapımlar',
                                        style: AppTypography.headlineMd(),
                                      ),
                                      if (item.isSeries &&
                                          item.videos.isNotEmpty)
                                        InkWell(
                                          onTap: () => _showPlayerSeasonPicker(
                                            item,
                                            seasons,
                                            activeSeason,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.full,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.gutterMd,
                                              vertical: AppSpacing.gutterXs + 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  AppColors.surfaceContainerHigh,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppRadii.full,
                                              ),
                                              border: Border.all(
                                                color: AppColors.primary
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  '$activeSeason. Sezon',
                                                  style: AppTypography.labelMd(
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.keyboard_arrow_down,
                                                  size: 18,
                                                  color: AppColors.primary,
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      else
                                        Text(
                                          'Sıradaki',
                                          style: AppTypography.labelMd(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.gutterMd),
                                  if (item.isSeries && seasonEpisodes.isNotEmpty)
                                    ...seasonEpisodes.map((ep) {
                                      final isCurrent =
                                          ep.id == _viewModel.activeEpisode?.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.gutterMd,
                                        ),
                                        child: _UpNextCard(
                                          title: ep.displayLabel,
                                          meta: ep.title ?? item.cleanName,
                                          description: isCurrent
                                              ? 'Şu an oynatılıyor'
                                              : 'Oynatmak için dokunun',
                                          posterUrl:
                                              ep.thumbnail ?? item.poster,
                                          highlighted: isCurrent,
                                          onTap: () {
                                            _loadedUrl = null;
                                            _viewModel.load(
                                              overrideEpisode: ep,
                                            );
                                          },
                                        ),
                                      );
                                    })
                                  else
                                    ...similar.map((sim) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.gutterMd,
                                        ),
                                        child: _UpNextCard(
                                          title: sim.cleanName,
                                          meta: sim.cardSubtitle,
                                          description: sim.description ??
                                              '${sim.cleanName} yapımını yüksek kalitede hemen izleyin.',
                                          posterUrl: sim.poster,
                                          onTap: () {
                                            _loadedUrl = null;
                                            _viewModel.load(overrideItem: sim);
                                          },
                                        ),
                                      );
                                    }),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildViewport(MediaItem item) {
    final c = _controller;
    final initialized = c != null && c.value.isInitialized;
    final isPlaying = initialized && c.value.isPlaying;
    final position = initialized ? c.value.position : Duration.zero;
    final duration = initialized ? c.value.duration : Duration.zero;
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: GestureDetector(
        onTap: () => setState(() => _showOverlay = !_showOverlay),
        child: Container(
          color: AppColors.surface,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (initialized)
                FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: c.value.size.width,
                    height: c.value.size.height,
                    child: VideoPlayer(c),
                  ),
                )
              else
                PosterImage(url: item.background ?? item.poster),

              // Live HLS Closed Captions / Subtitles Overlay
              if (initialized &&
                  _subtitlesEnabled &&
                  c.value.caption.text.trim().isNotEmpty)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: _showOverlay ? 44 : 14,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          c.value.caption.text.trim(),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMd(
                            color: Colors.white,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),

              // Scrim + Controls Overlay
              AnimatedOpacity(
                opacity: (_showOverlay || _viewModel.isLoading || _playerError)
                    ? 1
                    : 0,
                duration: const Duration(milliseconds: 160),
                child: Container(
                  color: AppColors.scrim.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(AppSpacing.gutterMd),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top Badges
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.gutterSm,
                              vertical: AppSpacing.gutterXs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                            ),
                            child: Text(
                              '4K HDR',
                              style: AppTypography.labelSm(
                                mono: true,
                                tabular: true,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: _showSourceAndSubtitleSheet,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.gutterSm,
                                vertical: AppSpacing.gutterXs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerHigh,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.sm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcons.captions(
                                    size: 14,
                                    color: AppColors.onSurface,
                                  ),
                                  const SizedBox(width: AppSpacing.gutterXs),
                                  Text(
                                    'Altyazı',
                                    style: AppTypography.labelSm(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Center Playback Controls / Loading / Error
                      if (_viewModel.isLoading)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 32,
                              height: 32,
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                                strokeWidth: 3,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gutterSm),
                            Text(
                              'Video kaynağı hazırlanıyor... ${_viewModel.elapsedSeconds}s',
                              style: AppTypography.labelMd(
                                color: AppColors.onSurface,
                                tabular: true,
                              ),
                            ),
                          ],
                        )
                      else if (_viewModel.errorMessage != null || _playerError)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _viewModel.errorMessage ??
                                  'Oynatma hatası — başka bir kaynak deneyin.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodyMd(
                                color: AppColors.error,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gutterSm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton(
                                  onPressed: () {
                                    _loadedUrl = null;
                                    _viewModel.load();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.onPrimary,
                                  ),
                                  child: Text(
                                    'Tekrar Dene',
                                    style: AppTypography.labelMd(
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                                if (_viewModel.streams.length > 1) ...[
                                  const SizedBox(width: AppSpacing.gutterSm),
                                  OutlinedButton(
                                    onPressed: _showSourceAndSubtitleSheet,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.onSurface,
                                      side: const BorderSide(
                                        color: AppColors.outline,
                                      ),
                                    ),
                                    child: Text(
                                      'Kaynak Değiştir',
                                      style: AppTypography.labelMd(),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _CircleOverlayButton(
                              size: 40,
                              color: AppColors.surfaceContainerHigh
                                  .withValues(alpha: 0.8),
                              icon: AppIcons.rewind10(
                                size: 20,
                                color: AppColors.onSurface,
                              ),
                              onTap: () => _seekRelative(-10),
                            ),
                            const SizedBox(width: AppSpacing.gutterXl),
                            _CircleOverlayButton(
                              size: 56,
                              color: AppColors.primary,
                              icon: isPlaying
                                  ? AppIcons.pauseFilled(
                                      size: 24,
                                      color: AppColors.onPrimary,
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.only(left: 2),
                                      child: AppIcons.playFilled(
                                        size: 24,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                              onTap: _togglePlayPause,
                            ),
                            const SizedBox(width: AppSpacing.gutterXl),
                            _CircleOverlayButton(
                              size: 40,
                              color: AppColors.surfaceContainerHigh
                                  .withValues(alpha: 0.8),
                              icon: AppIcons.forward10(
                                size: 20,
                                color: AppColors.onSurface,
                              ),
                              onTap: () => _seekRelative(10),
                            ),
                          ],
                        ),

                      // Bottom Scrubber Bar
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 12,
                              ),
                              activeTrackColor: AppColors.primary,
                              inactiveTrackColor:
                                  AppColors.surfaceContainerHighest,
                              thumbColor: AppColors.primary,
                            ),
                            child: Slider(
                              value: progress,
                              onChanged: initialized
                                  ? (val) {
                                      final target = Duration(
                                        milliseconds:
                                            (duration.inMilliseconds * val)
                                                .round(),
                                      );
                                      c.seekTo(target);
                                    }
                                  : null,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_formatDuration(position)} / ${_formatDuration(duration)}',
                                style: AppTypography.labelSm(
                                  mono: true,
                                  tabular: true,
                                ),
                              ),
                              GestureDetector(
                                onTap: _toggleFullscreen,
                                child: AppIcons.fullscreen(
                                  size: 16,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleOverlayButton extends StatelessWidget {
  const _CircleOverlayButton({
    required this.size,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final double size;
  final Color color;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: icon),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.gutterSm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: AppSpacing.gutterXs),
              Text(
                label,
                style: AppTypography.labelSm(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({
    required this.title,
    required this.meta,
    required this.description,
    required this.posterUrl,
    required this.onTap,
    this.highlighted = false,
  });

  final String title;
  final String meta;
  final String description;
  final String? posterUrl;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.gutterSm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(
              color: highlighted ? AppColors.primary : AppColors.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: PosterImage(url: posterUrl),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd(),
                    ),
                    const SizedBox(height: AppSpacing.gutterXs),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd(
                        color: AppColors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.gutterXs),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.gutterMd),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: AppIcons.playFilled(
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
