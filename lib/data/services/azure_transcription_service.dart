import 'dart:io';
import 'package:dio/dio.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/result.dart';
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
  })  : _dio = dio ?? Dio(),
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
  }) async {
    if (_apiKey == null || _apiKey!.isEmpty || _endpoint == null || _endpoint!.isEmpty) {
      return Failure(TranscriptionError.failed(details: 'Azure OpenAI is not configured.'));
    }
    if (_deploymentName == null || _deploymentName!.isEmpty) {
      return Failure(TranscriptionError.failed(details: 'Azure OpenAI deployment name is missing.'));
    }

    final file = File(filePath);
    if (!await file.exists()) {
      return Failure(TranscriptionError.failed(details: 'Audio file not found.'));
    }

    try {
      final apiVersion = _apiVersion?.isNotEmpty == true ? _apiVersion! : '2024-06-01';
      final url = '$_endpoint/openai/deployments/$_deploymentName/audio/transcriptions?api-version=$apiVersion';
      final fileName = file.path.split(Platform.pathSeparator).last;

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
        ),
        'model': _deploymentName,
        'language': 'it'
        // if (!detectLanguage && languageCode != null) 'language': languageCode,
      });

      final response = await _dio.post(
        url,
        data: formData,
        options: Options(
          headers: {
            'api-key': _apiKey,
          },
          contentType: 'multipart/form-data',
        ),
      );

      final data = response.data as Map<String, dynamic>;
      final text = (data['text'] as String?)?.trim() ?? '';

      return Success(TranscriptionResult(
        text: text,
        languageCode: data['language'] as String? ?? languageCode,
        confidence: data['confidence'] as double?,
      ));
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
    return Failure(TranscriptionError.failed(details: 'Audio buffer transcription is not supported.'));
  }

  @override
  Future<Result<void, TranscriptionError>> startStreaming({
    String? languageCode,
    void Function(String partialText)? onPartialResult,
    void Function(String finalText)? onFinalResult,
    void Function(TranscriptionError error)? onError,
  }) async {
    return Failure(TranscriptionError.failed(details: 'Streaming transcription is not supported.'));
  }

  @override
  Future<Result<void, TranscriptionError>> feedAudioData(List<int> audioData) async {
    return Failure(TranscriptionError.failed(details: 'Streaming transcription is not supported.'));
  }

  @override
  Future<Result<TranscriptionResult, TranscriptionError>> stopStreaming() async {
    return Failure(TranscriptionError.failed(details: 'Streaming transcription is not supported.'));
  }

  @override
  Future<Result<List<String>, TranscriptionError>> getSupportedLanguages() async {
    return const Success([]);
  }

  @override
  Future<Result<bool, TranscriptionError>> validateConfiguration() async {
    if (_apiKey == null || _apiKey!.isEmpty || _endpoint == null || _endpoint!.isEmpty) {
      return Failure(TranscriptionError.failed(details: 'Azure OpenAI is not configured.'));
    }
    if (_deploymentName == null || _deploymentName!.isEmpty) {
      return Failure(TranscriptionError.failed(details: 'Azure OpenAI deployment name is missing.'));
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
      return TranscriptionError.failed(details: 'Invalid API key.');
    }
    if (status == 429) {
      return TranscriptionError.failed(details: 'Rate limit exceeded.');
    }
    if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
      return TranscriptionError.failed(details: 'Request timed out.');
    }
    return TranscriptionError.failed(details: e.message);
  }
}
