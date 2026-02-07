import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Transcription result
class TranscriptionResult {
  /// The transcribed text
  final String text;
  
  /// Detected language code
  final String? languageCode;
  
  /// Confidence score (0-1)
  final double? confidence;
  
  /// Duration of the audio
  final Duration? duration;
  
  /// Word-level timestamps (if available)
  final List<WordTimestamp>? wordTimestamps;
  
  /// Sentence-level segments
  final List<TranscriptionSegment>? segments;
  
  const TranscriptionResult({
    required this.text,
    this.languageCode,
    this.confidence,
    this.duration,
    this.wordTimestamps,
    this.segments,
  });
}

/// Word with timestamp information
class WordTimestamp {
  final String word;
  final Duration startTime;
  final Duration endTime;
  final double? confidence;
  
  const WordTimestamp({
    required this.word,
    required this.startTime,
    required this.endTime,
    this.confidence,
  });
}

/// A segment of transcription (usually a sentence)
class TranscriptionSegment {
  final String text;
  final Duration startTime;
  final Duration endTime;
  final double? confidence;
  
  const TranscriptionSegment({
    required this.text,
    required this.startTime,
    required this.endTime,
    this.confidence,
  });
}

/// Abstract service interface for speech-to-text transcription.
abstract class TranscriptionService {
  /// Whether streaming transcription is supported
  bool get supportsStreaming;
  
  /// Transcribes an audio file
  Future<Result<TranscriptionResult, TranscriptionError>> transcribeFile(
    String filePath, {
    String? languageCode,
    bool detectLanguage = true,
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
