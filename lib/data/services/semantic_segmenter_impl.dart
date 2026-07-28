import '../../domain/services/semantic_segmenter.dart';
import '../../core/logging/betterstack_logger.dart';

/// Implementation of the semantic segmenter.
///
/// Uses a combination of heuristics to intelligently split
/// transcribed text into coherent semantic blocks.
class SemanticSegmenterImpl implements SemanticSegmenter {
  /// Target number of words per block
  final int targetWordsPerBlock;

  /// Minimum words for a standalone block
  final int minWordsPerBlock;

  /// Maximum words before forcing a split
  final int maxWordsPerBlock;

  /// Pause threshold in seconds for automatic splitting
  final double pauseThresholdSeconds;

  SemanticSegmenterImpl({
    this.targetWordsPerBlock = 50,
    this.minWordsPerBlock = 10,
    this.maxWordsPerBlock = 100,
    this.pauseThresholdSeconds = 2.0,
  });

  @override
  Future<List<SemanticBlockSegment>> segment(
    String transcription, {
    List<TranscriptionTimestamp>? timestamps,
    int? targetBlockSize,
    double? pauseThresholdSeconds,
  }) async {
    BetterStackLogger.debug(
      'Starting semantic segmentation',
      data: {
        'textLength': transcription.length,
        'hasTimestamps': timestamps != null,
        'timestampCount': timestamps?.length ?? 0,
        'targetBlockSize': targetBlockSize ?? targetWordsPerBlock,
      },
    );

    if (transcription.trim().isEmpty) {
      BetterStackLogger.debug('Empty transcription, returning no segments');
      return [];
    }

    final target = targetBlockSize ?? targetWordsPerBlock;
    final pauseThreshold = pauseThresholdSeconds ?? this.pauseThresholdSeconds;

    // First, try to use timestamps for natural pause-based segmentation
    if (timestamps != null && timestamps.isNotEmpty) {
      BetterStackLogger.debug('Using timestamp-based segmentation');
      final segments = _segmentWithTimestamps(
        transcription,
        timestamps,
        pauseThreshold,
      );
      BetterStackLogger.info(
        'Segmentation complete',
        data: {'segmentCount': segments.length, 'method': 'timestamps'},
      );
      return segments;
    }

    // Fall back to text-based segmentation
    BetterStackLogger.debug('Using text-based segmentation');
    final segments = _segmentByText(transcription, target);
    BetterStackLogger.info(
      'Segmentation complete',
      data: {'segmentCount': segments.length, 'method': 'text'},
    );
    return segments;
  }

  List<SemanticBlockSegment> _segmentWithTimestamps(
    String transcription,
    List<TranscriptionTimestamp> timestamps,
    double pauseThreshold,
  ) {
    final segments = <SemanticBlockSegment>[];
    final buffer = StringBuffer();
    Duration? segmentStart;
    Duration? lastEnd;

    for (var i = 0; i < timestamps.length; i++) {
      final timestamp = timestamps[i];

      // Check for significant pause
      if (lastEnd != null) {
        final pauseDuration = timestamp.startTime - lastEnd;
        if (pauseDuration.inMilliseconds > pauseThreshold * 1000) {
          // Significant pause - create segment from buffer
          if (buffer.isNotEmpty) {
            segments.add(
              SemanticBlockSegment(
                text: buffer.toString().trim(),
                startTime: segmentStart,
                endTime: lastEnd,
              ),
            );
            buffer.clear();
            segmentStart = null;
          }
        }
      }

      // Add word to buffer
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(timestamp.word);
      segmentStart ??= timestamp.startTime;
      lastEnd = timestamp.endTime;
    }

    // Add remaining buffer as final segment
    if (buffer.isNotEmpty) {
      segments.add(
        SemanticBlockSegment(
          text: buffer.toString().trim(),
          startTime: segmentStart,
          endTime: lastEnd,
        ),
      );
    }

    // Post-process to ensure reasonable segment sizes
    return _balanceSegments(segments);
  }

  List<SemanticBlockSegment> _segmentByText(String transcription, int target) {
    // Split by sentence-ending punctuation
    final sentences = _splitIntoSentences(transcription);

    final segments = <SemanticBlockSegment>[];
    final buffer = StringBuffer();
    int currentWordCount = 0;

    for (final sentence in sentences) {
      final sentenceWordCount = _countWords(sentence);

      // If adding this sentence exceeds max, finalize current segment
      if (currentWordCount > 0 &&
          currentWordCount + sentenceWordCount > maxWordsPerBlock) {
        segments.add(SemanticBlockSegment(text: buffer.toString().trim()));
        buffer.clear();
        currentWordCount = 0;
      }

      // Add sentence to buffer
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(sentence);
      currentWordCount += sentenceWordCount;

      // If we've reached target size and have a good break point, finalize
      if (currentWordCount >= target && _isGoodBreakPoint(sentence)) {
        segments.add(SemanticBlockSegment(text: buffer.toString().trim()));
        buffer.clear();
        currentWordCount = 0;
      }
    }

    // Add remaining content
    if (buffer.isNotEmpty) {
      segments.add(SemanticBlockSegment(text: buffer.toString().trim()));
    }

    return segments;
  }

  List<String> _splitIntoSentences(String text) {
    // Split on sentence boundaries while preserving the punctuation
    final sentencePattern = RegExp(
      r'[^.!?]*[.!?]+(?:\s|$)|[^.!?]+$',
      multiLine: true,
    );

    return sentencePattern
        .allMatches(text)
        .map((m) => m.group(0)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  int _countWords(String text) {
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  bool _isGoodBreakPoint(String sentence) {
    // Consider it a good break point if sentence ends with
    // strong punctuation or certain transition words
    final trimmed = sentence.trim();
    return trimmed.endsWith('.') ||
        trimmed.endsWith('!') ||
        trimmed.endsWith('?');
  }

  List<SemanticBlockSegment> _balanceSegments(
    List<SemanticBlockSegment> segments,
  ) {
    final balanced = <SemanticBlockSegment>[];

    for (final segment in segments) {
      final wordCount = _countWords(segment.text);

      if (wordCount > maxWordsPerBlock) {
        // Split oversized segment
        final subSegments = _segmentByText(segment.text, targetWordsPerBlock);
        balanced.addAll(subSegments);
      } else if (wordCount < minWordsPerBlock && balanced.isNotEmpty) {
        // Merge undersized segment with previous
        final previous = balanced.removeLast();
        balanced.add(
          SemanticBlockSegment(
            text: '${previous.text} ${segment.text}',
            startTime: previous.startTime,
            endTime: segment.endTime ?? previous.endTime,
          ),
        );
      } else {
        balanced.add(segment);
      }
    }

    return balanced;
  }

  @override
  Future<List<SemanticBlockSegment>> resegment(
    List<String> texts, {
    int? targetBlockSize,
  }) async {
    // Join all texts and re-segment
    final combined = texts.join(' ');
    return segment(combined, targetBlockSize: targetBlockSize);
  }
}
