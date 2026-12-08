import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'core/constants/app_theme.dart';
import 'core/logging/betterstack_logger.dart';
import 'domain/entities/app_settings.dart';
import 'providers/settings_provider.dart';
import 'providers/session_providers.dart';
import 'providers/service_providers.dart';
import 'providers/statistics_providers.dart';
import 'data/storage/local_storage_service.dart';
import 'ui/navigation/app_navigation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Enable edge-to-edge
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Initialize storage folders
  await _initializeStorageFolders();

  // Initialize local storage and load persisted state
  final storageService = LocalStorageService();
  await storageService.init();

  // Restore app-specific JSON mirrors if an individual preferences entry is
  // missing while the configured storage directory is still available.
  await storageService.restoreAllIfNeeded();

  final initialSettings = await storageService.getSettings();
  final initialSessions = await storageService.getAllSessions();
  final initialStatistics = await storageService.getStatistics();

  BetterStackLogger.info(
    'Application initialization complete',
    data: {
      'platform': Platform.operatingSystem,
      'sessionsCount': initialSessions.length,
      'hasAzureConfig': initialSettings.azureApiKey?.isNotEmpty ?? false,
      'totalTokens': initialStatistics.totalTokens,
    },
  );

  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(storageService),
        settingsProvider.overrideWith(
          () => SettingsNotifier(initialSettings, storageService),
        ),
        sessionsListProvider.overrideWith(
          () => SessionsListNotifier(initialSessions, storageService),
        ),
        statisticsProvider.overrideWith(
          () => StatisticsNotifier(initialStatistics),
        ),
      ],
      child: const HiraganaApp(),
    ),
  );
}

/// Initialize storage folders for recordings and transcripts
Future<void> _initializeStorageFolders() async {
  try {
    Directory? directory;
    if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    if (directory == null) {
      BetterStackLogger.error('Failed to get storage directory');
      return;
    }

    // Keep generated files in an app-specific location. Android grants access
    // here without broad storage permissions.
    final basePath = '${directory.path}/Hiragana';

    // Create recordings subfolder
    final recordingsDir = Directory('$basePath/recordings');
    if (!await recordingsDir.exists()) {
      await recordingsDir.create(recursive: true);
    }

    // Create transcripts subfolder
    final transcriptsDir = Directory('$basePath/transcripts');
    if (!await transcriptsDir.exists()) {
      await transcriptsDir.create(recursive: true);
    }

    BetterStackLogger.info('Storage folders initialized successfully');
  } catch (e) {
    // Log error but don't crash the app
    BetterStackLogger.error(
      'Error initializing storage folders',
      data: {'failureType': e.runtimeType.toString()},
    );
    debugPrint('Error initializing storage folders: $e');
  }
}

/// Main application widget.
class HiraganaApp extends ConsumerWidget {
  const HiraganaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'Hiragana',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _getThemeMode(settings.themeMode),
      home: const AppNavigation(),
      builder: (context, child) {
        // Apply system UI overlay style
        final brightness = Theme.of(context).brightness;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
        );

        return child ?? const SizedBox.shrink();
      },
    );
  }

  ThemeMode _getThemeMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }
}
