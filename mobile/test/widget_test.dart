import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:movie_plus/data/repositories/movie_repository.dart';
import 'package:movie_plus/data/services/local_storage_service.dart';
import 'package:movie_plus/data/services/movie_api_service.dart';
import 'package:movie_plus/domain/models/media_item.dart';
import 'package:movie_plus/ui/core/theme/app_theme.dart';
import 'package:movie_plus/ui/features/app/view_models/app_state_view_model.dart';
import 'package:movie_plus/ui/features/auth/views/login_screen.dart';
import 'package:movie_plus/ui/features/downloads/views/downloads_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Domain & API Service unit tests', () {
    test('MediaItem strips Poster suffix and formats subtitle', () {
      const item = MediaItem(
        id: 'tt1234567',
        type: 'movie',
        name: 'Karanlık Ufuk Poster',
        releaseInfo: '2026',
        imdbRating: '9.2',
        genres: ['Bilim Kurgu', 'Aksiyon'],
      );

      expect(item.cleanName, 'Karanlık Ufuk');
      expect(item.cardSubtitle, 'Bilim Kurgu • 9.2');
      expect(item.detailMetaLine, 'Bilim Kurgu • Aksiyon • 2026');
      expect(item.formattedRating, '9.2 / 10');
    });

    test('MovieApiService rewrites localhost and internal Docker proxy URLs to target host', () {
      final api = MovieApiService(baseUrl: 'https://api.movieplus.example.com');
      final rewrittenLocal = api.rewriteStreamUrl(
        'http://127.0.0.1:7000/proxy/m3u8?url=abc&ref=def',
      );
      expect(
        rewrittenLocal,
        'https://api.movieplus.example.com/proxy/m3u8?url=abc&ref=def',
      );

      final rewrittenDocker = api.rewriteStreamUrl(
        'http://10.193.177.95:10000/proxy/hls/stream.m3u8?url=abc&audio=tr',
      );
      expect(
        rewrittenDocker,
        'https://api.movieplus.example.com/proxy/hls/stream.m3u8?url=abc&audio=tr',
      );

      final external = api.rewriteStreamUrl('https://cdn.example.com/v.m3u8');
      expect(external, 'https://cdn.example.com/v.m3u8');
    });

    test('WatchProgress computes ratio and Turkish summary text', () {
      const progress = WatchProgress(
        item: MediaItem(id: '1', type: 'movie', name: 'Test'),
        positionSeconds: 3600,
        durationSeconds: 7200,
      );
      expect(progress.ratio, 0.5);
      expect(progress.summaryText, '1s 0dk izlendi • 1s 0dk kaldı');
    });
  });

  group('Stitch UI widget tests', () {
    testWidgets('LoginScreen renders movie+ brand and signs in', (tester) async {
      final repo = MovieRepository(
        apiService: MovieApiService(),
        storageService: LocalStorageService(),
      );
      final appState = AppStateViewModel(repository: repo);
      await appState.initialize();

      var signedIn = false;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: LoginScreen(onSignedIn: () => signedIn = true),
          ),
        ),
      );

      expect(find.text('Movie+'), findsOneWidget);
      expect(find.text('Giriş Yap'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).first,
        'emre.arslan@movieplus.app',
      );
      await tester.tap(find.text('Giriş Yap'));
      await tester.pumpAndSettle();

      expect(signedIn, isTrue);
      expect(appState.isLoggedIn, isTrue);
      expect(appState.user?.initials, 'EA');
    });

    testWidgets('DownloadsScreen toggles Wi-Fi download setting', (tester) async {
      final repo = MovieRepository(
        apiService: MovieApiService(),
        storageService: LocalStorageService(),
      );
      final appState = AppStateViewModel(repository: repo);
      await appState.initialize();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: DownloadsScreen(onPlayItem: (_) {}),
          ),
        ),
      );

      expect(find.text('İndirilenler'), findsOneWidget);
      expect(find.text('Cihaz Depolaması'), findsOneWidget);
      expect(appState.wifiOnlyDownloads, isTrue);

      await tester.tap(find.text('Wi-Fi İndirme'));
      await tester.pumpAndSettle();

      expect(appState.wifiOnlyDownloads, isFalse);
    });
  });
}
