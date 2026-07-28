import 'dart:async';
import 'package:dio/dio.dart';
import '../../domain/entities/llm_entities.dart';
import '../../domain/services/llm_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';
import '../../core/logging/betterstack_logger.dart';
import 'prompt_templates.dart';

/// Google Gemini LLM Service implementation.
///
/// Supports Gemini Pro and Gemini 1.5 models through
/// Google AI Studio API.
class GoogleGeminiService implements LLMService {
  final Dio _dio;
  LLMProviderConfig? _config;

  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  GoogleGeminiService({Dio? dio}) : _dio = dio ?? Dio();

  @override
  LLMProvider get provider => LLMProvider.googleGemini;

  @override
  bool get isConfigured => _config?.isConfigured ?? false;

  @override
  List<LLMModel> get availableModels =>
      LLMModel.forProvider(LLMProvider.googleGemini);

  @override
  Future<Result<void, LLMError>> configure(LLMProviderConfig config) async {
    BetterStackLogger.debug(
      'Configuring Google Gemini service',
      data: {'hasApiKey': config.apiKey.isNotEmpty},
    );

    if (config.provider != LLMProvider.googleGemini) {
      return Failure(LLMError.notConfigured(provider: 'Google Gemini'));
    }
    _config = config.copyWith(isConfigured: true);
    return const Success(null);
  }

  @override
  Future<Result<LLMResponse, LLMError>> processText(LLMRequest request) async {
    if (!isConfigured) {
      return Failure(LLMError.notConfigured(provider: 'Google Gemini'));
    }

    final prompt = _getPromptForMode(
      request.text,
      request.mode,
      request.strength,
    );
    final stopwatch = Stopwatch()..start();

    try {
      final modelId = request.model.modelId;
      final url =
          '$_baseUrl/models/$modelId:generateContent?key=${_config!.apiKey}';

      final response = await _dio.post(
        url,
        options: Options(headers: {'Content-Type': 'application/json'}),
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 4096},
        },
      );

      stopwatch.stop();

      final data = response.data;
      final candidate = data['candidates'][0];
      final content = candidate['content']['parts'][0]['text'] as String;

      // Gemini doesn't always return token counts, so we estimate
      final usageMetadata = data['usageMetadata'] as Map<String, dynamic>?;
      final inputTokens =
          usageMetadata?['promptTokenCount'] as int? ?? estimateTokens(prompt);
      final outputTokens =
          usageMetadata?['candidatesTokenCount'] as int? ??
          estimateTokens(content);

      BetterStackLogger.info(
        'Google Gemini request successful',
        data: {
          'processingTimeMs': stopwatch.elapsedMilliseconds,
          'inputTokens': inputTokens,
          'outputTokens': outputTokens,
          'totalTokens': inputTokens + outputTokens,
          'finishReason': candidate['finishReason'],
          'hadUsageMetadata': usageMetadata != null,
        },
      );

      return Success(
        LLMResponse(
          processedText: content.trim(),
          inputTokens: inputTokens,
          outputTokens: outputTokens,
          totalTokens: inputTokens + outputTokens,
          processingTime: stopwatch.elapsed,
          provider: provider,
          model: request.model,
          finishReason: candidate['finishReason'] as String?,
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
    if (e.response?.statusCode == 400) {
      final error = e.response?.data;
      if (error != null && error.toString().contains('API_KEY')) {
        BetterStackLogger.warn(
          'Google Gemini authentication failed - invalid API key',
        );
        return LLMError.invalidApiKey(provider: 'Google Gemini');
      }
    }
    if (e.response?.statusCode == 429) {
      BetterStackLogger.warn('Google Gemini rate limit exceeded');
      return const LLMError(
        message: 'Rate limit exceeded. Please wait before trying again.',
        code: 'RATE_LIMIT',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      BetterStackLogger.warn(
        'Google Gemini request timed out',
        data: {'type': e.type.name},
      );
      return const LLMError(
        message: 'Request timed out. Please try again.',
        code: 'TIMEOUT',
      );
    }
    BetterStackLogger.error(
      'Google Gemini unhandled error',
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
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
        model: model ?? _config?.defaultModel ?? LLMModel.gemini15Flash,
      ),
    );
  }

  @override
  Future<Result<bool, LLMError>> validateConfiguration() async {
    if (!isConfigured) {
      return Failure(LLMError.notConfigured(provider: 'Google Gemini'));
    }

    final result = await simplify(
      text: 'test',
      strength: SimplificationStrength.light,
    );

    return result.map((_) => true);
  }

  @override
  int estimateTokens(String text) {
    // Rough estimation for Gemini
    return (text.length / 4).ceil();
  }

  @override
  void dispose() {
    _dio.close();
  }
}
