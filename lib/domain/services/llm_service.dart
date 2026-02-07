import '../entities/llm_entities.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Abstract service interface for LLM operations.
/// 
/// This interface defines the contract that all LLM providers must implement,
/// enabling hot-swappable providers and consistent behavior across the app.
abstract class LLMService {
  /// The provider this service represents
  LLMProvider get provider;
  
  /// Whether this provider is currently configured
  bool get isConfigured;
  
  /// Available models for this provider
  List<LLMModel> get availableModels;
  
  /// Processes text according to the specified mode
  Future<Result<LLMResponse, LLMError>> processText(LLMRequest request);
  
  /// Simplifies text
  Future<Result<LLMResponse, LLMError>> simplify({
    required String text,
    required SimplificationStrength strength,
    LLMModel? model,
  });
  
  /// Clarifies text
  Future<Result<LLMResponse, LLMError>> clarify({
    required String text,
    LLMModel? model,
  });
  
  /// Compresses text
  Future<Result<LLMResponse, LLMError>> compress({
    required String text,
    LLMModel? model,
  });
  
  /// Expands text
  Future<Result<LLMResponse, LLMError>> expand({
    required String text,
    LLMModel? model,
  });
  
  /// Rephrases text
  Future<Result<LLMResponse, LLMError>> rephrase({
    required String text,
    LLMModel? model,
  });
  
  /// Structures text (converts to bullet points, etc.)
  Future<Result<LLMResponse, LLMError>> structure({
    required String text,
    LLMModel? model,
  });
  
  /// Creates an executive summary
  Future<Result<LLMResponse, LLMError>> executiveSummary({
    required String text,
    LLMModel? model,
  });
  
  /// Converts to notes format
  Future<Result<LLMResponse, LLMError>> toNotes({
    required String text,
    LLMModel? model,
  });
  
  /// Validates the current configuration
  Future<Result<bool, LLMError>> validateConfiguration();
  
  /// Estimates tokens for a given text (without API call)
  int estimateTokens(String text);
  
  /// Configures the service with credentials
  Future<Result<void, LLMError>> configure(LLMProviderConfig config);
  
  /// Disposes of any resources
  void dispose();
}

/// Manager for handling multiple LLM providers
abstract class LLMManager {
  /// Currently selected provider
  LLMProvider get currentProvider;
  
  /// Gets the service for the current provider
  LLMService get currentService;
  
  /// Gets a specific provider's service
  LLMService getService(LLMProvider provider);
  
  /// Checks if a provider is available and configured
  bool isProviderAvailable(LLMProvider provider);
  
  /// Switches the current provider
  Future<Result<void, LLMError>> switchProvider(LLMProvider provider);
  
  /// Configures a provider
  Future<Result<void, LLMError>> configureProvider(LLMProviderConfig config);
  
  /// Gets configuration for a provider
  LLMProviderConfig? getProviderConfig(LLMProvider provider);
  
  /// Processes text with the current provider
  Future<Result<LLMResponse, LLMError>> processText(LLMRequest request);
  
  /// Processes text with fallback to another provider on failure
  Future<Result<LLMResponse, LLMError>> processTextWithFallback(
    LLMRequest request, {
    LLMProvider? fallbackProvider,
  });
  
  /// Gets all configured providers
  List<LLMProvider> get configuredProviders;
  
  /// Disposes of all resources
  void dispose();
}
