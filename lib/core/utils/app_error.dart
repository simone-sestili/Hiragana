import '../logging/betterstack_logger.dart';

void _reportAppError(
  String category,
  String code, {
  Map<String, Object?>? data,
}) {
  BetterStackLogger.error(
    'Application error',
    data: {'category': category, 'code': code, ...?data},
  );
}

sealed class AppError implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;

  const AppError({
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => 'AppError($code): $message';
}

/// Network-related errors
final class NetworkError extends AppError {
  final int? statusCode;

  const NetworkError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
    this.statusCode,
  });

  /// No internet connection
  factory NetworkError.noConnection() {
    final message =
        'No internet connection. Please check your network settings.';
    _reportAppError('network', 'NO_CONNECTION');
    return NetworkError(message: message, code: 'NO_CONNECTION');
  }

  /// Request timeout
  factory NetworkError.timeout() {
    final message = 'Request timed out. Please try again.';
    _reportAppError('network', 'TIMEOUT');
    return NetworkError(message: message, code: 'TIMEOUT');
  }

  /// Server error
  factory NetworkError.server({int? statusCode, String? details}) {
    final message = details ?? 'Server error occurred. Please try again later.';
    _reportAppError(
      'network',
      'SERVER_ERROR',
      data: {'statusCode': statusCode},
    );
    return NetworkError(
      message: message,
      code: 'SERVER_ERROR',
      statusCode: statusCode,
    );
  }

  /// Unauthorized
  factory NetworkError.unauthorized() {
    final message =
        'Authentication required. Please check your API credentials.';
    _reportAppError('network', 'UNAUTHORIZED');
    return NetworkError(
      message: message,
      code: 'UNAUTHORIZED',
      statusCode: 401,
    );
  }

  /// Rate limited
  factory NetworkError.rateLimited() {
    final message =
        'Too many requests. Please wait a moment before trying again.';
    _reportAppError('network', 'RATE_LIMITED');
    return NetworkError(
      message: message,
      code: 'RATE_LIMITED',
      statusCode: 429,
    );
  }
}

/// Storage-related errors
final class StorageError extends AppError {
  const StorageError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });

  /// Failed to read data
  factory StorageError.readFailed({String? details}) {
    final message = details ?? 'Failed to read data from storage.';
    _reportAppError('storage', 'READ_FAILED');
    return StorageError(message: message, code: 'READ_FAILED');
  }

  /// Failed to write data
  factory StorageError.writeFailed({String? details}) {
    final message = details ?? 'Failed to save data.';
    _reportAppError('storage', 'WRITE_FAILED');
    return StorageError(message: message, code: 'WRITE_FAILED');
  }

  /// Data not found
  factory StorageError.notFound({String? entityType}) {
    final message = entityType != null
        ? '$entityType not found.'
        : 'Requested data not found.';
    _reportAppError('storage', 'NOT_FOUND');
    return StorageError(message: message, code: 'NOT_FOUND');
  }

  /// Storage full
  factory StorageError.storageFull() {
    final message = 'Storage is full. Please free up some space.';
    _reportAppError('storage', 'STORAGE_FULL');
    return StorageError(message: message, code: 'STORAGE_FULL');
  }
}

/// Audio-related errors
final class AudioError extends AppError {
  const AudioError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });

  /// Microphone permission denied
  factory AudioError.permissionDenied() {
    final message = 'Microphone permission is required for recording.';
    _reportAppError('audio', 'PERMISSION_DENIED');
    return AudioError(message: message, code: 'PERMISSION_DENIED');
  }

  /// Recording failed
  factory AudioError.recordingFailed({String? details}) {
    final message = details ?? 'Failed to start recording.';
    _reportAppError('audio', 'RECORDING_FAILED');
    return AudioError(message: message, code: 'RECORDING_FAILED');
  }

  /// Playback failed
  factory AudioError.playbackFailed({String? details}) {
    final message = details ?? 'Failed to play audio.';
    _reportAppError('audio', 'PLAYBACK_FAILED');
    return AudioError(message: message, code: 'PLAYBACK_FAILED');
  }

  /// No audio device
  factory AudioError.noDevice() {
    final message = 'No audio device found.';
    _reportAppError('audio', 'NO_DEVICE');
    return AudioError(message: message, code: 'NO_DEVICE');
  }
}

/// LLM/AI-related errors
final class LLMError extends AppError {
  final String? provider;

