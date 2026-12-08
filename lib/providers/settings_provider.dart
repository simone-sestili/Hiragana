import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/llm_entities.dart'; // Import llm_entities.dart for SimplificationStrength enum
import 'service_providers.dart';
import '../data/storage/local_storage_service.dart';

/// Settings state notifier for managing app settings
class SettingsNotifier extends Notifier<AppSettings> {
  SettingsNotifier([this._initialSettings, this._storageOverride]);

  final AppSettings? _initialSettings;
  final LocalStorageService? _storageOverride;
  late final LocalStorageService _storage;

  @override
  AppSettings build() {
    _storage = _storageOverride ?? ref.read(localStorageProvider);
    return _initialSettings ?? const AppSettings();
  }

  void _persist() {
    _storage.saveSettings(state);
  }

  void updateTheme(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persist();
  }

  void updateProvider(String provider) {
    state = state.copyWith(selectedProvider: provider);
    _persist();
  }

  // Modified to accept an int level and convert to SimplificationStrength
  void updateSimplificationStrength(int strengthLevel) {
    final strength = SimplificationStrength.values.firstWhere(
      (s) => s.level == strengthLevel.clamp(1, 3),
      orElse: () => SimplificationStrength.moderate, // Default if not found
    );
    state = state.copyWith(simplificationStrength: strength);
    _persist();
  }

  void updateLanguage(String languageCode) {
    state = state.copyWith(languageCode: languageCode);
    _persist();
  }

  void completeOnboarding() {
    state = state.copyWith(onboardingComplete: true);
    _persist();
  }

  void updateAzureConfig({
    String? apiKey,
    String? endpoint,
    String? deploymentName,
    String? apiVersion,
  }) {
    state = state.copyWith(
      azureApiKey: apiKey?.trim() ?? state.azureApiKey,
      azureEndpoint:
          endpoint?.trim().replaceAll(RegExp(r'^/+|/+$'), '') ??
          state.azureEndpoint,
      azureDeploymentName: deploymentName?.trim() ?? state.azureDeploymentName,
      azureApiVersion: apiVersion?.trim() ?? state.azureApiVersion,
    );
    _persist();
  }

  void updateGeminiConfig({String? apiKey}) {
    state = state.copyWith(geminiApiKey: apiKey?.trim() ?? state.geminiApiKey);
    _persist();
  }

  void updateAutoSimplify(bool enabled) {
    state = state.copyWith(autoSimplify: enabled);
    _persist();
  }

  void updateShowRawTextByDefault(bool enabled) {
    state = state.copyWith(showRawTextByDefault: enabled);
    _persist();
  }

  void updateHapticFeedback(bool enabled) {
    state = state.copyWith(hapticFeedbackEnabled: enabled);
    _persist();
  }

  void updateKeepScreenAwake(bool enabled) {
    state = state.copyWith(keepScreenAwake: enabled);
    _persist();
  }

  void updateHighQualityAudio(bool enabled) {
    state = state.copyWith(highQualityAudio: enabled);
    _persist();
  }

  void updateStoragePath(String path) {
    state = state.copyWith(storagePath: path);
    _persist();
  }

  void updateTelegramChatId(String chatId) {
    state = state.copyWith(telegramChatId: chatId.trim());
    _persist();
  }

  void addCampfireDestination() {
    state = state.copyWith(
      campfireDestinations: [
        ...state.campfireDestinations,
        CampfireDestination(id: const Uuid().v4()),
      ],
    );
    _persist();
  }

  void updateCampfireDestination(String id, {String? alias, String? sendUrl}) {
    state = state.copyWith(
      campfireDestinations: [
        for (final d in state.campfireDestinations)
          d.id == id
              ? d.copyWith(alias: alias?.trim(), sendUrl: sendUrl?.trim())
              : d,
      ],
    );
    _persist();
  }

  void removeCampfireDestination(String id) {
    state = state.copyWith(
      campfireDestinations: [
        for (final d in state.campfireDestinations)
          if (d.id != id) d,
      ],
    );
    _persist();
  }

  void updateSendTarget(String target) {
    state = state.copyWith(sendTarget: target);
    _persist();
  }

  void loadSettings(AppSettings settings) {
    state = settings;
    _persist();
  }

  void resetToDefaults() {
    state = const AppSettings();
    _persist();
  }
}

/// Settings provider
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Theme mode provider derived from settings
final themeModeProvider = Provider<AppThemeMode>((ref) {
  return ref.watch(settingsProvider).themeMode;
});

/// Selected provider derived from settings
final selectedProviderKeyProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider).selectedProvider;
});

/// Simplification strength derived from settings
final simplificationStrengthProvider = Provider<SimplificationStrength>((ref) {
  return ref.watch(settingsProvider).simplificationStrength;
});

/// Whether Azure is configured
final isAzureConfiguredProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).isAzureConfigured;
});

/// Whether Gemini is configured
final isGeminiConfiguredProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).isGeminiConfigured;
});

/// Whether any provider is configured
final hasConfiguredProviderProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).hasConfiguredProvider;
});
