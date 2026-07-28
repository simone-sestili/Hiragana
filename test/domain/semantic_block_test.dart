import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/domain/entities/semantic_block.dart';

import '../support/fixtures.dart';

void main() {
  group('SemanticBlock', () {
    test('tracks the active version and aggregate token usage', () {
      final block = buildBlock(
        versions: [
          buildVersion(inputTokens: 2, outputTokens: 3),
          buildVersion(
            id: 'version-2',
            text: 'Clear thought',
            type: BlockVersionType.clarified,
            inputTokens: 5,
            outputTokens: 7,
          ),
        ],
        activeVersionIndex: 1,
      );

      expect(block.currentText, 'Clear thought');
      expect(block.hasBeenProcessed, isTrue);
      expect(block.totalTokensUsed, 17);
      expect(block.canUndo, isTrue);
      expect(block.canRedo, isFalse);
    });

    test('supports undo and redo without mutating the source block', () {
      final block = buildBlock(
        versions: [
          buildVersion(),
          buildVersion(id: 'version-2', text: 'Rewrite'),
        ],
        activeVersionIndex: 1,
      );

      final undone = block.undo();
      final redone = undone.redo();

      expect(block.activeVersionIndex, 1);
      expect(undone.activeVersionIndex, 0);
      expect(redone.activeVersionIndex, 1);
    });

    test('rejects an invalid active version index', () {
      final block = buildBlock();

      expect(() => block.setActiveVersion(2), throwsRangeError);
    });

    test('round-trips versions and metadata through JSON', () {
      final original = buildBlock(
        versions: [
          buildVersion(),
          buildVersion(
            id: 'version-2',
            text: 'Rewrite',
            type: BlockVersionType.rephrased,
            inputTokens: 4,
            outputTokens: 6,
          ),
        ],
        activeVersionIndex: 1,
      );

      expect(SemanticBlock.fromJson(original.toJson()), original);
    });
  });
}
