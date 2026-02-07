/// Service for segmenting transcriptions into semantic blocks.
/// 
/// This is the core differentiator of Hiragana - intelligently
/// breaking down raw transcription into coherent thought units.
abstract class SemanticSegmenter {
  /// Segments a transcription into semantic blocks.
  /// 
  /// Uses a combination of:
  /// - Punctuation analysis
  /// - Sentence boundaries
  /// - Topic coherence
  /// - Pause detection (if timestamps available)
  Future<List<SemanticBlockSegment>> segment(
    String transcription, {
    List<TranscriptionTimestamp>? timestamps,
    int? targetBlockSize,
    double? pauseThresholdSeconds,
  });
  
  /// Re-segments blocks (e.g., after user splits or merges)
  Future<List<SemanticBlockSegment>> resegment(
    List<String> texts, {
    int? targetBlockSize,
  });
}

/// Represents a segment to be converted to a SemanticBlock
class SemanticBlockSegment {
  /// The text content
  final String text;
  
  /// Start time in audio (if available)
  final Duration? startTime;
  
  /// End time in audio (if available)
  final Duration? endTime;
  
  /// Confidence score
  final double? confidence;
  
  const SemanticBlockSegment({
    required this.text,
    this.startTime,
    this.endTime,
    this.confidence,
  });
}

/// Timestamp information for segmentation
class TranscriptionTimestamp {
  final String word;
  final Duration startTime;
  final Duration endTime;
  
  const TranscriptionTimestamp({
    required this.word,
    required this.startTime,
    required this.endTime,
  });
}
