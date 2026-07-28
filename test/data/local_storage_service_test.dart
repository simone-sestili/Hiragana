import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/core/constants/app_constants.dart';
import 'package:hiragana/data/storage/local_storage_service.dart';
import 'package:hiragana/domain/entities/app_settings.dart';
import 'package:hiragana/domain/entities/usage_statistics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorageService storage;

  Future<void> initialize([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    storage = LocalStorageService();
    await storage.init();
  }

  group('LocalStorageService', () {
    test('returns safe defaults when storage is empty', () async {
      await initialize();

      expect(await storage.getSettings(), const AppSettings());
      expect(await storage.getAllSessions(), isEmpty);
      expect(await storage.getStatistics(), const UsageStatistics());
    });

    test('persists and restores settings', () async {
      await initialize();
      const settings = AppSettings(
        themeMode: AppThemeMode.light,
        languageCode: 'en',
        geminiApiKey: 'fixture-key',
      );

      await storage.saveSettings(settings);

      expect(await storage.getSettings(), settings);
    });

    test('falls back to defaults for malformed settings JSON', () async {
      await initialize({StorageKeys.settings: '{not-json'});

      expect(await storage.getSettings(), const AppSettings());
    });

    test(
      'loads sessions and supports lookup without platform plugins',
      () async {
        final session = buildSession();
        await initialize({
          'sessions': jsonEncode([session.toJson()]),
        });

        expect(await storage.getAllSessions(), [session]);
        expect(await storage.getSession(session.id), session);
        expect(await storage.getSession('missing'), isNull);
        expect(await storage.getBlock('block-1'), session.blocks.single);
      },
    );

    test('persists and restores aggregate statistics', () async {
      await initialize();
      const statistics = UsageStatistics(totalSessions: 3, totalTokens: 120);

      await storage.saveStatistics(statistics);

      expect(await storage.getStatistics(), statistics);
    });
  });
}
