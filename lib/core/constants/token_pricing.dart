/// ═══════════════════════════════════════════════════════════════════════════
/// TOKEN PRICING CONFIGURATION
/// ═══════════════════════════════════════════════════════════════════════════
///
/// This file contains the pricing configuration for all AI providers and
/// deployment models used in the application. Update the prices below
/// whenever pricing changes.
///
/// Prices are expressed in USD per 1,000,000 (one million) tokens.
///
/// To find current pricing:
///   - Azure OpenAI: https://azure.microsoft.com/en-us/pricing/details/cognitive-services/openai-service/
///   - Google Gemini: https://ai.google.dev/pricing
///
/// Last updated: 2026-02-16
/// ═══════════════════════════════════════════════════════════════════════════
library;

/// Pricing entry for a specific deployment/model
class ModelPricing {
  /// Display name for the model
  final String displayName;

  /// Provider key ('azure' or 'gemini')
  final String provider;

  /// Deployment/model name as configured
  final String deploymentName;

  /// Cost in USD per 1,000,000 input tokens
  final double inputPricePerMillionTokens;

  /// Cost in USD per 1,000,000 output tokens
  final double outputPricePerMillionTokens;

  const ModelPricing({
    required this.displayName,
    required this.provider,
    required this.deploymentName,
    required this.inputPricePerMillionTokens,
    required this.outputPricePerMillionTokens,
  });

  /// Calculate cost for a given number of input and output tokens
  double calculateCost({int inputTokens = 0, int outputTokens = 0}) {
    final inputCost = (inputTokens / 1000000) * inputPricePerMillionTokens;
    final outputCost = (outputTokens / 1000000) * outputPricePerMillionTokens;
    return inputCost + outputCost;
  }
}

/// ═══════════════════════════════════════════════════════════════════════════
/// EDIT PRICES HERE
/// ═══════════════════════════════════════════════════════════════════════════
///
/// Add, remove, or update entries in this list to match your actual
/// deployments and their current pricing.
abstract final class TokenPricingConfig {
  /// All configured model pricings
  static const List<ModelPricing> models = [
    // ─── Azure OpenAI ────────────────────────────────────────────────────
    ModelPricing(
      displayName: 'GPT-4o Transcribe',
      provider: 'azure',
      deploymentName: 'gpt-4o-transcribe',
      inputPricePerMillionTokens: 6.00, // USD per 1M input tokens
      outputPricePerMillionTokens: 10.00, // USD per 1M output tokens
    ),

    ModelPricing(
      displayName: 'GPT-4o Mini Transcribe',
      provider: 'azure',
      deploymentName: 'gpt-4o-mini-transcribe',
      inputPricePerMillionTokens: 3.00, // USD per 1M input tokens
      outputPricePerMillionTokens: 5.00, // USD per 1M output tokens
    ),

    // ─── Google Gemini ───────────────────────────────────────────────────
    ModelPricing(
      displayName: 'Gemini 2.0 Flash',
      provider: 'gemini',
      deploymentName: 'gemini-2.0-flash',
      inputPricePerMillionTokens: 0.10, // USD per 1M input tokens
      outputPricePerMillionTokens: 0.40, // USD per 1M output tokens
    ),
  ];

  /// Get pricing for a specific deployment name.
  /// Falls back to a default azure pricing if no match found.
  static ModelPricing getPricing(String deploymentName) {
    return models.firstWhere(
      (m) => m.deploymentName.toLowerCase() == deploymentName.toLowerCase(),
      orElse: () => models.first, // fallback to first entry
    );
  }

  /// Get pricing for a provider (returns first matching entry)
  static ModelPricing? getPricingForProvider(String provider) {
    try {
      return models.firstWhere(
        (m) => m.provider.toLowerCase() == provider.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Calculate cost for given token counts and deployment
  static double calculateCost({
    required String deploymentName,
    required int inputTokens,
    required int outputTokens,
  }) {
    final pricing = getPricing(deploymentName);
    return pricing.calculateCost(
      inputTokens: inputTokens,
      outputTokens: outputTokens,
    );
  }
}
