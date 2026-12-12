import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/movie_poster_card.dart';
import '../../app/view_models/app_state_view_model.dart';
import '../../home/view_models/home_view_model.dart';
import '../view_models/detail_view_model.dart';

/// Movie & Series detail screen with Disney+-style Season Dropdown,
/// BÖLÜMLER / ÖNERİLER / AYRINTILAR tabs, and vertical episode cards.
class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({
    super.key,
    required this.item,
    required this.onWatch,
  });

  final MediaItem item;
  final void Function(MediaItem item, EpisodeItem? episode) onWatch;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late final DetailViewModel _viewModel;
  int _activeTab = 0; // 0 = BÖLÜMLER, 1 = ÖNERİLER, 2 = AYRINTILAR
  int _selectedSeason = 1;
  bool _appliedResume = false;

  @override
  void initState() {
    super.initState();
    final savedResume =
        context.read<AppStateViewModel>().getSeriesResume(widget.item.id);
    if (savedResume != null && savedResume.season > 0) {
      _selectedSeason = savedResume.season;
    }
    _viewModel = DetailViewModel(
      repository: context.read<MovieRepository>(),
      initialItem: widget.item,
    );
    _viewModel.addListener(_syncResumeSeason);
    _viewModel.loadDetails();
  }

  void _syncResumeSeason() {
    if (_appliedResume || _viewModel.isLoading) return;
    final videos = _viewModel.item.videos;
    if (videos.isEmpty) return;
    _appliedResume = true;
    final savedResume =
        context.read<AppStateViewModel>().getSeriesResume(widget.item.id);
    if (savedResume != null) {
      final matching = videos.where((v) => v.id == savedResume.episodeId);
      final targetEp = matching.isNotEmpty
          ? matching.first
          : videos
              .where((v) => v.season == savedResume.season)
              .firstOrNull;
      if (targetEp != null) {
        if (mounted) {
          setState(() => _selectedSeason = targetEp.season);
        }
        _viewModel.selectEpisode(targetEp);
      }
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_syncResumeSeason);
    _viewModel.dispose();
    super.dispose();
  }

  List<int> _seasonsOf(MediaItem item) {
    final set = item.videos.map((v) => v.season).toSet().toList()..sort();
    return set.isEmpty ? [1] : set;
  }

  void _showSeasonPicker(List<int> seasons, int currentSeason) {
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
                  final active = season == currentSeason;
                  final count = _viewModel.item.videos
                      .where((v) => v.season == season)
                      .length;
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
                      final firstEp = _viewModel.item.videos
                          .where((v) => v.season == season)
                          .firstOrNull;
                      if (firstEp != null) {
                        _viewModel.selectEpisode(firstEp);
                      }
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

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateViewModel>();
    final homeVm = context.read<HomeViewModel>();

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final item = _viewModel.item;
        final isSaved = appState.isInWatchlist(item.id);
        final topInset = MediaQuery.of(context).padding.top;
        final seasons = _seasonsOf(item);
        final activeSeason =
            seasons.contains(_selectedSeason) ? _selectedSeason : seasons.first;
        final seasonEpisodes = item.videos
            .where((v) => v.season == activeSeason)
            .toList()
          ..sort((a, b) => a.episode.compareTo(b.episode));
        final similar = homeVm.getSimilarFor(item);

        return Scaffold(
          backgroundColor: AppColors.surface,
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Poster Section (aspect 3:4)
                      AspectRatio(
                        aspectRatio: 3 / 4,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            PosterImage(url: item.poster ?? item.background),
                            // Bottom Gradient Scrim
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  stops: const [0.0, 0.45, 1.0],
                                  colors: [
                                    AppColors.surface,
                                    AppColors.surface.withValues(alpha: 0.55),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            // Contextual Top Bar
                            Positioned(
                              top: topInset + AppSpacing.gutterMd,
                              left: AppSpacing.pageMargin,
                              right: AppSpacing.pageMargin,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  AppIconButton(
                                    tooltip: 'Geri dön',
                                    icon: AppIcons.chevronLeft(
                                      size: 20,
                                      color: AppColors.onSurface,
                                    ),
                                    onPressed: () => Navigator.of(context).pop(),
                                  ),
                                  AppIconButton(
                                    tooltip: isSaved
                                        ? 'Listemden çıkar'
                                        : 'Listeme ekle',
                                    icon: AppIcons.bookmark(
                                      size: 20,
                                      filled: isSaved,
                                      color: isSaved
                                          ? AppColors.primary
                                          : AppColors.onSurface,
                                    ),
                                    onPressed: () async {
                                      final added = await appState
                                          .toggleWatchlist(item);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            added
                                                ? '${item.cleanName} listenize eklendi.'
                                                : '${item.cleanName} listenizden çıkarıldı.',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            // Title & Genre Overlaid at Bottom of Scrim
                            Positioned(
                              left: AppSpacing.pageMargin,
                              right: AppSpacing.pageMargin,
                              bottom: AppSpacing.gutterMd,
                              child: Column(
                                children: [
                                  Text(
                                    item.cleanName,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.displayLgMobile(),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterXs),
                                  Text(
                                    item.isSeries && item.videos.isNotEmpty
                                        ? '${item.detailMetaLine} • ${seasons.length} Sezon'
                                        : item.detailMetaLine,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyMd(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Main Info, Synopsis & Series Season/Episodes
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          AppSpacing.gutterMd,
                          AppSpacing.pageMargin,
                          AppSpacing.gutterXl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Metadata & Trailer Strip
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Material(
                                  color: AppColors.chipNeutral,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                  child: InkWell(
                                    onTap: () => widget.onWatch(
                                      item,
                                      _viewModel.selectedEpisode,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.gutterLg,
                                        vertical: AppSpacing.gutterSm,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AppIcons.playFilled(
                                            size: 16,
                                            color: AppColors.onChipNeutral,
                                          ),
                                          const SizedBox(
                                            width: AppSpacing.gutterXs,
                                          ),
                                          Text(
                                            'Fragman',
                                            style: AppTypography.labelLg(
                                              color: AppColors.onChipNeutral,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    AppIcons.starFilled(
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.gutterSm),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'IMDb Puanı',
                                          style: AppTypography.labelMd(),
                                        ),
                                        Text(
                                          item.formattedRating,
                                          style: AppTypography.labelSm(
                                            color: AppColors.onSurfaceVariant,
                                            mono: true,
                                            tabular: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    AppIcons.clock(
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.gutterSm),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Süre',
                                          style: AppTypography.labelMd(),
                                        ),
                                        Text(
                                          item.formattedRuntime,
                                          style: AppTypography.labelSm(
                                            color: AppColors.onSurfaceVariant,
                                            mono: true,
                                            tabular: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: AppSpacing.gutterLg),

                            // Short Synopsis (Always visible above tabs like Disney+)
                            if (_viewModel.isLoading &&
                                (item.description == null ||
                                    item.description!.isEmpty))
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: LinearProgressIndicator(
                                  color: AppColors.primary,
                                  backgroundColor:
                                      AppColors.surfaceContainerHighest,
                                ),
                              )
                            else
                              Text(
                                (item.description != null &&
                                        item.description!.trim().isNotEmpty)
                                    ? item.description!.trim()
                                    : '${item.cleanName} hakkında detaylı bilgi ve yüksek kaliteli Türkçe dublaj/altyazı seçenekleriyle hemen izlemeye başlayın.',
                                maxLines: item.isSeries ? 3 : 8,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyMd(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),

                            if (!item.isSeries) ...[
                              const SizedBox(height: AppSpacing.gutterSm),
                              Text(
                                item.director != null &&
                                        item.director!.isNotEmpty
                                    ? 'Yönetmen: ${item.director} • HD / 4K'
                                    : 'HD / 4K • Türkçe Dublaj & Altyazı',
                                style: AppTypography.labelMd(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],

                            // Disney+-Style Series Section: BÖLÜMLER | ÖNERİLER | AYRINTILAR
                            if (item.isSeries) ...[
                              const SizedBox(height: AppSpacing.gutterXl),
                              _SeriesTabBar(
                                activeIndex: _activeTab,
                                onChanged: (idx) =>
                                    setState(() => _activeTab = idx),
                              ),
                              const SizedBox(height: AppSpacing.gutterLg),
                              if (_activeTab == 0)
                                _buildEpisodesTab(
                                  context,
                                  item: item,
                                  seasons: seasons,
                                  activeSeason: activeSeason,
                                  seasonEpisodes: seasonEpisodes,
                                  appState: appState,
                                )
                              else if (_activeTab == 1)
                                _buildSuggestionsTab(similar)
                              else
                                _buildDetailsTab(item, seasons.length),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Primary Watch CTA Footer
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.gutterMd,
                    AppSpacing.pageMargin,
                    AppSpacing.gutterLg,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () =>
                          widget.onWatch(item, _viewModel.selectedEpisode),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcons.playFilled(
                            size: 20,
                            color: AppColors.onPrimary,
                          ),
                          const SizedBox(width: AppSpacing.gutterSm),
                          Text(
                            _viewModel.selectedEpisode != null
                                ? 'Hemen İzle (${_viewModel.selectedEpisode!.displayLabel})'
                                : 'Hemen İzle',
                            style: AppTypography.labelLg(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEpisodesTab(
    BuildContext context, {
    required MediaItem item,
    required List<int> seasons,
    required int activeSeason,
    required List<EpisodeItem> seasonEpisodes,
    required AppStateViewModel appState,
  }) {
    if (_viewModel.isLoading && item.videos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.gutterSm),
            Text(
              'Bölümler yükleniyor...',
              style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Season Dropdown Pill (left) + Sezon Download button (right)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Material(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadii.full),
              child: InkWell(
                onTap: () => _showSeasonPicker(seasons, activeSeason),
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutterLg,
                    vertical: AppSpacing.gutterSm + 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$activeSeason. Sezon',
                        style: AppTypography.labelLg(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterSm),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: () async {
                await appState.startDownload(item);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${item.cleanName} $activeSeason. Sezon indirme listesine eklendi.',
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutterSm,
                  vertical: AppSpacing.gutterXs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Sezon',
                      style: AppTypography.labelMd(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AppIcons.download(
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.gutterLg),
        if (seasonEpisodes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'Bu sezon için henüz bölüm bulunamadı.',
              style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
            ),
          )
        else
          ...seasonEpisodes.map((ep) {
            final isSelected = _viewModel.selectedEpisode?.id == ep.id;
            final epTitle = (ep.title != null &&
                    ep.title!.trim().isNotEmpty &&
                    !ep.title!.trim().toLowerCase().contains('sezon'))
                ? '${ep.episode}. ${ep.title!.trim()}'
                : '${ep.episode}. Bölüm';
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.gutterLg),
              child: InkWell(
                onTap: () {
                  _viewModel.selectEpisode(ep);
                  widget.onWatch(item, ep);
                },
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.gutterSm),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryContainer.withValues(alpha: 0.45)
                        : AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      // 16:9 Rounded Thumbnail with Centered Play Circle
                      SizedBox(
                        width: 128,
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadii.sm + 2),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                PosterImage(
                                  url: ep.thumbnail ??
                                      item.background ??
                                      item.poster,
                                ),
                                Container(
                                  color: Colors.black.withValues(alpha: 0.28),
                                ),
                                Center(
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppColors.onSurface
                                          .withValues(alpha: 0.92),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 2),
                                      child: AppIcons.playFilled(
                                        size: 14,
                                        color: AppColors.surface,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterMd),
                      // Title & Metadata
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              epTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sezon ${ep.season} • Bölüm ${ep.episode} • HD',
                              style: AppTypography.labelMd(
                                color: AppColors.onSurfaceVariant,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Bölümü indir',
                        onPressed: () async {
                          await appState.startDownload(item);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${ep.displayLabel} indirme listesine eklendi.',
                              ),
                            ),
                          );
                        },
                        icon: AppIcons.download(
                          size: 18,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSuggestionsTab(List<MediaItem> similar) {
    if (similar.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'Benzer yapımlar yükleniyor...',
          style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: similar.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.gutterMd,
        crossAxisSpacing: AppSpacing.gutterMd,
        childAspectRatio: 0.54,
      ),
      itemBuilder: (context, index) {
        final sim = similar[index];
        return MoviePosterCard(
          title: sim.cleanName,
          subtitle: sim.cardSubtitle,
          posterUrl: sim.poster,
          onTap: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => MovieDetailScreen(
                  item: sim,
                  onWatch: widget.onWatch,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailsTab(MediaItem item, int seasonCount) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.gutterLg),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Konu', style: AppTypography.titleMd()),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(
            (item.description != null && item.description!.trim().isNotEmpty)
                ? item.description!.trim()
                : '${item.cleanName} dizisinin tüm bölümlerini Türkçe dublaj ve Türkçe altyazı seçenekleriyle izleyin.',
            style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.gutterLg),
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: AppSpacing.gutterMd),
          _detailRow('Sezon Sayısı', '$seasonCount Sezon (${item.videos.length} Bölüm)'),
          if (item.releaseInfo != null && item.releaseInfo!.isNotEmpty)
            _detailRow('Yayın Yılı', item.releaseInfo!),
          _detailRow('Ses & Altyazı', 'Türkçe Dublaj • Türkçe Altyazı (HD)'),
          if (item.director != null && item.director!.isNotEmpty)
            _detailRow('Yönetmen', item.director!),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppTypography.labelMd(color: AppColors.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMd(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeriesTabBar extends StatelessWidget {
  const _SeriesTabBar({
    required this.activeIndex,
    required this.onChanged,
  });

  final int activeIndex;
  final ValueChanged<int> onChanged;

  static const _tabs = ['BÖLÜMLER', 'ÖNERİLER', 'AYRINTILAR'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.outlineVariant, width: 1),
        ),
      ),
      child: Row(
        children: List.generate(_tabs.length, (i) {
          final active = i == activeIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _tabs[i],
                      textAlign: TextAlign.center,
                      style: AppTypography.labelLg(
                        color: active
                            ? AppColors.onSurface
                            : AppColors.onSurfaceVariant,
                      ).copyWith(
                        letterSpacing: 1.1,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 3,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
