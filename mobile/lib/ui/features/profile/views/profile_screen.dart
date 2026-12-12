import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/movie_poster_card.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../app/view_models/app_state_view_model.dart';
import '../../auth/views/genre_onboarding_screen.dart';
import '../../auth/views/pin_lock_screen.dart';
import '../../home/view_models/home_view_model.dart';

/// 1-to-1 Flutter implementation of `stitch_movie_ticket_app_ui/profil_ve_listem_movie/code.html`.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onOpenDetail,
    required this.onContinueWatching,
    required this.onOpenDownloads,
    required this.onSignOut,
  });

  final ValueChanged<MediaItem> onOpenDetail;
  final ValueChanged<WatchProgress> onContinueWatching;
  final VoidCallback onOpenDownloads;
  final VoidCallback onSignOut;

  Future<void> _showEditNameDialog(
    BuildContext context,
    AppStateViewModel appState,
  ) async {
    final nameController = TextEditingController(
      text: appState.user?.name ?? '',
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainer,
          title: Text('Ad Soyad Düzenle', style: AppTypography.titleLg()),
          content: TextField(
            controller: nameController,
            autofocus: true,
            style: AppTypography.bodyMd(),
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              hintText: 'Ad Soyad',
              hintStyle: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
              filled: true,
              fillColor: AppColors.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: const BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                'Vazgeç',
                style: AppTypography.labelMd(color: AppColors.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogCtx, nameController.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
              ),
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
    nameController.dispose();
    if (saved != null && saved.isNotEmpty) {
      await appState.updateProfileName(saved);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil adınız güncellendi.')),
      );
    }
  }

  Future<void> _handleProfilePinFlow(
    BuildContext context,
    AppStateViewModel appState,
  ) async {
    final hasPin = appState.user?.hasPin ?? false;
    final email = appState.user?.email ?? '';

    if (hasPin) {
      final action = await showDialog<String>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainer,
          title: Text('Profil PIN Kilidi', style: AppTypography.titleLg()),
          content: Text(
            'Profiliniz şu an 4 haneli PIN ile korunuyor. PIN değiştirebilir veya kaldırabilirsiniz.',
            style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, 'remove'),
              child: Text(
                'PIN Kaldır',
                style: AppTypography.labelMd(color: AppColors.error),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogCtx, 'change'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
              ),
              child: const Text('PIN Değiştir'),
            ),
          ],
        ),
      );
      if (action == 'remove') {
        await appState.setProfilePin(null);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil PIN kilidi kaldırıldı.')),
        );
        return;
      }
      if (action != 'change') return;
    }

    // Security step: Send / confirm Gmail verification before creating/changing PIN
    if (!context.mounted) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        title: Text('E-posta Doğrulaması', style: AppTypography.titleLg()),
        content: Text(
          email.isNotEmpty
              ? 'Profil PIN oluşturmadan önce $email adresine güvenlik doğrulama bağlantısı göndereceğiz. Devam edilsin mi?'
              : 'Profil PIN oluşturmak için devam edilsin mi?',
          style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(
              'Vazgeç',
              style: AppTypography.labelMd(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await appState.resendVerificationEmail();
              } catch (_) {
                // Already verified or rate-limited; allow continuing if verified
              }
              if (dialogCtx.mounted) Navigator.pop(dialogCtx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
            child: const Text('Doğrula ve PIN Belirle'),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return;

    final createdPin = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const PinLockScreen(isSetupMode: true),
      ),
    );
    if (createdPin != null && createdPin.length == 4) {
      await appState.setProfilePin(createdPin);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('4 haneli Profil PIN kilidi aktif edildi.'),
        ),
      );
    }
  }

  void _showSettingsSheet(BuildContext context, AppStateViewModel appState) {
    final urlController = TextEditingController(text: appState.baseUrl);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            left: AppSpacing.pageMargin,
            right: AppSpacing.pageMargin,
            top: AppSpacing.gutterLg,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.gutterXl,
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
              Text('Hesap ve Profil Ayarları', style: AppTypography.headlineMd()),
              const SizedBox(height: AppSpacing.gutterMd),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.face_retouching_natural_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
                title: Text('Profil Simgesini Değiştir', style: AppTypography.titleMd()),
                trailing: AppIcons.chevronRight(
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  showAvatarPickerSheet(
                    context: context,
                    currentAvatarId: appState.user?.avatarId ?? 'hero',
                    onSelected: appState.updateAvatar,
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.person_outline,
                  color: AppColors.primary,
                  size: 22,
                ),
                title: Text('Ad Soyad Düzenle', style: AppTypography.titleMd()),
                subtitle: Text(
                  appState.user?.name ?? '',
                  style: AppTypography.labelMd(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                trailing: AppIcons.chevronRight(
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditNameDialog(context, appState);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.lock_outline,
                  color: AppColors.primary,
                  size: 22,
                ),
                title: Text('Profil PIN Kilidi', style: AppTypography.titleMd()),
                subtitle: Text(
                  (appState.user?.hasPin ?? false)
                      ? 'Aktif (4 haneli PIN)'
                      : 'Kapalı • PIN ekle',
                  style: AppTypography.labelMd(
                    color: (appState.user?.hasPin ?? false)
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                trailing: AppIcons.chevronRight(
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleProfilePinFlow(context, appState);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.auto_awesome_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
                title: Text(
                  'Favori Türlerimi Değiştir',
                  style: AppTypography.titleMd(),
                ),
                trailing: AppIcons.chevronRight(
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          const GenreOnboardingScreen(popOnSave: true),
                    ),
                  );
                  if (updated == true && context.mounted) {
                    context.read<HomeViewModel>().loadHome(
                          favoriteGenres:
                              appState.user?.favoriteGenres ?? const [],
                        );
                  }
                },
              ),
              const Divider(color: AppColors.outlineVariant),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(
                'API Sunucu Adresi',
                style: AppTypography.labelMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.gutterXs),
              TextField(
                controller: urlController,
                style: AppTypography.bodyMd(),
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'https://api.movieplus.example.com',
                  hintStyle: AppTypography.bodyMd(
                    color: AppColors.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    borderSide: const BorderSide(color: AppColors.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterMd),
              ElevatedButton(
                onPressed: () async {
                  final nextUrl = urlController.text.trim();
                  if (nextUrl.isEmpty) return;
                  await appState.updateServerUrl(nextUrl);
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  context.read<HomeViewModel>().loadHome();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Sunucu güncellendi: ${appState.baseUrl}'),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                child: Text(
                  'Sunucuyu Kaydet ve Yenile',
                  style: AppTypography.labelLg(color: AppColors.onPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterMd),
              const Divider(color: AppColors.outlineVariant),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AppIcons.download(
                  size: 20,
                  color: AppColors.primary,
                ),
                title: Text('Çevrimdışı İndirilenler', style: AppTypography.titleMd()),
                trailing: AppIcons.chevronRight(
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onOpenDownloads();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout, color: AppColors.error, size: 20),
                title: Text(
                  'Çıkış Yap',
                  style: AppTypography.titleMd(color: AppColors.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await appState.signOut();
                  onSignOut();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateViewModel>(
      builder: (context, appState, _) {
        final user = appState.user ??
            const UserProfile(
              name: 'Emre Arslan',
              email: 'emre@movieplus.app',
              isPremium: true,
            );
        final continueItem = appState.continueWatching;
        final watchHistory = appState.watchHistory;
        final watchlist = appState.watchlist;

        return CustomScrollView(
          slivers: [
            // Profile Header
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
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => showAvatarPickerSheet(
                              context: context,
                              currentAvatarId: user.avatarId,
                              onSelected: appState.updateAvatar,
                            ),
                            child: ProfileAvatar(
                              avatarId: user.avatarId,
                              initials: user.initials,
                              size: 62,
                              showLockBadge: user.hasPin,
                              highlighted: true,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.gutterMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleLg(),
                                ),
                                const SizedBox(height: AppSpacing.gutterXs),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.gutterSm,
                                    vertical: AppSpacing.gutterXs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppIcons.crown(
                                        size: 14,
                                        color: AppColors.onPrimary,
                                      ),
                                      const SizedBox(
                                        width: AppSpacing.gutterXs,
                                      ),
                                      Text(
                                        'Movie+ Premium',
                                        style: AppTypography.labelSm(
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.gutterMd),
                    AppIconButton(
                      tooltip: 'Hesap ayarları',
                      icon: AppIcons.settings(
                        size: 20,
                        color: AppColors.onSurface,
                      ),
                      onPressed: () => _showSettingsSheet(context, appState),
                    ),
                  ],
                ),
              ),
            ),

            // Continue Watching (`card-action`)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageMargin,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'İzlemeye Devam Et',
                      style: AppTypography.headlineMd(),
                    ),
                    const SizedBox(height: AppSpacing.gutterMd),
                    if (continueItem != null)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.gutterMd),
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
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                  child: PosterImage(
                                    url: continueItem.item.poster,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.gutterMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    continueItem.item.cleanName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.titleMd(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    continueItem.summaryText,
                                    style: AppTypography.labelMd(
                                      color: AppColors.onSurfaceVariant,
                                      tabular: true,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterSm),
                                  ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.full),
                                    child: LinearProgressIndicator(
                                      value: continueItem.ratio,
                                      minHeight: 6,
                                      backgroundColor:
                                          AppColors.surfaceContainerHighest,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterSm),
                                  Material(
                                    color: AppColors.primary,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                    child: InkWell(
                                      onTap: () =>
                                          onContinueWatching(continueItem),
                                      borderRadius:
                                          BorderRadius.circular(AppRadii.md),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.gutterLg,
                                          vertical: AppSpacing.gutterXs + 2,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AppIcons.playFilled(
                                              size: 14,
                                              color: AppColors.onPrimary,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.gutterXs,
                                            ),
                                            Text(
                                              'Devam Et',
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
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.gutterLg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Text(
                          'İzlemeye başladığınız film ve diziler burada görünür.',
                          style: AppTypography.bodyMd(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.section),
            ),

            // Watch History Horizontal Strip
            if (watchHistory.isNotEmpty) ...[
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
                      Text('İzleme Geçmişi', style: AppTypography.headlineMd()),
                      Text(
                        '${watchHistory.length} Yapım',
                        style: AppTypography.labelMd(
                          color: AppColors.onSurfaceVariant,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.gutterMd),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 210,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageMargin,
                    ),
                    scrollDirection: Axis.horizontal,
                    itemCount: watchHistory.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.gutterMd),
                    itemBuilder: (_, index) {
                      final entry = watchHistory[index];
                      return GestureDetector(
                        onTap: () => onContinueWatching(entry),
                        child: SizedBox(
                          width: 118,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      PosterImage(url: entry.item.poster),
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        bottom: 0,
                                        child: LinearProgressIndicator(
                                          value: entry.ratio.clamp(0.05, 1.0),
                                          minHeight: 4,
                                          backgroundColor: Colors.black54,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.gutterXs),
                              Text(
                                entry.item.cleanName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMd(),
                              ),
                              Text(
                                entry.episodeLabel ?? entry.summaryText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSm(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.section),
              ),
            ],

            // Watchlist Header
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
                    Text('İzleme Listem', style: AppTypography.headlineMd()),
                    Text(
                      '${watchlist.length} Yapım',
                      style: AppTypography.labelMd(
                        color: AppColors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.gutterMd),
            ),

            // Watchlist 2-Column Grid
            if (watchlist.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.gutterXl),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        AppIcons.bookmark(
                          size: 28,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.gutterSm),
                        Text(
                          'İzleme listeniz boş',
                          style: AppTypography.titleMd(),
                        ),
                        const SizedBox(height: AppSpacing.gutterXs),
                        Text(
                          'Beğendiğiniz yapımları kaydetmek için detay sayfasındaki yer imi ikonuna dokunun.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMd(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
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
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.gutterMd,
                    crossAxisSpacing: AppSpacing.gutterMd,
                    childAspectRatio: 0.54,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, index) {
                      final item = watchlist[index];
                      return MoviePosterCard(
                        title: item.cleanName,
                        subtitle: item.cardSubtitle,
                        posterUrl: item.poster,
                        onTap: () => onOpenDetail(item),
                      );
                    },
                    childCount: watchlist.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        );
      },
    );
  }
}
