import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/movie_poster_card.dart';
import '../../app/view_models/app_state_view_model.dart';

/// 1-to-1 Flutter implementation of `stitch_movie_ticket_app_ui/evrimd_i_ndirilenler_movie/code.html`.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({
    super.key,
    required this.onPlayItem,
  });

  final ValueChanged<DownloadItem> onPlayItem;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateViewModel>(
      builder: (context, appState, _) {
        final downloads = appState.downloads;
        final usedGb = appState.usedStorageGb;
        const totalGb = 64.0;
        final storageRatio = (usedGb / totalGb).clamp(0.04, 1.0);

        return Scaffold(
          backgroundColor: AppColors.surface,
          body: SafeArea(
            child: Column(
              children: [
                // Contextual Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.gutterXl,
                    AppSpacing.pageMargin,
                    AppSpacing.gutterLg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppIconButton(
                        tooltip: 'Geri dön',
                        icon: AppIcons.chevronLeft(
                          size: 20,
                          color: AppColors.onSurface,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Text(
                        'İndirilenler',
                        style: AppTypography.titleLg(),
                      ),
                      AppIconButton(
                        tooltip: 'İndirme ayarları',
                        icon: AppIcons.settings(
                          size: 20,
                          color: AppColors.onSurface,
                        ),
                        onPressed: () {
                          appState.toggleWifiOnly();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                appState.wifiOnlyDownloads
                                    ? 'Yalnızca Wi-Fi ile indirme açıldı.'
                                    : 'Mobil veri ile indirme açıldı.',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      0,
                      AppSpacing.pageMargin,
                      AppSpacing.gutterXl,
                    ),
                    children: [
                      // Storage & Smart Downloads Summary Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.gutterLg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(AppRadii.md),
                                        ),
                                        alignment: Alignment.center,
                                        child: AppIcons.storage(
                                          size: 20,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.gutterSm),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Cihaz Depolaması',
                                              style: AppTypography.titleMd(),
                                            ),
                                            Text(
                                              '${usedGb.toStringAsFixed(1)} GB / ${totalGb.toInt()} GB kullanılıyor',
                                              style: AppTypography.labelSm(
                                                color:
                                                    AppColors.onSurfaceVariant,
                                                mono: true,
                                                tabular: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.gutterSm),
                                Material(
                                  color: appState.wifiOnlyDownloads
                                      ? AppColors.primary
                                      : AppColors.surfaceContainerHigh,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                  child: InkWell(
                                    onTap: appState.toggleWifiOnly,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.gutterSm,
                                        vertical: AppSpacing.gutterXs + 2,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (appState.wifiOnlyDownloads) ...[
                                            AppIcons.check(
                                              size: 14,
                                              color: AppColors.onPrimary,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.gutterXs,
                                            ),
                                          ],
                                          Text(
                                            'Wi-Fi İndirme',
                                            style: AppTypography.labelSm(
                                              color: appState.wifiOnlyDownloads
                                                  ? AppColors.onPrimary
                                                  : AppColors.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.gutterMd),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.full),
                              child: LinearProgressIndicator(
                                value: storageRatio,
                                minHeight: 6,
                                backgroundColor:
                                    AppColors.surfaceContainerHighest,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.section),

                      // Downloaded List Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            'Hazır İçerikler',
                            style: AppTypography.headlineMd(),
                          ),
                          Text(
                            '${downloads.length} Yapım',
                            style: AppTypography.labelMd(
                              color: AppColors.onSurfaceVariant,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.gutterMd),

                      if (downloads.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.gutterXl),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Column(
                            children: [
                              AppIcons.download(
                                size: 32,
                                color: AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(height: AppSpacing.gutterMd),
                              Text(
                                'Henüz indirilen içerik yok',
                                style: AppTypography.titleMd(),
                              ),
                              const SizedBox(height: AppSpacing.gutterXs),
                              Text(
                                'Video oynatıcıdaki İndir butonuna dokunarak içerikleri çevrimdışı izlemek üzere kaydedebilirsiniz.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMd(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...downloads.map(
                          (dl) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.gutterMd,
                            ),
                            child: _DownloadRowCard(
                              download: dl,
                              onPlay: () => onPlayItem(dl),
                              onTogglePause: () =>
                                  appState.togglePauseDownload(dl.item.id),
                              onDelete: () =>
                                  appState.removeDownload(dl.item.id),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DownloadRowCard extends StatelessWidget {
  const _DownloadRowCard({
    required this.download,
    required this.onPlay,
    required this.onTogglePause,
    required this.onDelete,
  });

  final DownloadItem download;
  final VoidCallback onPlay;
  final VoidCallback onTogglePause;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDone = download.status == DownloadStatus.completed;
    final percent = (download.progress * 100).round();

    return Dismissible(
      key: ValueKey(download.item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.pageMargin),
        decoration: BoxDecoration(
          color: AppColors.onError,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Text(
          'Sil',
          style: AppTypography.labelLg(color: AppColors.error),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.gutterSm),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: PosterImage(url: download.item.poster),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    download.item.cleanName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd(),
                  ),
                  const SizedBox(height: AppSpacing.gutterXs),
                  Text(
                    isDone
                        ? '${download.episodeLabel != null ? "${download.episodeLabel} • " : ""}${download.qualityLabel} • ${download.formattedSize}'
                        : download.status == DownloadStatus.failed
                            ? (download.errorMessage ?? 'İndirme başarısız. Tekrar dene.')
                            : '${download.qualityLabel} • ${download.formattedSize}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd(
                      color: download.status == DownloadStatus.failed
                          ? AppColors.error
                          : AppColors.onSurfaceVariant,
                      tabular: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterXs),
                  if (isDone)
                    Row(
                      children: [
                        AppIcons.checkCircle(
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.gutterXs),
                        Text(
                          'Çevrimdışı hazır',
                          style: AppTypography.labelSm(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.full),
                              child: LinearProgressIndicator(
                                value: download.progress,
                                minHeight: 6,
                                backgroundColor:
                                    AppColors.surfaceContainerHighest,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.gutterSm),
                          Text(
                            '%$percent',
                            style: AppTypography.labelSm(
                              color: AppColors.primary,
                              mono: true,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            if (isDone)
              Material(
                color: download.item.isSeries
                    ? AppColors.surfaceContainerHigh
                    : AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onPlay,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: download.item.isSeries
                          ? AppIcons.chevronRight(
                              size: 20,
                              color: AppColors.onSurface,
                            )
                          : Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: AppIcons.playFilled(
                                size: 16,
                                color: AppColors.onPrimary,
                              ),
                            ),
                    ),
                  ),
                ),
              )
            else
              Material(
                color: AppColors.surfaceContainerHigh,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onTogglePause,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: download.status == DownloadStatus.paused ||
                              download.status == DownloadStatus.failed
                          ? Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: AppIcons.playFilled(
                                size: 16,
                                color: AppColors.primary,
                              ),
                            )
                          : AppIcons.pauseOutline(
                              size: 16,
                              color: AppColors.onSurface,
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
