import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'data/app_database.dart';
import 'data/repository.dart';
import 'services/crypto_service.dart';
import 'services/connectivity_service.dart';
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
    connectivityService: ConnectivityService(),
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
    final baseTextTheme = const TextTheme(
      headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    );

    final theme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E3A8A),
        surface: const Color(0xFFF8FAFC),
      ),
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      textTheme: GoogleFonts.montserratTextTheme(
        baseTextTheme,
      ).apply(bodyColor: Colors.black87, displayColor: Colors.black),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        titleTextStyle: GoogleFonts.montserrat(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
    return ChangeNotifierProvider.value(
      value: appState,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'CHRP Content Hub',
        theme: theme,
        home: const HomeScreen(),
      ),
    );
  }
}
