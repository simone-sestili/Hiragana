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

/// A computer running Campfire Notes that notes can be sent to: a name the user
/// picks and the "send URL" the extension shows for it. The URL can only add
/// notes, never read them.
class CampfireDestination extends Equatable {
  final String id;
  final String alias;
  final String sendUrl;

  const CampfireDestination({
    required this.id,
    this.alias = '',
    this.sendUrl = '',
  });

  /// What the UI calls it; an unnamed computer is still recognisable.
  String get displayName => alias.isEmpty ? 'Campfire Notes' : alias;

  CampfireDestination copyWith({String? alias, String? sendUrl}) =>
      CampfireDestination(
        id: id,
        alias: alias ?? this.alias,
        sendUrl: sendUrl ?? this.sendUrl,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'alias': alias,
    'sendUrl': sendUrl,
  };

  factory CampfireDestination.fromJson(Map<String, dynamic> json) =>
      CampfireDestination(
        id: json['id'] as String,
        alias: json['alias'] as String? ?? '',
        sendUrl: json['sendUrl'] as String? ?? '',
      );

  @override
  List<Object?> get props => [id, alias, sendUrl];
}

/// Values of [AppSettings.sendTarget] other than a [CampfireDestination] id.
abstract final class SendTarget {
  static const telegram = 'telegram';

  /// Telegram and every Campfire Notes computer.
  static const all = 'all';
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

  /// The computers running Campfire Notes, one send URL each.
  final List<CampfireDestination> campfireDestinations;

  /// Where the send button delivers, as the last one used: a [SendTarget] or
  /// the id of a [CampfireDestination]. Read it through [activeSendTarget].
  final String sendTarget;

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
    this.campfireDestinations = const [],
    this.sendTarget = SendTarget.telegram,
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

  /// [sendTarget], or Telegram once the computer it named has been removed.
  String get activeSendTarget {
    final known =
        sendTarget == SendTarget.telegram ||
        (sendTarget == SendTarget.all && campfireDestinations.isNotEmpty) ||
        campfireDestinations.any((d) => d.id == sendTarget);
    return known ? sendTarget : SendTarget.telegram;
  }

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
    'campfireDestinations': [for (final d in campfireDestinations) d.toJson()],
    'sendTarget': sendTarget,
  };

  /// JSON deserialization
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final destinations = _destinationsFromJson(json);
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
      campfireDestinations: destinations,
      sendTarget: _sendTargetFromJson(json, destinations),
    );
  }

  static const _legacyDestinationId = 'default';

  static List<CampfireDestination> _destinationsFromJson(
    Map<String, dynamic> json,
  ) {
    final stored = json['campfireDestinations'];
    if (stored is List) {
      return [
        for (final item in stored)
          if (item is Map<String, dynamic> && item['id'] is String)
            CampfireDestination.fromJson(item),
      ];
    }
    // Settings saved before several computers were supported held one URL.
    final legacyUrl = (json['campfireSendUrl'] as String?)?.trim() ?? '';
    return legacyUrl.isEmpty
        ? const []
        : [
            CampfireDestination(
              id: _legacyDestinationId,
              alias: 'Campfire Notes',
              sendUrl: legacyUrl,
            ),
          ];
  }

  static String _sendTargetFromJson(
    Map<String, dynamic> json,
    List<CampfireDestination> destinations,
  ) {
    final target = json['sendTarget'];
    if (target is String) return target;
    // The legacy `sendMode` was telegram, campfire or both.
    return switch (json['sendMode']) {
      'campfire' when destinations.isNotEmpty => destinations.first.id,
      'both' => SendTarget.all,
      _ => SendTarget.telegram,
    };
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
    List<CampfireDestination>? campfireDestinations,
    String? sendTarget,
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
      campfireDestinations: campfireDestinations ?? this.campfireDestinations,
      sendTarget: sendTarget ?? this.sendTarget,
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
    campfireDestinations,
    sendTarget,
  ];
}
