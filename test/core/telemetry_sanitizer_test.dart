import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/core/config/runtime_config.dart';
import 'package:hiragana/core/logging/betterstack_logger.dart';

void main() {
  group('RuntimeConfig', () {
    test('keeps optional integrations disabled by default', () {
      expect(RuntimeConfig.remoteLoggingEnabled, isFalse);
      expect(RuntimeConfig.isRemoteLoggingConfigured, isFalse);
      expect(RuntimeConfig.isTelegramConfigured, isFalse);
      expect(BetterStackLogger.isEnabled, isFalse);
    });
  });

  group('TelemetrySanitizer', () {
    test('redacts credentials, content, identifiers, and paths', () {
      final sanitized = TelemetrySanitizer.sanitize({
        'apiKey': 'secret-api-key',
        'chatId': '123456',
        'textPreview': 'private transcription',
        'filePath': '/private/audio.m4a',
        'responseBody': {'detail': 'private response'},
      });

      expect(sanitized.values, everyElement(TelemetrySanitizer.redacted));
    });

    test('preserves useful non-sensitive diagnostics', () {
      final sanitized = TelemetrySanitizer.sanitize({
        'statusCode': 429,
        'durationMs': 320,
        'inputTokens': 24,
        'provider': 'azure',
        'nested': {'chunkCount': 3},
      });

      expect(sanitized['statusCode'], 429);
      expect(sanitized['durationMs'], 320);
      expect(sanitized['inputTokens'], 24);
      expect(sanitized['provider'], 'azure');
      expect(sanitized['nested'], {'chunkCount': 3});
    });
  });
}
