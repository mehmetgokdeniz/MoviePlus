import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/movie_poster_card.dart';
import '../view_models/home_view_model.dart';

/// 1-to-1 Flutter implementation of `stitch_movie_ticket_app_ui/ana_sayfa_movie/code.html`.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenDetail,
    required this.onOpenDownloads,
  });

  final ValueChanged<MediaItem> onOpenDetail;
  final VoidCallback onOpenDownloads;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  int _trendingIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAllGenresSheet(HomeViewModel vm) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tüm Kategoriler',
                      style: AppTypography.headlineMd(),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        vm.setTypeFilter('all');
                      },
                      child: Text(
                        'Sıfırla',
                        style: AppTypography.labelMd(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.gutterMd),
                Wrap(
                  spacing: AppSpacing.gutterSm,
                  runSpacing: AppSpacing.gutterSm,
                  children: GenreItem.all.map((genre) {
                    final selected = vm.activeGenre?.slug == genre.slug;
                    return InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        vm.selectGenre(genre);
                      },
                      borderRadius: BorderRadius.circular(AppRadii.regular),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.gutterMd,
                          vertical: AppSpacing.gutterSm,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(AppRadii.regular),
                        ),
                        child: Text(
                          genre.name,
                          style: AppTypography.labelMd(
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTypeFilterSheet(HomeViewModel vm) {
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
                Text('İçerik Türü', style: AppTypography.headlineMd()),
                const SizedBox(height: AppSpacing.gutterMd),
                for (final entry in const [
                  ('all', 'Tümü (Filmler & Diziler)'),
                  ('movie', 'Sadece Filmler'),
                  ('series', 'Sadece Diziler'),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      entry.$2,
                      style: AppTypography.titleMd(
                        color: vm.typeFilter == entry.$1
                            ? AppColors.primary
                            : AppColors.onSurface,
                      ),
                    ),
                    trailing: vm.typeFilter == entry.$1
                        ? AppIcons.check(size: 18, color: AppColors.primary)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      vm.setTypeFilter(entry.$1);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeViewModel>(
      builder: (context, vm, _) {
        final trending = vm.trendingItems;
        final items = vm.visibleItems;
        final safeIndex = trending.isEmpty
            ? 0
            : _trendingIndex.clamp(0, trending.length - 1);

        return RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceContainerHigh,
          onRefresh: vm.loadHome,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Top Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.gutterXl,
                    AppSpacing.pageMargin,
                    AppSpacing.gutterLg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tekrar hoş geldin',
                              style: AppTypography.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gutterXs),
                            Text(
                              'Favori filmini veya dizini izle!',
                              style: AppTypography.titleLg(
                                color: AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterMd),
                      Row(
                        children: [
                          AppIconButton(
                            tooltip: 'İndirilenler',
                            icon: AppIcons.download(
                              size: 20,
                              color: AppColors.primary,
                            ),
                            onPressed: widget.onOpenDownloads,
                          ),
                          const SizedBox(width: AppSpacing.gutterSm),
                          // Canonical `chip-with-icon` movie+ button
                          Material(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            child: InkWell(
                              onTap: () => _showTypeFilterSheet(vm),
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.gutterMd,
                                  vertical: AppSpacing.gutterSm,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcons.brandMark(
                                      size: 16,
                                      color: AppColors.onPrimary,
                                    ),
                                    const SizedBox(width: AppSpacing.gutterXs),
                                    Text(
                                      'Movie+',
                                      style: AppTypography.labelMd(
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Searchbar (`searchbar-standard`)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutterLg,
                      vertical: 2,
                    ),
                    child: Row(
                      children: [
                        AppIcons.search(
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.gutterMd),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurface,
                            ),
                            cursorColor: AppColors.primary,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: vm.search,
                            decoration: InputDecoration(
                              hintText: 'Film veya dizi ara...',
                              hintStyle: AppTypography.bodyMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.gutterMd,
                              ),
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty ||
                            vm.mode == HomeMode.search)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                              vm.resetToHome();
                              setState(() {});
                            },
                            child: const Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else
                          GestureDetector(
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Aramak istediğiniz film veya diziyi yazın.',
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: AppIcons.mic(
                                size: 20,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.gutterMd),
              ),

              // Movie / Series Segmented Filter Bar (Tümü | Filmler | Diziler)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('all', 'Tümü'),
                        ('movie', 'Filmler'),
                        ('series', 'Diziler'),
                      ]) ...[
                        if (entry.$1 != 'all')
                          const SizedBox(width: AppSpacing.gutterSm),
                        Expanded(
                          child: _TypeSwitchPill(
                            label: entry.$2,
                            selected: vm.typeFilter == entry.$1,
                            onTap: () => vm.setTypeFilter(entry.$1),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.section),
              ),

              // Featured Carousel: Trendler (3-Card Showcase)
              if (vm.mode == HomeMode.home && trending.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageMargin,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Trendler',
                              style: AppTypography.headlineMd(),
                            ),
                            Text(
                              'Öne Çıkanlar',
                              style: AppTypography.labelMd(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      _TrendingShowcase(
                        items: trending,
                        activeIndex: safeIndex,
                        onIndexChanged: (i) =>
                            setState(() => _trendingIndex = i),
                        onItemTap: widget.onOpenDetail,
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      // Pagination Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          trending.length.clamp(0, 4),
                          (index) {
                            final active = index == (safeIndex % 4);
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              width: active ? 20 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant
                                        .withValues(alpha: 0.5),
                                borderRadius:
                                    BorderRadius.circular(AppRadii.full),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.section),
                    ],
                  ),
                ),

              // Categories Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            'Kategoriler',
                            style: AppTypography.headlineMd(),
                          ),
                          GestureDetector(
                            onTap: () => _showAllGenresSheet(vm),
                            child: Text(
                              'Tümü',
                              style: AppTypography.labelMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      // 2x2 Cinematic Studio / Universe Banners (Marvel, Anime, Disney, DC)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.gutterSm,
                          crossAxisSpacing: AppSpacing.gutterSm,
                          childAspectRatio: 16 / 9,
                        ),
                        itemCount: BrandItem.all.length,
                        itemBuilder: (_, i) {
                          final brand = BrandItem.all[i];
                          return _BrandUniverseCard(
                            brand: brand,
                            selected: vm.activeBrand?.slug == brand.slug,
                            onTap: () {
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                              vm.selectBrand(brand);
                            },
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      Row(
                        children: [
                          for (var i = 0; i < GenreItem.featured.length; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.gutterSm),
                            Expanded(
                              child: _CategoryChip(
                                label: GenreItem.featured[i].name,
                                selected: vm.activeGenre?.slug ==
                                    GenreItem.featured[i].slug,
                                onTap: () {
                                  _searchController.clear();
                                  FocusScope.of(context).unfocus();
                                  vm.selectGenre(GenreItem.featured[i]);
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.section),
              ),

              // New Releases / Results Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          vm.sectionTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headlineMd(),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          if (vm.mode != HomeMode.home) {
                            _searchController.clear();
                            FocusScope.of(context).unfocus();
                            vm.resetToHome();
                            setState(() {});
                          } else {
                            _showTypeFilterSheet(vm);
                          }
                        },
                        child: Text(
                          vm.mode == HomeMode.home
                              ? 'Filtrele'
                              : 'Ana Sayfaya Dön',
                          style: AppTypography.labelMd(
                            color: vm.mode == HomeMode.home
                                ? AppColors.onSurfaceVariant
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.gutterMd),
              ),

              // Error / Loading / Grid
              if (vm.isLoading)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpacing.gutterMd,
                      crossAxisSpacing: AppSpacing.gutterMd,
                      childAspectRatio: 0.54,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => const _PosterSkeleton(),
                      childCount: 6,
                    ),
                  ),
                )
              else if (vm.errorMessage != null && items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.pageMargin),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.gutterLg),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Text(
                            vm.errorMessage!,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMd(
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterMd),
                          ElevatedButton(
                            onPressed: vm.loadHome,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                            ),
                            child: Text(
                              'Tekrar Dene',
                              style: AppTypography.labelLg(
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            'Sonuç bulunamadı.',
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          if (vm.mode != HomeMode.home) ...[
                            const SizedBox(height: AppSpacing.gutterMd),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                FocusScope.of(context).unfocus();
                                vm.resetToHome();
                                setState(() {});
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                              ),
                              child: const Text('Ana Sayfaya Dön'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpacing.gutterMd,
                      crossAxisSpacing: AppSpacing.gutterMd,
                      childAspectRatio: 0.54,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = items[index];
                        return MoviePosterCard(
                          title: item.cleanName,
                          subtitle: item.cardSubtitle,
                          posterUrl: item.poster,
                          onTap: () => widget.onOpenDetail(item),
                        );
                      },
                      childCount: items.length,
                    ),
                  ),
                ),

              // Load More Button
              if (!vm.isLoading && items.isNotEmpty && !vm.exhausted)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.gutterXl,
                      AppSpacing.pageMargin,
                      AppSpacing.gutterMd,
                    ),
                    child: Center(
                      child: OutlinedButton(
                        onPressed: vm.isLoadingMore ? null : vm.loadMore,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurface,
                          side: const BorderSide(color: AppColors.outlineVariant),
                          backgroundColor: AppColors.surfaceContainer,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterXl,
                            vertical: AppSpacing.gutterMd,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                        ),
                        child: vm.isLoadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : Text(
                                'Daha Fazla Yükle',
                                style: AppTypography.labelLg(),
                              ),
                      ),
                    ),
                  ),
                ),

              // Bottom padding for floating nav shell
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ),
        );
      },
    );
  }
}

