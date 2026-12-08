import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/domain/entities/app_settings.dart';
import 'package:hiragana/domain/entities/llm_entities.dart';

void main() {
  group('AppSettings', () {
    test('uses safe defaults with no provider configured', () {
      const settings = AppSettings();

      expect(settings.themeMode, AppThemeMode.dark);
      expect(settings.selectedProvider, 'azure');
      expect(settings.hasConfiguredProvider, isFalse);
      expect(settings.autoSimplify, isTrue);
      expect(settings.campfireSendUrl, isNull);
      expect(settings.sendMode, SendMode.telegram);
    });

    test('detects configured providers', () {
      const azure = AppSettings(
        azureApiKey: 'azure-key',
        azureEndpoint: 'https://example.test',
      );
      const gemini = AppSettings(geminiApiKey: 'gemini-key');

      expect(azure.isAzureConfigured, isTrue);
      expect(azure.hasConfiguredProvider, isTrue);
      expect(gemini.isGeminiConfigured, isTrue);
      expect(gemini.hasConfiguredProvider, isTrue);
    });

    test('round-trips every persisted setting through JSON', () {
      const original = AppSettings(
        themeMode: AppThemeMode.light,
        selectedProvider: 'gemini',
        simplificationStrength: SimplificationStrength.strong,
        languageCode: 'en',
        onboardingComplete: true,
        azureApiKey: 'azure-key',
        azureEndpoint: 'https://example.test',
        azureDeploymentName: 'deployment',
        azureApiVersion: '2026-01-01',
        geminiApiKey: 'gemini-key',
        storagePath: '/recordings',
        autoSimplify: false,
        showRawTextByDefault: true,
        hapticFeedbackEnabled: false,
        keepScreenAwake: false,
        highQualityAudio: false,
        telegramChatId: '123',
        campfireSendUrl:
            'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes',
        sendMode: SendMode.both,
      );

      expect(AppSettings.fromJson(original.toJson()), original);
    });

    test('falls back safely when enum values are unknown', () {
      final settings = AppSettings.fromJson({
        'themeMode': 'future-theme',
        'simplificationStrength': 99,
        'sendMode': 'carrier-pigeon',
      });

      expect(settings.sendMode, SendMode.telegram);
      expect(settings.themeMode, AppThemeMode.dark);
      expect(settings.simplificationStrength, SimplificationStrength.moderate);
    });
  });
}
