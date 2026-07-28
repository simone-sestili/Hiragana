import 'dart:io';
import 'package:dio/dio.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/result.dart';
import '../../core/logging/betterstack_logger.dart';
import '../../data/audio/audio_chunker.dart';
import '../../domain/services/transcription_service.dart';

/// Azure OpenAI transcription service implementation.
///
/// Uses the Azure OpenAI audio transcription endpoint with multipart form data
/// to mirror the base request flow: file + model.
class AzureTranscriptionService implements TranscriptionService {
  final Dio _dio;
  final String? _apiKey;
  final String? _endpoint;
  final String? _deploymentName;
  final String? _apiVersion;

  AzureTranscriptionService({
    Dio? dio,
    required String? apiKey,
    required String? endpoint,
    required String? deploymentName,
    required String? apiVersion,
  }) : _dio = dio ?? Dio(),
       _apiKey = apiKey,
       _endpoint = endpoint,
       _deploymentName = deploymentName,
       _apiVersion = apiVersion;

  @override
  bool get supportsStreaming => false;

  @override
  Future<Result<TranscriptionResult, TranscriptionError>> transcribeFile(
    String filePath, {
    String? languageCode,
    bool detectLanguage = true,
    Duration? audioDuration,
  }) async {
    BetterStackLogger.info(
      'Transcription started',
      data: {
        'languageCode': languageCode,
        'detectLanguage': detectLanguage,
        'audioDuration': audioDuration?.inSeconds,
        'hasApiKey': _apiKey?.isNotEmpty ?? false,
        'hasDeployment': _deploymentName?.isNotEmpty ?? false,
      },
    );

    if (_apiKey == null ||
        _apiKey.isEmpty ||
        _endpoint == null ||
        _endpoint.isEmpty) {
      return Failure(
        TranscriptionError.failed(details: 'Azure OpenAI is not configured.'),
      );
    }
    if (_deploymentName == null || _deploymentName.isEmpty) {
      return Failure(
        TranscriptionError.failed(
          details: 'Azure OpenAI deployment name is missing.',
        ),
      );
    }

    final file = File(filePath);
    if (!await file.exists()) {
      BetterStackLogger.error('Audio file not found');
      return Failure(
        TranscriptionError.failed(details: 'Audio file not found.'),
      );
    }

    // ── Chunk long recordings to work around the ~10 min API limit ────
    List<String> chunkPaths;
    bool didChunk = false;
    try {
      chunkPaths = await AudioChunker.splitIfNeeded(
        filePath: filePath,
        duration: audioDuration ?? Duration.zero,
      );
      didChunk = chunkPaths.length > 1;
    } catch (e) {
      BetterStackLogger.error(
        'Audio chunking failed',
        data: {'failureType': e.runtimeType.toString()},
      );
      return Failure(
        TranscriptionError.failed(details: 'Failed to prepare audio: $e'),
      );
    }

    // ── Transcribe each chunk and aggregate ───────────────────────────
    final textParts = <String>[];
    int totalInputTokens = 0;
    int totalOutputTokens = 0;

    try {
      for (int i = 0; i < chunkPaths.length; i++) {
        if (didChunk) {
          BetterStackLogger.info(
            'Transcribing audio chunk',
            data: {'chunkIndex': i + 1, 'chunkCount': chunkPaths.length},
          );
        }

        final result = await _transcribeSingleFile(
          chunkPaths[i],
          languageCode: languageCode,
          detectLanguage: detectLanguage,
        );

        if (result.isFailure) {
          return result; // propagate the first error
        }

        final tr = result.valueOrNull!;
        textParts.add(tr.text);
        totalInputTokens += tr.inputTokens;
        totalOutputTokens += tr.outputTokens;
      }
    } finally {
      if (didChunk) {
        await AudioChunker.cleanupChunks(chunkPaths);
      }
    }

    final fullText = textParts.join(' ');

    BetterStackLogger.info(
      'Transcription complete',
      data: {
        'chunks': chunkPaths.length,
        'textLength': fullText.length,
        'totalInputTokens': totalInputTokens,
        'totalOutputTokens': totalOutputTokens,
      },
    );

    return Success(
      TranscriptionResult(
        text: fullText,
        inputTokens: totalInputTokens,
        outputTokens: totalOutputTokens,
      ),
    );
  }

