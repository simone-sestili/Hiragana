import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/domain/entities/semantic_block.dart';
import 'package:hiragana/domain/entities/transcription_session.dart';

import '../support/fixtures.dart';

void main() {
  group('TranscriptionSession', () {
    test('derives readable counts, duration, and preview', () {
      final session = buildSession(
        rawTranscription: List.filled(30, 'word').join(' '),
      );

      expect(session.totalWordCount, 30);
      expect(session.formattedDuration, '01:05');
      expect(session.preview.length, 103);
      expect(session.preview, endsWith('...'));
    });

    test('updates a block and recomputes token usage', () {
      final originalBlock = buildBlock();
      final updatedBlock = originalBlock.addVersion(
        buildVersion(
          id: 'version-2',
          text: 'Rewrite',
          type: BlockVersionType.rephrased,
          inputTokens: 4,
          outputTokens: 5,
        ),
      );
      final session = buildSession(blocks: [originalBlock]);

      final updated = session.updateBlock(updatedBlock);

      expect(updated.blocks.single, updatedBlock);
      expect(updated.totalTokensUsed, 9);
      expect(session.totalTokensUsed, 0);
    });

    test('reports fully processed only when every block has a rewrite', () {
      final rawBlock = buildBlock();
      final processedBlock = rawBlock.addVersion(
        buildVersion(id: 'version-2', text: 'Rewrite'),
      );

      expect(buildSession(blocks: [rawBlock]).isFullyProcessed, isFalse);
      expect(buildSession(blocks: [processedBlock]).isFullyProcessed, isTrue);
    });

    test('round-trips nested blocks through JSON', () {
      final original = buildSession();

      expect(TranscriptionSession.fromJson(original.toJson()), original);
    });
  });
}
