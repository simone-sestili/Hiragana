import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/core/utils/result.dart';

void main() {
  group('Result', () {
    test('exposes success values and maps them', () {
      const Result<int, String> result = Success(4);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 4);
      expect(result.errorOrNull, isNull);
      expect(result.map((value) => value * 2), const Success<int, String>(8));
      expect(
        result.flatMap((value) => Success<String, String>('value:$value')),
        const Success<String, String>('value:4'),
      );
    });

    test('preserves failures while mapping success values', () {
      const Result<int, String> result = Failure('network');

      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.errorOrNull, 'network');
      expect(
        result.map((value) => value * 2),
        const Failure<int, String>('network'),
      );
      expect(result.getOrElse(9), 9);
    });

    test('folds both result variants', () {
      const Result<int, String> success = Success(3);
      const Result<int, String> failure = Failure('bad');

      expect(
        success.fold(
          onSuccess: (value) => 'ok:$value',
          onFailure: (error) => 'error:$error',
        ),
        'ok:3',
      );
      expect(
        failure.fold(
          onSuccess: (value) => 'ok:$value',
          onFailure: (error) => 'error:$error',
        ),
        'error:bad',
      );
    });

    test('converts nullable values to results', () {
      const String value = 'ready';
      const String? absent = null;

      expect(value.toResult('missing'), const Success<String, String>('ready'));
      expect(
        absent.toResult('missing'),
        const Failure<String, String>('missing'),
      );
    });
  });
}
