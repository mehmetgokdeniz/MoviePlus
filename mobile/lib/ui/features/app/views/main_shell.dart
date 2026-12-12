import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/movie_bottom_nav.dart';
import '../../auth/views/email_verification_screen.dart';
import '../../auth/views/genre_onboarding_screen.dart';
import '../../auth/views/login_screen.dart';
import '../../auth/views/pin_lock_screen.dart';
import '../../detail/views/movie_detail_screen.dart';
import '../../downloads/views/downloads_screen.dart';
import '../../home/view_models/home_view_model.dart';
import '../../home/views/home_screen.dart';
import '../../player/views/video_player_screen.dart';
import '../../profile/views/profile_screen.dart';
import '../../splash/views/splash_screen.dart';
import '../view_models/app_state_view_model.dart';

/// Root navigation shell hosting Splash, Auth, Email Activation, Genre Onboarding,
/// Profile PIN Lock, and the main Ana Sayfa & Profil tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final favs =
          context.read<AppStateViewModel>().user?.favoriteGenres ?? const [];
      context.read<HomeViewModel>().loadHome(favoriteGenres: favs);
    });
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  void _openDetail(MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MovieDetailScreen(
          item: item,
          onWatch: (selectedItem, episode) => _openPlayer(
            selectedItem,
            episode: episode,
          ),
        ),
      ),
    );
  }

  void _openPlayer(
    MediaItem item, {
    EpisodeItem? episode,
    int startPositionSeconds = 0,
    String? localFilePath,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoPlayerScreen(
          item: item,
          initialEpisode: episode,
          startPositionSeconds: startPositionSeconds,
          localFilePath: localFilePath,
          onOpenDownloads: _openDownloads,
        ),
      ),
    );
  }

  void _openDownloads() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DownloadsScreen(
          onPlayItem: (dl) => _openPlayer(
            dl.item,
            localFilePath: dl.localPath,
          ),
        ),
      ),
    );
  }

  void _onCenterPlay() {
    final appState = context.read<AppStateViewModel>();
    final continueItem = appState.continueWatching;
    if (continueItem != null) {
      _openPlayer(
        continueItem.item,
        startPositionSeconds: continueItem.positionSeconds,
      );
      return;
    }
    final trending = context.read<HomeViewModel>().trendingItems;
    if (trending.isNotEmpty) {
      _openPlayer(trending.first);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Oynatılacak içerik yükleniyor...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateViewModel>();

    if (!appState.initialized || _showSplash) {
      return const SplashScreen();
    }

    if (!appState.isLoggedIn) {
      return LoginScreen(
        onSignedIn: () {
          setState(() => _tabIndex = 0);
        },
      );
    }

    if (appState.needsEmailVerification) {
      return const EmailVerificationScreen();
    }

    if (appState.needsGenreOnboarding) {
      return const GenreOnboardingScreen();
    }

    if (appState.needsPinUnlock) {
      return const PinLockScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tabIndex,
          children: [
            HomeScreen(
              onOpenDetail: _openDetail,
              onOpenDownloads: _openDownloads,
            ),
            ProfileScreen(
              onOpenDetail: _openDetail,
              onContinueWatching: (progress) => _openPlayer(
                progress.item,
                startPositionSeconds: progress.positionSeconds,
              ),
              onOpenDownloads: _openDownloads,
              onSignOut: () => setState(() => _tabIndex = 0),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MovieBottomNav(
        currentIndex: _tabIndex,
        onTabSelected: (index) {
          if (index == 0 && _tabIndex == 0) {
            context.read<HomeViewModel>().resetToHome();
          }
          setState(() => _tabIndex = index);
        },
        onCenterPlayTap: _onCenterPlay,
      ),
    );
  }
}
