import '../entities/app_settings.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Repository interface for application settings.
/// 
/// Handles persistence of user preferences and API configurations.
abstract class SettingsRepository {
  /// Gets the current settings
  Future<Result<AppSettings, StorageError>> getSettings();
  
  /// Saves settings
  Future<Result<void, StorageError>> saveSettings(AppSettings settings);
  
  /// Updates a single setting value
  Future<Result<AppSettings, StorageError>> updateSetting<T>({
    required String key,
    required T value,
  });
  
  /// Resets settings to defaults
  Future<Result<AppSettings, StorageError>> resetToDefaults();
  
  /// Gets a specific setting value
  Future<Result<T?, StorageError>> getSetting<T>(String key);
  
  /// Checks if onboarding is complete
  Future<Result<bool, StorageError>> isOnboardingComplete();
  
  /// Marks onboarding as complete
  Future<Result<void, StorageError>> completeOnboarding();
  
  /// Gets the selected provider
  Future<Result<String, StorageError>> getSelectedProvider();
  
  /// Sets the selected provider
  Future<Result<void, StorageError>> setSelectedProvider(String provider);
  
  /// Securely stores an API key
  Future<Result<void, StorageError>> storeApiKey({
    required String provider,
    required String apiKey,
  });
  
  /// Retrieves a stored API key
  Future<Result<String?, StorageError>> getApiKey(String provider);
  
  /// Deletes a stored API key
  Future<Result<void, StorageError>> deleteApiKey(String provider);
  
  /// Watches settings for changes
  Stream<AppSettings> watchSettings();
}
