import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/app_database.dart';
import 'data/repository.dart';
import 'services/crypto_service.dart';
import 'services/file_service.dart';
import 'services/license_service.dart';
import 'services/settings_service.dart';
import 'services/sync_service.dart';
import 'services/unity_service.dart';
import 'state/app_state.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = Repository(AppDatabase.instance);
  final settingsService = SettingsService();
  final appState = AppState(
    repository: repository,
    settingsService: settingsService,
    cryptoService: CryptoService(),
    fileService: FileService(),
    licenseService: LicenseService(),
    syncService: SyncService(repository),
    unityService: UnityService(),
  );
  await appState.initialize();
  runApp(VrTrainingApp(appState: appState));
}

class VrTrainingApp extends StatelessWidget {
  const VrTrainingApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E3A8A),
        surface: const Color(0xFFF8FAFC),
      ),
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(fontSize: 14),
      ),
    );

    return ChangeNotifierProvider.value(
      value: appState,
      child: MaterialApp(
        title: 'CHRP Content Hub',
        theme: theme,
        home: const HomeScreen(),
      ),
    );
  }
}
