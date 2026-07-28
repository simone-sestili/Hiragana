import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/semantic_segmenter_impl.dart';
import 'package:hiragana/domain/services/semantic_segmenter.dart';

void main() {
  group('SemanticSegmenterImpl', () {
    test('returns no blocks for blank input', () async {
      final segmenter = SemanticSegmenterImpl();

      expect(await segmenter.segment('   '), isEmpty);
    });

    test('keeps short prose in one block', () async {
      final segmenter = SemanticSegmenterImpl(
        targetWordsPerBlock: 10,
        maxWordsPerBlock: 20,
      );

      final result = await segmenter.segment(
        'This is the first idea. This is the second idea.',
      );

      expect(result, hasLength(1));
      expect(
        result.single.text,
        'This is the first idea. This is the second idea.',
      );
    });

    test('splits at sentence boundaries near the target size', () async {
      final segmenter = SemanticSegmenterImpl(
        targetWordsPerBlock: 5,
        maxWordsPerBlock: 10,
      );

      final result = await segmenter.segment(
        'One two three four five. Six seven eight nine ten.',
      );

      expect(result.map((segment) => segment.text), [
        'One two three four five.',
        'Six seven eight nine ten.',
      ]);
    });

    test('uses meaningful pauses from timestamps', () async {
      final segmenter = SemanticSegmenterImpl(minWordsPerBlock: 1);
      const timestamps = [
        TranscriptionTimestamp(
          word: 'First',
          startTime: Duration.zero,
          endTime: Duration(milliseconds: 300),
        ),
        TranscriptionTimestamp(
          word: 'idea',
          startTime: Duration(milliseconds: 350),
          endTime: Duration(milliseconds: 600),
        ),
        TranscriptionTimestamp(
          word: 'Second',
          startTime: Duration(seconds: 3),
          endTime: Duration(milliseconds: 3300),
        ),
      ];

      final result = await segmenter.segment(
        'First idea Second',
        timestamps: timestamps,
        pauseThresholdSeconds: 2,
      );

      expect(result, hasLength(2));
      expect(result.first.text, 'First idea');
      expect(result.first.startTime, Duration.zero);
      expect(result.first.endTime, const Duration(milliseconds: 600));
      expect(result.last.text, 'Second');
    });

    test('resegments multiple source blocks as one stream', () async {
      final segmenter = SemanticSegmenterImpl(targetWordsPerBlock: 50);

      final result = await segmenter.resegment([
        'First sentence.',
        'Second sentence.',
      ]);

      expect(result.single.text, 'First sentence. Second sentence.');
    });
  });
}
