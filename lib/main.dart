import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/services/cloudwatch_service.dart';
import 'core/services/otel_telemetry_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/scholar_theme.dart';
import 'data/repositories/corpus_repository.dart';
import 'data/repositories/mock_telemetry_repository.dart';
import 'data/repositories/profile_settings_repository.dart';
import 'data/repositories/rag_stream_repository.dart';
import 'data/services/synqra_scholar_api_client.dart';
import 'domain/repositories/i_corpus_repository.dart';
import 'domain/repositories/i_profile_settings_repository.dart';
import 'domain/repositories/i_rag_stream_repository.dart';
import 'domain/repositories/i_telemetry_repository.dart';
import 'firebase_options.dart';
import 'presentation/providers/corpus_provider.dart';
import 'presentation/providers/rag_session_provider.dart';
import 'presentation/providers/scholar_studio_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/telemetry_provider.dart';
import 'presentation/screens/scholar/adaptive_scholar_shell.dart';
import 'presentation/screens/scholar/scholar_auth_screen.dart';
import 'presentation/widgets/scholar_brand_motion.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Non-blocking $0 Firebase Auth bootstrap
  Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  ).catchError((_) => Firebase.app());

  final otelService = OtelTelemetryService();
  final scholarApiClient = SynqraScholarApiClient(otel: otelService);

  final CloudWatchService cloudWatchService = CloudWatchService();
  final IRagStreamRepository ragStreamRepo = RagStreamRepository();
  final ICorpusRepository corpusRepo = CorpusRepository();
  final ITelemetryRepository telemetryRepo = MockTelemetryRepository();
  final IProfileSettingsRepository settingsRepo = ProfileSettingsRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: otelService),
        ChangeNotifierProvider(
          create:
              (_) => ScholarStudioProvider(
                api: scholarApiClient,
                otel: otelService,
              ),
        ),
        ChangeNotifierProvider(
          create:
              (_) => SettingsProvider(
                repository: settingsRepo,
                cloudWatchService: cloudWatchService,
              ),
        ),
        ChangeNotifierProvider(
          create:
              (_) => RagSessionProvider(
                repository: ragStreamRepo,
                cloudWatchService: cloudWatchService,
              ),
        ),
        ChangeNotifierProvider(
          create:
              (_) => CorpusProvider(
                repository: corpusRepo,
                cloudWatchService: cloudWatchService,
              ),
        ),
        ChangeNotifierProvider(
          create:
              (_) => TelemetryProvider(
                repository: telemetryRepo,
                cloudWatchService: cloudWatchService,
              ),
        ),
      ],
      child: const SynqraScholarApp(),
    ),
  );
}

class SynqraScholarApp extends StatelessWidget {
  const SynqraScholarApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightTheme = ScholarTheme.build(isDark: false);
    final darkTheme = ScholarTheme.build(isDark: true);

    return Selector<
      ScholarStudioProvider,
      ({bool isDark, bool isSignedIn, bool isInit})
    >(
      selector:
          (_, studio) => (
            isDark: studio.isDarkMode,
            isSignedIn: studio.isSignedIn,
            isInit: studio.isInitialized,
          ),
      builder: (context, state, _) {
        return MaterialApp(
          title: 'SYNQRA Scholar',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const SynqraScrollBehavior(),
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: state.isDark ? ThemeMode.dark : ThemeMode.light,
          home: ScholarBootOverlay(
            isAppInitialized: state.isInit,
            child:
                state.isSignedIn
                    ? AdaptiveScholarShell(onSignedOut: () {})
                    : ScholarAuthScreen(onAuthenticated: () {}),
          ),
        );
      },
    );
  }
}
