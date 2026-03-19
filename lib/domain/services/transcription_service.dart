import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

class TranscriptionResult {
  final String text;
  final Duration? duration;
  
  /// Token usage from the API response
  final int inputTokens;
  final int outputTokens;
  
  const TranscriptionResult({
    required this.text,
    this.duration,
    this.inputTokens = 0,
    this.outputTokens = 0,
  });
  
  int get totalTokens => inputTokens + outputTokens;
  
  /// Word count of the transcribed text
  int get wordCount {
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }
}

/// Abstract service interface for speech-to-text transcription.
abstract class TranscriptionService {
  /// Whether streaming transcription is supported
  bool get supportsStreaming;
  
  /// Transcribes an audio file.
  ///
  /// [audioDuration] is optional but enables automatic chunking for
  /// services that have a maximum file-length limitation.
  Future<Result<TranscriptionResult, TranscriptionError>> transcribeFile(
    String filePath, {
    String? languageCode,
    bool detectLanguage = true,
    Duration? audioDuration,
  });
  
  /// Transcribes audio data directly
  Future<Result<TranscriptionResult, TranscriptionError>> transcribeAudio(
    List<int> audioData, {
    String? languageCode,
    bool detectLanguage = true,
    String format = 'wav',
  });
  
  /// Starts streaming transcription
  Future<Result<void, TranscriptionError>> startStreaming({
    String? languageCode,
    void Function(String partialText)? onPartialResult,
    void Function(String finalText)? onFinalResult,
    void Function(TranscriptionError error)? onError,
  });
  
  /// Feeds audio data to streaming transcription
  Future<Result<void, TranscriptionError>> feedAudioData(List<int> audioData);
  
  /// Stops streaming transcription
  Future<Result<TranscriptionResult, TranscriptionError>> stopStreaming();
  
  /// Gets supported languages
  Future<Result<List<String>, TranscriptionError>> getSupportedLanguages();
  
  /// Validates configuration
  Future<Result<bool, TranscriptionError>> validateConfiguration();
  
  /// Disposes of resources
  void dispose();
}
