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
      expect(settings.campfireDestinations, isEmpty);
      expect(settings.activeSendTarget, SendTarget.telegram);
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
        campfireDestinations: [
          CampfireDestination(
            id: 'home',
            alias: 'PC casa',
            sendUrl:
                'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes',
          ),
        ],
        sendTarget: SendTarget.all,
      );

      expect(AppSettings.fromJson(original.toJson()), original);
    });

    test('falls back safely when enum values are unknown', () {
      final settings = AppSettings.fromJson({
        'themeMode': 'future-theme',
        'simplificationStrength': 99,
        'sendTarget': 'carrier-pigeon',
      });

      expect(settings.activeSendTarget, SendTarget.telegram);
      expect(settings.themeMode, AppThemeMode.dark);
      expect(settings.simplificationStrength, SimplificationStrength.moderate);
    });

    test('moves the single send URL of older settings into a computer', () {
      const url =
          'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes';

      final both = AppSettings.fromJson({
        'campfireSendUrl': url,
        'sendMode': 'both',
      });
      final campfire = AppSettings.fromJson({
        'campfireSendUrl': url,
        'sendMode': 'campfire',
      });

      expect(both.campfireDestinations.single.sendUrl, url);
      expect(both.activeSendTarget, SendTarget.all);
      expect(
        campfire.activeSendTarget,
        campfire.campfireDestinations.single.id,
      );
    });

    test('ignores an empty legacy URL and a destination without an id', () {
      final settings = AppSettings.fromJson({
        'campfireSendUrl': '  ',
        'sendMode': 'campfire',
      });
      final broken = AppSettings.fromJson({
        'campfireDestinations': [
          {'alias': 'no id'},
        ],
      });

      expect(settings.campfireDestinations, isEmpty);
      expect(settings.activeSendTarget, SendTarget.telegram);
      expect(broken.campfireDestinations, isEmpty);
    });

    test('falls back to Telegram when the target computer is gone', () {
      const home = CampfireDestination(id: 'home');

      expect(
        const AppSettings(
          campfireDestinations: [home],
          sendTarget: 'home',
        ).activeSendTarget,
        'home',
      );
      expect(
        const AppSettings(sendTarget: 'home').activeSendTarget,
        SendTarget.telegram,
      );
      expect(
        const AppSettings(sendTarget: SendTarget.all).activeSendTarget,
        SendTarget.telegram,
      );
    });
  });
}
