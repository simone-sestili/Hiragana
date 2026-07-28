import 'package:equatable/equatable.dart';

/// LLM Provider enumeration
///
/// Represents the available AI providers for text processing.
enum LLMProvider {
  /// Azure OpenAI (GPT-4, GPT-4o)
  azureOpenAI('Azure OpenAI', 'azure'),

  /// Google Gemini
  googleGemini('Google Gemini', 'gemini');

  final String displayName;
  final String key;

  const LLMProvider(this.displayName, this.key);

  static LLMProvider fromKey(String key) {
    return LLMProvider.values.firstWhere(
      (p) => p.key == key,
      orElse: () => LLMProvider.azureOpenAI,
    );
  }
}

/// Model types available per provider
enum LLMModel {
  // Azure OpenAI Models
  gpt4('GPT-4', LLMProvider.azureOpenAI, 'gpt-4', 8192),
  gpt4Turbo('GPT-4 Turbo', LLMProvider.azureOpenAI, 'gpt-4-turbo', 128000),
  gpt4o('GPT-4o', LLMProvider.azureOpenAI, 'gpt-4o', 128000),
  gpt4oMini('GPT-4o Mini', LLMProvider.azureOpenAI, 'gpt-4o-mini', 128000),

  // Google Gemini Models
  geminiPro('Gemini Pro', LLMProvider.googleGemini, 'gemini-pro', 30720),
  gemini15Pro(
    'Gemini 1.5 Pro',
    LLMProvider.googleGemini,
    'gemini-1.5-pro',
    1000000,
  ),
  gemini15Flash(
    'Gemini 1.5 Flash',
    LLMProvider.googleGemini,
    'gemini-1.5-flash',
    1000000,
  );

  final String displayName;
  final LLMProvider provider;
  final String modelId;
  final int contextWindow;

  const LLMModel(
    this.displayName,
    this.provider,
    this.modelId,
    this.contextWindow,
  );

  static List<LLMModel> forProvider(LLMProvider provider) {
    return LLMModel.values.where((m) => m.provider == provider).toList();
  }
}

/// Rewriting mode for AI processing
enum RewriteMode {
  simplify('Simplify', 'Make the text clearer and easier to understand'),
  clarify('Clarify', 'Remove ambiguity and improve precision'),
  compress('Compress', 'Make the text shorter while keeping meaning'),
  expand('Expand', 'Add more detail and explanation'),
  rephrase('Rephrase', 'Say the same thing differently'),
  structure('Structure', 'Convert to bullet points or organized format'),
  executive('Executive Summary', 'Create a brief summary for quick reading'),
  notes('Notes Mode', 'Convert to note-taking format');

  final String displayName;
  final String description;

  const RewriteMode(this.displayName, this.description);
}

/// Defines the strength of simplification for text rewriting.
enum SimplificationStrength {
  light(1, 'Light'),
  moderate(2, 'Moderate'),
  strong(3, 'Strong');

  final int level;
  final String displayName; // Added displayName

  const SimplificationStrength(this.level, this.displayName);
}

/// LLM processing request
class LLMRequest extends Equatable {
  final String text;
  final RewriteMode mode;
  final SimplificationStrength strength; // Changed type and name
  final LLMProvider provider;
  final LLMModel model;
  final String? systemPrompt;
  final Map<String, dynamic>? additionalParams;

  const LLMRequest({
    required this.text,
    required this.mode,
    required this.strength, // Changed name
    required this.provider,
    required this.model,
    this.systemPrompt,
    this.additionalParams,
  });

  @override
  List<Object?> get props => [
    text,
    mode,
    strength,
    provider,
    model,
    systemPrompt,
    additionalParams, // Changed name
  ];
}

/// LLM processing response
class LLMResponse extends Equatable {
  final String processedText;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final Duration processingTime;
  final LLMProvider provider;
  final LLMModel model;
  final String? finishReason;

  const LLMResponse({
    required this.processedText,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalTokens,
    required this.processingTime,
    required this.provider,
    required this.model,
    this.finishReason,
  });

  /// Estimated cost in USD based on token rates
  double get estimatedCost {
    const inputRates = {
      LLMProvider.azureOpenAI: 0.005 / 1000, // GPT-4o rate
      LLMProvider.googleGemini: 0.00025 / 1000,
    };
    const outputRates = {
      LLMProvider.azureOpenAI: 0.015 / 1000,
      LLMProvider.googleGemini: 0.0005 / 1000,
    };

    return (inputTokens * (inputRates[provider] ?? 0)) +
        (outputTokens * (outputRates[provider] ?? 0));
  }

  @override
  List<Object?> get props => [
    processedText,
    inputTokens,
    outputTokens,
    totalTokens,
    processingTime,
    provider,
    model,
    finishReason,
  ];
}

/// Provider configuration
class LLMProviderConfig extends Equatable {
  final LLMProvider provider;
  final String apiKey;
  final String? endpoint;
  final String? deploymentName;
  final LLMModel defaultModel;
  final bool isConfigured;

  const LLMProviderConfig({
    required this.provider,
    required this.apiKey,
    this.endpoint,
    this.deploymentName,
    required this.defaultModel,
    this.isConfigured = false,
  });

  LLMProviderConfig copyWith({
    String? apiKey,
    String? endpoint,
    String? deploymentName,
    LLMModel? defaultModel,
    bool? isConfigured,
  }) {
    return LLMProviderConfig(
      provider: provider,
      apiKey: apiKey ?? this.apiKey,
      endpoint: endpoint ?? this.endpoint,
      deploymentName: deploymentName ?? this.deploymentName,
      defaultModel: defaultModel ?? this.defaultModel,
      isConfigured: isConfigured ?? this.isConfigured,
    );
  }

  @override
  List<Object?> get props => [
    provider,
    apiKey,
    endpoint,
    deploymentName,
    defaultModel,
    isConfigured,
  ];
}