  const LLMError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
    this.provider,
  });

  /// API key not configured
  factory LLMError.notConfigured({String? provider}) {
    final message = provider != null
        ? '$provider is not configured. Please add your API key in settings.'
        : 'AI provider is not configured. Please add your API key in settings.';
    _reportAppError('llm', 'NOT_CONFIGURED', data: {'provider': provider});
    return LLMError(
      message: message,
      code: 'NOT_CONFIGURED',
      provider: provider,
    );
  }

  /// Invalid API key
  factory LLMError.invalidApiKey({String? provider}) {
    final message = 'Invalid API key. Please check your credentials.';
    _reportAppError('llm', 'INVALID_API_KEY', data: {'provider': provider});
    return LLMError(
      message: message,
      code: 'INVALID_API_KEY',
      provider: provider,
    );
  }

  /// Model not available
  factory LLMError.modelNotAvailable({String? model}) {
    final message = model != null
        ? 'Model $model is not available.'
        : 'Requested model is not available.';
    _reportAppError('llm', 'MODEL_NOT_AVAILABLE', data: {'model': model});
    return LLMError(message: message, code: 'MODEL_NOT_AVAILABLE');
  }

  /// Context too long
  factory LLMError.contextTooLong() {
    final message =
        'Text is too long to process. Try splitting into smaller blocks.';
    _reportAppError('llm', 'CONTEXT_TOO_LONG');
    return LLMError(message: message, code: 'CONTEXT_TOO_LONG');
  }

  /// Content filtered
  factory LLMError.contentFiltered() {
    final message = 'Content was filtered by safety systems.';
    _reportAppError('llm', 'CONTENT_FILTERED');
    return LLMError(message: message, code: 'CONTENT_FILTERED');
  }

  /// Processing failed
  factory LLMError.processingFailed({String? details}) {
    final message = details ?? 'Failed to process with AI.';
    _reportAppError('llm', 'PROCESSING_FAILED');
    return LLMError(message: message, code: 'PROCESSING_FAILED');
  }
}

/// Transcription-related errors
final class TranscriptionError extends AppError {
  const TranscriptionError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
  });

  /// No speech detected
  factory TranscriptionError.noSpeech() {
    final message = 'No speech was detected in the recording.';
    _reportAppError('transcription', 'NO_SPEECH');
    return TranscriptionError(message: message, code: 'NO_SPEECH');
  }

  /// Transcription failed
  factory TranscriptionError.failed({String? details}) {
    final message = details ?? 'Failed to transcribe audio.';
    _reportAppError('transcription', 'TRANSCRIPTION_FAILED');
    return TranscriptionError(message: message, code: 'TRANSCRIPTION_FAILED');
  }

  /// Language not supported
  factory TranscriptionError.languageNotSupported({String? language}) {
    final message = language != null
        ? 'Language $language is not supported for transcription.'
        : 'Selected language is not supported.';
    _reportAppError(
      'transcription',
      'LANGUAGE_NOT_SUPPORTED',
      data: {'language': language},
    );
    return TranscriptionError(message: message, code: 'LANGUAGE_NOT_SUPPORTED');
  }
}

/// Validation errors
final class ValidationError extends AppError {
  final String? field;

  const ValidationError({
    required super.message,
    super.code,
    super.originalError,
    super.stackTrace,
    this.field,
  });

  /// Required field
  factory ValidationError.required({required String field}) {
    final message = '$field is required.';
    _reportAppError('validation', 'REQUIRED', data: {'field': field});
    return ValidationError(message: message, code: 'REQUIRED', field: field);
  }

  /// Invalid format
  factory ValidationError.invalidFormat({
    required String field,
    String? expected,
  }) {
    final message = expected != null
        ? '$field has invalid format. Expected: $expected'
        : '$field has invalid format.';
    _reportAppError('validation', 'INVALID_FORMAT', data: {'field': field});
    return ValidationError(
      message: message,
      code: 'INVALID_FORMAT',
      field: field,
    );
  }

  /// Out of range
  factory ValidationError.outOfRange({
    required String field,
    num? min,
    num? max,
  }) {
    final message = min != null && max != null
        ? '$field must be between $min and $max.'
        : min != null
        ? '$field must be at least $min.'
        : '$field must be at most $max.';
    _reportAppError('validation', 'OUT_OF_RANGE', data: {'field': field});
    return ValidationError(
      message: message,
      code: 'OUT_OF_RANGE',
      field: field,
    );
  }
}

/// Unknown/unexpected errors
final class UnknownError extends AppError {
  UnknownError({
    super.message = 'An unexpected error occurred.',
    super.code = 'UNKNOWN',
    super.originalError,
    super.stackTrace,
  }) {
    _reportAppError('unknown', 'UNKNOWN');
  }
}
