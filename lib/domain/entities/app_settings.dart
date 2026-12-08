import 'package:equatable/equatable.dart';
import 'package:hiragana/domain/entities/llm_entities.dart';

/// Theme mode options
enum AppThemeMode {
  system('System'),
  dark('Dark'),
  light('Light');

  final String displayName;
  const AppThemeMode(this.displayName);
}

/// Where the transcription "send" button delivers to. The last one used is
/// remembered, so a plain tap repeats it.
enum SendMode {
  telegram('Telegram', 'Telegram'),
  campfire('Campfire', 'Campfire Notes'),
  both('Entrambi', 'Telegram + Campfire Notes');

  /// Short text for the button.
  final String label;

  /// Full text for the chooser.
  final String menuLabel;
  const SendMode(this.label, this.menuLabel);

  static SendMode fromName(String? name) => SendMode.values.firstWhere(
    (mode) => mode.name == name,
    orElse: () => SendMode.telegram,
  );
}

/// Application settings
class AppSettings extends Equatable {
  /// Current theme mode
  final AppThemeMode themeMode;

  /// Selected AI provider key
  final String selectedProvider;

  /// Simplification strength (1-3)
  final SimplificationStrength simplificationStrength;

  /// Preferred language code for transcription
  final String languageCode;

  /// Whether onboarding has been completed
  final bool onboardingComplete;

  /// Azure OpenAI API key
  final String? azureApiKey;

  /// Azure OpenAI endpoint
  final String? azureEndpoint;

  /// Azure deployment name
  final String? azureDeploymentName;

  /// Azure OpenAI API version
  final String? azureApiVersion;

  /// Google Gemini API key
  final String? geminiApiKey;

  /// Storage path for recordings and transcripts
  final String? storagePath;

  /// Auto-simplify after transcription
  final bool autoSimplify;

  /// Show raw text by default in block editor
  final bool showRawTextByDefault;

  /// Enable haptic feedback
  final bool hapticFeedbackEnabled;

  /// Keep screen awake during recording
  final bool keepScreenAwake;

  /// High quality audio recording
  final bool highQualityAudio;

  /// Telegram chat ID for sending transcriptions.
  /// The user must set this from the Settings screen.
  final String? telegramChatId;

  /// Campfire Notes "send URL" (`https://…/v1/mailboxes/<id>/notes`), shown by
  /// the Campfire Notes extension. It can only add notes, never read them.
  final String? campfireSendUrl;

  /// Destination(s) of the send button; the last one used.
  final SendMode sendMode;

  const AppSettings({
    this.themeMode = AppThemeMode.dark,
    this.selectedProvider = 'azure',
    this.simplificationStrength = SimplificationStrength.moderate,
    this.languageCode = 'it',
    this.onboardingComplete = false,
    this.azureApiKey,
    this.azureEndpoint,
    this.azureDeploymentName,
    this.azureApiVersion,
    this.geminiApiKey,
    this.storagePath,
    this.autoSimplify = true,
    this.showRawTextByDefault = false,
    this.hapticFeedbackEnabled = true,
    this.keepScreenAwake = true,
    this.highQualityAudio = true,
    this.telegramChatId,
    this.campfireSendUrl,
    this.sendMode = SendMode.telegram,
  });

  /// Default settings factory
  factory AppSettings.defaults() => const AppSettings();

  /// Whether Azure is properly configured
  bool get isAzureConfigured =>
      azureApiKey != null &&
      azureApiKey!.isNotEmpty &&
      azureEndpoint != null &&
      azureEndpoint!.isNotEmpty;

  /// Whether Gemini is properly configured
  bool get isGeminiConfigured =>
      geminiApiKey != null && geminiApiKey!.isNotEmpty;

  /// Whether any provider is configured
  bool get hasConfiguredProvider => isAzureConfigured || isGeminiConfigured;

