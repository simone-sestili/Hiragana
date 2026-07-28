import '../../domain/entities/llm_entities.dart';
import '../../domain/services/llm_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';
import '../../core/logging/betterstack_logger.dart';
import 'azure_openai_service.dart';
import 'google_gemini_service.dart';

/// LLM Manager implementation.
///
/// Manages multiple LLM providers and handles provider switching,
/// fallback logic, and configuration management.
class LLMManagerImpl implements LLMManager {
  final Map<LLMProvider, LLMService> _services = {};
  final Map<LLMProvider, LLMProviderConfig> _configs = {};
  LLMProvider _currentProvider = LLMProvider.azureOpenAI;

  LLMManagerImpl() {
    // Initialize all services
    _services[LLMProvider.azureOpenAI] = AzureOpenAIService();
    _services[LLMProvider.googleGemini] = GoogleGeminiService();
  }

  @override
  LLMProvider get currentProvider => _currentProvider;

  @override
  LLMService get currentService => _services[_currentProvider]!;

  @override
  LLMService getService(LLMProvider provider) => _services[provider]!;

  @override
  bool isProviderAvailable(LLMProvider provider) {
    return _services[provider]?.isConfigured ?? false;
  }

  @override
  List<LLMProvider> get configuredProviders {
    return LLMProvider.values.where((p) => isProviderAvailable(p)).toList();
  }

  @override
  Future<Result<void, LLMError>> switchProvider(LLMProvider provider) async {
    if (!isProviderAvailable(provider)) {
      return Failure(LLMError.notConfigured(provider: provider.displayName));
    }
    _currentProvider = provider;
    return const Success(null);
  }

  @override
  Future<Result<void, LLMError>> configureProvider(
    LLMProviderConfig config,
  ) async {
    final service = _services[config.provider];
    if (service == null) {
      return Failure(
        LLMError(
          message: 'Unknown provider: ${config.provider}',
          code: 'UNKNOWN_PROVIDER',
        ),
      );
    }

    final result = await service.configure(config);
    if (result.isSuccess) {
      _configs[config.provider] = config;
    }
    return result;
  }

  @override
  LLMProviderConfig? getProviderConfig(LLMProvider provider) {
    return _configs[provider];
  }

  @override
  Future<Result<LLMResponse, LLMError>> processText(LLMRequest request) {
    return currentService.processText(request);
  }

  @override
  Future<Result<LLMResponse, LLMError>> processTextWithFallback(
    LLMRequest request, {
    LLMProvider? fallbackProvider,
  }) async {
    // Try with current provider first
    final result = await currentService.processText(request);

    if (result.isSuccess) {
      return result;
    }

    // If failed and fallback is available, try fallback
    final fallback = fallbackProvider ?? _getAlternativeProvider();
    if (fallback != null && fallback != currentProvider) {
      final fallbackService = _services[fallback]!;
      if (fallbackService.isConfigured) {
        // Create new request with fallback provider's model
        final fallbackRequest = LLMRequest(
          text: request.text,
          mode: request.mode,
          strength: request.strength,
          provider: fallback,
          model:
              _configs[fallback]?.defaultModel ??
              LLMModel.forProvider(fallback).first,
        );
        final fallbackResult = await fallbackService.processText(
          fallbackRequest,
        );

        if (fallbackResult.isSuccess) {
          BetterStackLogger.info(
            'Fallback provider succeeded',
            data: {'fallbackProvider': fallback.displayName},
          );
        } else {
          BetterStackLogger.error(
            'Fallback provider also failed',
            data: {'fallbackProvider': fallback.displayName},
          );
        }

        return fallbackResult;
      }
    }

    BetterStackLogger.error(
      'No fallback available, returning original failure',
      data: {'primaryProvider': currentProvider.displayName},
    );
    return result; // Return original failure
  }

  LLMProvider? _getAlternativeProvider() {
    for (final provider in LLMProvider.values) {
      if (provider != _currentProvider && isProviderAvailable(provider)) {
        return provider;
      }
    }
    return null;
  }

  @override
  void dispose() {
    for (final service in _services.values) {
      service.dispose();
    }
    _services.clear();
    _configs.clear();
  }
}
