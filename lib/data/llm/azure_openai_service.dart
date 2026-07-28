import 'dart:async';
import 'package:dio/dio.dart';
import '../../domain/entities/llm_entities.dart';
import '../../domain/services/llm_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';
import '../../core/logging/betterstack_logger.dart';
import 'prompt_templates.dart';

/// Azure OpenAI LLM Service implementation.
///
/// Supports GPT-4, GPT-4 Turbo, and GPT-4o models through
/// Azure OpenAI Service endpoints.
class AzureOpenAIService implements LLMService {
  final Dio _dio;
  LLMProviderConfig? _config;

  AzureOpenAIService({Dio? dio}) : _dio = dio ?? Dio();

  @override
  LLMProvider get provider => LLMProvider.azureOpenAI;

  @override
  bool get isConfigured => _config?.isConfigured ?? false;

  @override
  List<LLMModel> get availableModels =>
      LLMModel.forProvider(LLMProvider.azureOpenAI);

  @override
  Future<Result<void, LLMError>> configure(LLMProviderConfig config) async {
    BetterStackLogger.debug(
      'Configuring Azure OpenAI service',
      data: {
        'hasDeployment': config.deploymentName?.isNotEmpty ?? false,
        'hasApiKey': config.apiKey.isNotEmpty,
      },
    );

    if (config.provider != LLMProvider.azureOpenAI) {
      return Failure(LLMError.notConfigured(provider: 'Azure OpenAI'));
    }
    _config = config.copyWith(isConfigured: true);
    return const Success(null);
  }

  @override
  Future<Result<LLMResponse, LLMError>> processText(LLMRequest request) async {
    if (!isConfigured) {
      return Failure(LLMError.notConfigured(provider: 'Azure OpenAI'));
    }

    final prompt = _getPromptForMode(
      request.text,
      request.mode,
      request.strength,
    );
    final stopwatch = Stopwatch()..start();

    try {
      final endpoint = _config!.endpoint!;
      final deployment = _config!.deploymentName ?? request.model.modelId;
      final url =
          '$endpoint/openai/deployments/$deployment/chat/completions?api-version=2024-02-15-preview';

      final response = await _dio.post(
        url,
        options: Options(
          headers: {
            'api-key': _config!.apiKey,
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 4096,
          'temperature': 0.7,
        },
      );

      stopwatch.stop();

      final data = response.data;
      final choice = data['choices'][0];
      final usage = data['usage'];

      BetterStackLogger.info(
        'Azure OpenAI request successful',
        data: {
          'processingTimeMs': stopwatch.elapsedMilliseconds,
          'inputTokens': usage['prompt_tokens'],
          'outputTokens': usage['completion_tokens'],
          'totalTokens': usage['total_tokens'],
          'finishReason': choice['finish_reason'],
        },
      );

      return Success(
        LLMResponse(
          processedText: choice['message']['content'].toString().trim(),
          inputTokens: usage['prompt_tokens'] as int,
          outputTokens: usage['completion_tokens'] as int,
          totalTokens: usage['total_tokens'] as int,
          processingTime: stopwatch.elapsed,
          provider: provider,
          model: request.model,
          finishReason: choice['finish_reason'] as String?,
        ),
      );
    } on DioException catch (e) {
      return Failure(_handleDioError(e));
    } catch (e) {
      return Failure(LLMError.processingFailed(details: e.toString()));
    }
  }

  String _getPromptForMode(
    String text,
    RewriteMode mode,
    SimplificationStrength strength,
  ) {
    return switch (mode) {
      RewriteMode.simplify => PromptTemplates.simplify(text, strength.level),
      RewriteMode.clarify => PromptTemplates.clarify(text),
      RewriteMode.compress => PromptTemplates.compress(text),
      RewriteMode.expand => PromptTemplates.expand(text),
      RewriteMode.rephrase => PromptTemplates.rephrase(text),
      RewriteMode.structure => PromptTemplates.structure(text),
      RewriteMode.executive => PromptTemplates.executiveSummary(text),
      RewriteMode.notes => PromptTemplates.toNotes(text),
    };
  }

  LLMError _handleDioError(DioException e) {
    if (e.response?.statusCode == 401) {
      BetterStackLogger.warn(
        'Azure OpenAI authentication failed - invalid API key',
      );
      return LLMError.invalidApiKey(provider: 'Azure OpenAI');
    }
    if (e.response?.statusCode == 429) {
      BetterStackLogger.warn('Azure OpenAI rate limit exceeded');
      return const LLMError(
        message: 'Rate limit exceeded. Please wait before trying again.',
        code: 'RATE_LIMIT',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      BetterStackLogger.warn(
        'Azure OpenAI request timed out',
        data: {'type': e.type.name},
      );
      return const LLMError(
        message: 'Request timed out. Please try again.',
        code: 'TIMEOUT',
      );
    }
    BetterStackLogger.error(
      'Azure OpenAI unhandled error',
      data: {'statusCode': e.response?.statusCode, 'failureType': e.type.name},
    );
    return LLMError.processingFailed(details: e.message);
  }

  @override
  Future<Result<LLMResponse, LLMError>> simplify({
    required String text,
    required SimplificationStrength strength,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.simplify,
        strength: strength,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> clarify({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.clarify,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> compress({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.compress,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> expand({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.expand,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> rephrase({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.rephrase,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> structure({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.structure,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> executiveSummary({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.executive,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<LLMResponse, LLMError>> toNotes({
    required String text,
    LLMModel? model,
  }) {
    return processText(
      LLMRequest(
        text: text,
        mode: RewriteMode.notes,
        strength: SimplificationStrength.moderate,
        provider: provider,
        model: model ?? _config?.defaultModel ?? LLMModel.gpt4o,
      ),
    );
  }

  @override
  Future<Result<bool, LLMError>> validateConfiguration() async {
    if (!isConfigured) {
      return Failure(LLMError.notConfigured(provider: 'Azure OpenAI'));
    }

    // Make a minimal API call to validate
    final result = await simplify(
      text: 'test',
      strength: SimplificationStrength.light,
    );

    return result.map((_) => true);
  }

  @override
  int estimateTokens(String text) {
    // Rough estimation: ~4 chars per token for English
    return (text.length / 4).ceil();
  }

  @override
  void dispose() {
    _dio.close();
  }
}