  /// JSON serialization
  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'selectedProvider': selectedProvider,
    'simplificationStrength': simplificationStrength.level,
    'languageCode': languageCode,
    'onboardingComplete': onboardingComplete,
    'azureApiKey': azureApiKey,
    'azureEndpoint': azureEndpoint,
    'azureDeploymentName': azureDeploymentName,
    'azureApiVersion': azureApiVersion,
    'geminiApiKey': geminiApiKey,
    'storagePath': storagePath,
    'autoSimplify': autoSimplify,
    'showRawTextByDefault': showRawTextByDefault,
    'hapticFeedbackEnabled': hapticFeedbackEnabled,
    'keepScreenAwake': keepScreenAwake,
    'highQualityAudio': highQualityAudio,
    'telegramChatId': telegramChatId,
    'campfireSendUrl': campfireSendUrl,
    'sendMode': sendMode.name,
  };

  /// JSON deserialization
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: AppThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => AppThemeMode.dark,
      ),
      selectedProvider: json['selectedProvider'] as String? ?? 'azure',
      simplificationStrength: SimplificationStrength.values.firstWhere(
        (e) => e.level == (json['simplificationStrength'] as int? ?? 2),
        orElse: () => SimplificationStrength.moderate,
      ),
      languageCode: json['languageCode'] as String? ?? 'it',
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      azureApiKey: json['azureApiKey'] as String?,
      azureEndpoint: json['azureEndpoint'] as String?,
      azureDeploymentName: json['azureDeploymentName'] as String?,
      azureApiVersion: json['azureApiVersion'] as String?,
      geminiApiKey: json['geminiApiKey'] as String?,
      storagePath: json['storagePath'] as String?,
      autoSimplify: json['autoSimplify'] as bool? ?? true,
      showRawTextByDefault: json['showRawTextByDefault'] as bool? ?? false,
      hapticFeedbackEnabled: json['hapticFeedbackEnabled'] as bool? ?? true,
      keepScreenAwake: json['keepScreenAwake'] as bool? ?? true,
      highQualityAudio: json['highQualityAudio'] as bool? ?? true,
      telegramChatId: json['telegramChatId'] as String?,
      campfireSendUrl: json['campfireSendUrl'] as String?,
      sendMode: SendMode.fromName(json['sendMode'] as String?),
    );
  }

  AppSettings copyWith({
    AppThemeMode? themeMode,
    String? selectedProvider,
    SimplificationStrength? simplificationStrength,
    String? languageCode,
    bool? onboardingComplete,
    String? azureApiKey,
    String? azureEndpoint,
    String? azureDeploymentName,
    String? azureApiVersion,
    String? geminiApiKey,
    String? storagePath,
    bool? autoSimplify,
    bool? showRawTextByDefault,
    bool? hapticFeedbackEnabled,
    bool? keepScreenAwake,
    bool? highQualityAudio,
    String? telegramChatId,
    String? campfireSendUrl,
    SendMode? sendMode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      selectedProvider: selectedProvider ?? this.selectedProvider,
      simplificationStrength:
          simplificationStrength ?? this.simplificationStrength,
      languageCode: languageCode ?? this.languageCode,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      azureApiKey: azureApiKey ?? this.azureApiKey,
      azureEndpoint: azureEndpoint ?? this.azureEndpoint,
      azureDeploymentName: azureDeploymentName ?? this.azureDeploymentName,
      azureApiVersion: azureApiVersion ?? this.azureApiVersion,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      storagePath: storagePath ?? this.storagePath,
      autoSimplify: autoSimplify ?? this.autoSimplify,
      showRawTextByDefault: showRawTextByDefault ?? this.showRawTextByDefault,
      hapticFeedbackEnabled:
          hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      highQualityAudio: highQualityAudio ?? this.highQualityAudio,
      telegramChatId: telegramChatId ?? this.telegramChatId,
      campfireSendUrl: campfireSendUrl ?? this.campfireSendUrl,
      sendMode: sendMode ?? this.sendMode,
    );
  }

  @override
  List<Object?> get props => [
    themeMode,
    selectedProvider,
    simplificationStrength,
    languageCode,
    onboardingComplete,
    azureApiKey,
    azureEndpoint,
    azureDeploymentName,
    azureApiVersion,
    geminiApiKey,
    storagePath,
    autoSimplify,
    showRawTextByDefault,
    hapticFeedbackEnabled,
    keepScreenAwake,
    highQualityAudio,
    telegramChatId,
    campfireSendUrl,
    sendMode,
  ];
}