  /// Transcribes a single audio file (no chunking).
  Future<Result<TranscriptionResult, TranscriptionError>> _transcribeSingleFile(
    String filePath, {
    String? languageCode,
    bool detectLanguage = true,
  }) async {
    final file = File(filePath);
    try {
      final apiVersion = _apiVersion?.isNotEmpty == true
          ? _apiVersion!
          : '2024-06-01';
      final url =
          '$_endpoint/openai/deployments/$_deploymentName/audio/transcriptions?api-version=$apiVersion';
      final fileName = file.path.split(Platform.pathSeparator).last;
      final fileSize = await file.length();

      BetterStackLogger.debug(
        'Sending transcription...',
        data: {'fileSizeBytes': fileSize},
      );

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
        'model': _deploymentName,
        if (!detectLanguage && languageCode != null) 'language': languageCode,
      });

      final stopwatch = Stopwatch()..start();
      final response = await _dio.post(
        url,
        data: formData,
        options: Options(
          headers: {'api-key': _apiKey},
          contentType: 'multipart/form-data',
        ),
      );

      stopwatch.stop();

      final data = response.data as Map<String, dynamic>;
      final text = (data['text'] as String?)?.trim() ?? '';

      // Parse token usage from API response
      int inputTokens = 0;
      int outputTokens = 0;
      final usage = data['usage'] as Map<String, dynamic>?;
      if (usage != null) {
        inputTokens = usage['input_tokens'] as int? ?? 0;
        outputTokens = usage['output_tokens'] as int? ?? 0;
      }

      BetterStackLogger.info(
        'Chunk transcription successful',
        data: {
          'textLength': text.length,
          'processingTimeMs': stopwatch.elapsedMilliseconds,
          'inputTokens': inputTokens,
          'outputTokens': outputTokens,
        },
      );

      return Success(
        TranscriptionResult(
          text: text,
          inputTokens: inputTokens,
          outputTokens: outputTokens,
        ),
      );
    } on DioException catch (e) {
      return Failure(_handleDioError(e));
    } catch (e) {
      return Failure(TranscriptionError.failed(details: e.toString()));
    }
  }

  @override
  Future<Result<TranscriptionResult, TranscriptionError>> transcribeAudio(
    List<int> audioData, {
    String? languageCode,
    bool detectLanguage = true,
    String format = 'wav',
  }) async {
    return Failure(
      TranscriptionError.failed(
        details: 'Audio buffer transcription is not supported.',
      ),
    );
  }

  @override
  Future<Result<void, TranscriptionError>> startStreaming({
    String? languageCode,
    void Function(String partialText)? onPartialResult,
    void Function(String finalText)? onFinalResult,
    void Function(TranscriptionError error)? onError,
  }) async {
    return Failure(
      TranscriptionError.failed(
        details: 'Streaming transcription is not supported.',
      ),
    );
  }

  @override
  Future<Result<void, TranscriptionError>> feedAudioData(
    List<int> audioData,
  ) async {
    return Failure(
      TranscriptionError.failed(
        details: 'Streaming transcription is not supported.',
      ),
    );
  }

  @override
  Future<Result<TranscriptionResult, TranscriptionError>>
  stopStreaming() async {
    return Failure(
      TranscriptionError.failed(
        details: 'Streaming transcription is not supported.',
      ),
    );
  }

  @override
  Future<Result<List<String>, TranscriptionError>>
  getSupportedLanguages() async {
    return const Success([]);
  }

  @override
  Future<Result<bool, TranscriptionError>> validateConfiguration() async {
    if (_apiKey == null ||
        _apiKey.isEmpty ||
        _endpoint == null ||
        _endpoint.isEmpty) {
      return Failure(
        TranscriptionError.failed(details: 'Azure OpenAI is not configured.'),
      );
    }
    if (_deploymentName == null || _deploymentName.isEmpty) {
      return Failure(
        TranscriptionError.failed(
          details: 'Azure OpenAI deployment name is missing.',
        ),
      );
    }
    return const Success(true);
  }

  @override
  void dispose() {
    _dio.close();
  }

  TranscriptionError _handleDioError(DioException e) {
    final status = e.response?.statusCode;
    if (status == 401) {
      BetterStackLogger.warn('Transcription authentication failed');
      return TranscriptionError.failed(details: 'Invalid API key.');
    }
    if (status == 429) {
      BetterStackLogger.warn('Transcription rate limit exceeded');
      return TranscriptionError.failed(details: 'Rate limit exceeded.');
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      BetterStackLogger.warn(
        'Transcription request timed out',
        data: {'type': e.type.name},
      );
      return TranscriptionError.failed(details: 'Request timed out.');
    }
    BetterStackLogger.error(
      'Transcription unhandled error',
      data: {'statusCode': status, 'failureType': e.type.name},
    );
    return TranscriptionError.failed(details: e.message);
  }
}
