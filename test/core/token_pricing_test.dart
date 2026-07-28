import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/core/constants/token_pricing.dart';

void main() {
  group('TokenPricingConfig', () {
    test('calculates model cost per million tokens', () {
      const pricing = ModelPricing(
        displayName: 'Fixture',
        provider: 'fixture',
        deploymentName: 'fixture-model',
        inputPricePerMillionTokens: 2,
        outputPricePerMillionTokens: 4,
      );

      expect(
        pricing.calculateCost(inputTokens: 500000, outputTokens: 250000),
        closeTo(2, 0.000001),
      );
    });

    test('finds deployment names case-insensitively', () {
      final pricing = TokenPricingConfig.getPricing('GPT-4O-TRANSCRIBE');

      expect(pricing.deploymentName, 'gpt-4o-transcribe');
    });

    test('returns null for an unknown provider', () {
      expect(TokenPricingConfig.getPricingForProvider('unknown'), isNull);
    });
  });
}
