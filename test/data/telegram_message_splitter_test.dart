import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/telegram_service.dart';

void main() {
  group('splitTelegramMessage', () {
    test('returns no chunks for empty input', () {
      expect(splitTelegramMessage(''), isEmpty);
    });

    test('leaves text below the limit unchanged', () {
      expect(splitTelegramMessage('short message', maxLength: 20), [
        'short message',
      ]);
    });

    test('prefers whitespace boundaries and preserves every word', () {
      final chunks = splitTelegramMessage(
        'alpha beta gamma delta',
        maxLength: 11,
      );

      expect(chunks, ['alpha beta', 'gamma delta']);
      expect(chunks.join(' '), 'alpha beta gamma delta');
      expect(chunks.every((chunk) => chunk.length <= 11), isTrue);
    });

    test('hard-splits a word longer than the limit without data loss', () {
      final chunks = splitTelegramMessage('abcdefghij', maxLength: 4);

      expect(chunks, ['abcd', 'efgh', 'ij']);
      expect(chunks.join(), 'abcdefghij');
    });

    test('rejects invalid limits', () {
      expect(
        () => splitTelegramMessage('text', maxLength: 0),
        throwsArgumentError,
      );
    });
  });
}