/// 3-Card Showcase matching Stitch HTML (`grid-cols-12`: 3-col left muted, 6-col center highlighted with primary border, 3-col right muted).
class _TrendingShowcase extends StatelessWidget {
  const _TrendingShowcase({
    required this.items,
    required this.activeIndex,
    required this.onIndexChanged,
    required this.onItemTap,
  });

  final List<MediaItem> items;
  final int activeIndex;
  final ValueChanged<int> onIndexChanged;
  final ValueChanged<MediaItem> onItemTap;

  @override
  Widget build(BuildContext context) {
    final len = items.length;
    final centerItem = items[activeIndex % len];
    final leftItem = items[(activeIndex - 1 + len) % len];
    final rightItem = items[(activeIndex + 1) % len];

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -150) {
          onIndexChanged((activeIndex + 1) % len);
        } else if (velocity > 150) {
          onIndexChanged((activeIndex - 1 + len) % len);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left card (3 cols, opacity 0.65)
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () => onIndexChanged((activeIndex - 1 + len) % len),
                child: Opacity(
                  opacity: 0.65,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: PosterImage(url: leftItem.poster),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            // Center highlighted card (6 cols, border-2 border-primary)
            Expanded(
              flex: 6,
              child: GestureDetector(
                onTap: () => onItemTap(centerItem),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg - 2),
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PosterImage(url: centerItem.poster),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 140,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.surface,
                                    AppColors.surface.withValues(alpha: 0.72),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: AppSpacing.gutterMd,
                            right: AppSpacing.gutterMd,
                            bottom: AppSpacing.gutterMd,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  centerItem.isSeries
                                      ? 'HD • DİZİ'
                                      : '4K • ORİJİNAL',
                                  style: AppTypography.labelSm(
                                    color: AppColors.primary,
                                    mono: true,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  centerItem.cleanName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleMd(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            // Right card (3 cols, opacity 0.65)
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () => onIndexChanged((activeIndex + 1) % len),
                child: Opacity(
                  opacity: 0.65,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: PosterImage(url: rightItem.poster),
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.chipNeutral,
      borderRadius: BorderRadius.circular(AppRadii.regular),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.regular),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutterSm,
            vertical: AppSpacing.gutterSm,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMd(
                color: selected
                    ? AppColors.onPrimary
                    : AppColors.onChipNeutral,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PosterSkeleton extends StatelessWidget {
  const _PosterSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadii.lg),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  width: 110,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 11,
                  width: 72,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeSwitchPill extends StatelessWidget {
  const _TypeSwitchPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelMd(
              color: selected ? AppColors.onPrimary : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandUniverseCard extends StatelessWidget {
  const _BrandUniverseCard({
    required this.brand,
    required this.selected,
    required this.onTap,
  });

  final BrandItem brand;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final assetPath = 'assets/brands/${brand.slug}.jpg';
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.35),
            width: selected ? 2.2 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.lg - 1),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.surfaceContainerHigh,
                  alignment: Alignment.center,
                  child: Text(
                    brand.name.toUpperCase(),
                    style: AppTypography.titleMd(color: AppColors.primary),
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    child: Text(
                      'Seçili',
                      style: AppTypography.labelSm(color: AppColors.onPrimary),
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
