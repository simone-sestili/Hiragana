import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart'; // <-- add this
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
  
  // Request storage permission at startup
  await _requestStoragePermission();
  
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

  // Try to restore from external backup if SharedPreferences is empty
  // (e.g. after app reinstall)
  await storageService.restoreAllIfNeeded();

  final initialSettings = await storageService.getSettings();
  final initialSessions = await storageService.getAllSessions();
  final initialStatistics = await storageService.getStatistics();
  
  BetterStackLogger.info('========== APPLICATION INITIALIZATION COMPLETE ==========', data: {
    'platform': Platform.operatingSystem,
    'version': Platform.operatingSystemVersion,
    'sessionsCount': initialSessions.length,
    'hasAzureConfig': initialSettings.azureApiKey?.isNotEmpty ?? false,
    'totalTokens': initialStatistics.totalTokens,
  });
  
  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(storageService),
        settingsProvider.overrideWith(() => SettingsNotifier(initialSettings, storageService)),
        sessionsListProvider.overrideWith(() => SessionsListNotifier(initialSessions, storageService)),
        statisticsProvider.overrideWith(() => StatisticsNotifier(initialStatistics)),
      ],
      child: const HiraganaApp(),
    ),
  );
}

/// Request storage permission for Android
Future<void> _requestStoragePermission() async {
  final status = await Permission.storage.request();
  if (!status.isGranted) {
    // For Android 13+ (API 33+), try manageExternalStorage
    final manageStatus = await Permission.manageExternalStorage.request();
    if (!manageStatus.isGranted) {
      BetterStackLogger.error('Storage permission denied', data: {
        'storageStatus': status.name,
        'manageStatus': manageStatus.name,
      });
      debugPrint('Storage permission not granted');
    } else {
      BetterStackLogger.info('Manage external storage permission granted');
    }
  }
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
    
    // Create default path: main storage / Recordings / Hiragana
    String basePath;
    if (Platform.isAndroid) {
      // On Android, navigate to the external storage root
      final pathSegments = directory.path.split('/');
      final storageIndex = pathSegments.indexWhere((s) => s == 'storage');
      if (storageIndex != -1 && pathSegments.length > storageIndex + 2) {
        final baseDir = pathSegments.sublist(0, storageIndex + 3).join('/');
        basePath = '$baseDir/Recordings/Hiragana';
      } else {
        basePath = '${directory.path}/Recordings/Hiragana';
      }
    } else {
      basePath = '${directory.path}/Recordings/Hiragana';
    }
    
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
    
    BetterStackLogger.info('Storage folders initialized successfully', data: {
      'recordingsPath': recordingsDir.path,
      'transcriptsPath': transcriptsDir.path,
    });
  } catch (e) {
    // Log error but don't crash the app
    BetterStackLogger.error('Error initializing storage folders', data: {
      'error': e.toString(),
    });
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
