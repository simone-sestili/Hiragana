/// Application-level error types
/// 
/// These error types provide structured error handling across
/// the application with clear categorization and messaging.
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
  factory NetworkError.noConnection() => const NetworkError(
    message: 'No internet connection. Please check your network settings.',
    code: 'NO_CONNECTION',
  );
  
  /// Request timeout
  factory NetworkError.timeout() => const NetworkError(
    message: 'Request timed out. Please try again.',
    code: 'TIMEOUT',
  );
  
  /// Server error
  factory NetworkError.server({int? statusCode, String? details}) => NetworkError(
    message: details ?? 'Server error occurred. Please try again later.',
    code: 'SERVER_ERROR',
    statusCode: statusCode,
  );
  
  /// Unauthorized
  factory NetworkError.unauthorized() => const NetworkError(
    message: 'Authentication required. Please check your API credentials.',
    code: 'UNAUTHORIZED',
    statusCode: 401,
  );
  
  /// Rate limited
  factory NetworkError.rateLimited() => const NetworkError(
    message: 'Too many requests. Please wait a moment before trying again.',
    code: 'RATE_LIMITED',
    statusCode: 429,
  );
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
  factory StorageError.readFailed({String? details}) => StorageError(
    message: details ?? 'Failed to read data from storage.',
    code: 'READ_FAILED',
  );
  
  /// Failed to write data
  factory StorageError.writeFailed({String? details}) => StorageError(
    message: details ?? 'Failed to save data.',
    code: 'WRITE_FAILED',
  );
  
  /// Data not found
  factory StorageError.notFound({String? entityType}) => StorageError(
    message: entityType != null 
      ? '$entityType not found.' 
      : 'Requested data not found.',
    code: 'NOT_FOUND',
  );
  
  /// Storage full
  factory StorageError.storageFull() => const StorageError(
    message: 'Storage is full. Please free up some space.',
    code: 'STORAGE_FULL',
  );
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
  factory AudioError.permissionDenied() => const AudioError(
    message: 'Microphone permission is required for recording.',
    code: 'PERMISSION_DENIED',
  );
  
  /// Recording failed
  factory AudioError.recordingFailed({String? details}) => AudioError(
    message: details ?? 'Failed to start recording.',
    code: 'RECORDING_FAILED',
  );
  
  /// Playback failed
  factory AudioError.playbackFailed({String? details}) => AudioError(
    message: details ?? 'Failed to play audio.',
    code: 'PLAYBACK_FAILED',
  );
  
  /// No audio device
  factory AudioError.noDevice() => const AudioError(
    message: 'No audio device found.',
    code: 'NO_DEVICE',
  );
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
  factory LLMError.notConfigured({String? provider}) => LLMError(
    message: provider != null 
      ? '$provider is not configured. Please add your API key in settings.'
      : 'AI provider is not configured. Please add your API key in settings.',
    code: 'NOT_CONFIGURED',
    provider: provider,
  );
  
  /// Invalid API key
  factory LLMError.invalidApiKey({String? provider}) => LLMError(
    message: 'Invalid API key. Please check your credentials.',
    code: 'INVALID_API_KEY',
    provider: provider,
  );
  
  /// Model not available
  factory LLMError.modelNotAvailable({String? model}) => LLMError(
    message: model != null 
      ? 'Model $model is not available.'
      : 'Requested model is not available.',
    code: 'MODEL_NOT_AVAILABLE',
  );
  
  /// Context too long
  factory LLMError.contextTooLong() => const LLMError(
    message: 'Text is too long to process. Try splitting into smaller blocks.',
    code: 'CONTEXT_TOO_LONG',
  );
  
  /// Content filtered
  factory LLMError.contentFiltered() => const LLMError(
    message: 'Content was filtered by safety systems.',
    code: 'CONTENT_FILTERED',
  );
  
  /// Processing failed
  factory LLMError.processingFailed({String? details}) => LLMError(
    message: details ?? 'Failed to process with AI.',
    code: 'PROCESSING_FAILED',
  );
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
  factory TranscriptionError.noSpeech() => const TranscriptionError(
    message: 'No speech was detected in the recording.',
    code: 'NO_SPEECH',
  );
  
  /// Transcription failed
  factory TranscriptionError.failed({String? details}) => TranscriptionError(
    message: details ?? 'Failed to transcribe audio.',
    code: 'TRANSCRIPTION_FAILED',
  );
  
  /// Language not supported
  factory TranscriptionError.languageNotSupported({String? language}) => TranscriptionError(
    message: language != null 
      ? 'Language $language is not supported for transcription.'
      : 'Selected language is not supported.',
    code: 'LANGUAGE_NOT_SUPPORTED',
  );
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
  factory ValidationError.required({required String field}) => ValidationError(
    message: '$field is required.',
    code: 'REQUIRED',
    field: field,
  );
  
  /// Invalid format
  factory ValidationError.invalidFormat({required String field, String? expected}) => 
    ValidationError(
      message: expected != null 
        ? '$field has invalid format. Expected: $expected'
        : '$field has invalid format.',
      code: 'INVALID_FORMAT',
      field: field,
    );
  
  /// Out of range
  factory ValidationError.outOfRange({
    required String field, 
    num? min, 
    num? max,
  }) => ValidationError(
    message: min != null && max != null
      ? '$field must be between $min and $max.'
      : min != null 
        ? '$field must be at least $min.'
        : '$field must be at most $max.',
    code: 'OUT_OF_RANGE',
    field: field,
  );
}

/// Unknown/unexpected errors
final class UnknownError extends AppError {
  const UnknownError({
    super.message = 'An unexpected error occurred.',
    super.code = 'UNKNOWN',
    super.originalError,
    super.stackTrace,
  });
}
