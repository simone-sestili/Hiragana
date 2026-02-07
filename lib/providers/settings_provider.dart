import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/llm_entities.dart'; // Import llm_entities.dart for SimplificationStrength enum

/// Settings state notifier for managing app settings
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();
  
  void updateTheme(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }
  
  void updateProvider(String provider) {
    state = state.copyWith(selectedProvider: provider);
  }
  
  // Modified to accept an int level and convert to SimplificationStrength
  void updateSimplificationStrength(int strengthLevel) {
    final strength = SimplificationStrength.values.firstWhere(
      (s) => s.level == strengthLevel.clamp(1, 3),
      orElse: () => SimplificationStrength.moderate, // Default if not found
    );
    state = state.copyWith(simplificationStrength: strength);
  }
  
  void updateLanguage(String languageCode) {
    state = state.copyWith(languageCode: languageCode);
  }
  
  void completeOnboarding() {
    state = state.copyWith(onboardingComplete: true);
  }
  
  void updateAzureConfig({
    String? apiKey,
    String? endpoint,
    String? deploymentName,
  }) {
    state = state.copyWith(
      azureApiKey: apiKey ?? state.azureApiKey,
      azureEndpoint: endpoint ?? state.azureEndpoint,
      azureDeploymentName: deploymentName ?? state.azureDeploymentName,
    );
  }
  
  void updateGeminiConfig({String? apiKey}) {
    state = state.copyWith(geminiApiKey: apiKey ?? state.geminiApiKey);
  }
  
  void updateAutoSimplify(bool enabled) {
    state = state.copyWith(autoSimplify: enabled);
  }
  
  void updateShowRawTextByDefault(bool enabled) {
    state = state.copyWith(showRawTextByDefault: enabled);
  }
  
  void updateHapticFeedback(bool enabled) {
    state = state.copyWith(hapticFeedbackEnabled: enabled);
  }
  
  void updateKeepScreenAwake(bool enabled) {
    state = state.copyWith(keepScreenAwake: enabled);
  }
  
  void updateHighQualityAudio(bool enabled) {
    state = state.copyWith(highQualityAudio: enabled);
  }
  
  void loadSettings(AppSettings settings) {
    state = settings;
  }
  
  void resetToDefaults() {
    state = const AppSettings();
  }
}

/// Settings provider
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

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