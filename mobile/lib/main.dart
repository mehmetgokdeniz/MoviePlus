import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'data/repositories/movie_repository.dart';
import 'data/services/firebase_sync_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/movie_api_service.dart';
import 'ui/core/theme/app_colors.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/app/view_models/app_state_view_model.dart';
import 'ui/features/app/views/main_shell.dart';
import 'ui/features/home/view_models/home_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surfaceContainerLow,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final firebaseSync = FirebaseSyncService();
  await firebaseSync.tryInitialize();

  final apiService = MovieApiService();
  final storageService = LocalStorageService();
  final repository = MovieRepository(
    apiService: apiService,
    storageService: storageService,
  );

  runApp(
    MoviePlusApp(
      repository: repository,
      firebaseSync: firebaseSync,
    ),
  );
}

class MoviePlusApp extends StatelessWidget {
  const MoviePlusApp({
    super.key,
    required this.repository,
    required this.firebaseSync,
  });

  final MovieRepository repository;
  final FirebaseSyncService firebaseSync;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MovieRepository>.value(value: repository),
        ChangeNotifierProvider<AppStateViewModel>(
          create: (_) => AppStateViewModel(
            repository: repository,
            firebaseSync: firebaseSync,
          )..initialize(),
        ),
        ChangeNotifierProvider<HomeViewModel>(
          create: (_) => HomeViewModel(repository: repository),
        ),
      ],
      child: MaterialApp(
        title: 'Movie+',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const MainShell(),
      ),
    );
  }
}
