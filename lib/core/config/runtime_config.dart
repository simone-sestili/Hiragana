/// Build-time configuration for optional developer integrations.
///
/// Values are supplied with `--dart-define-from-file` and intentionally have
/// safe, disabled defaults so a clean checkout can be built and tested.
abstract final class RuntimeConfig {
  static const bool remoteLoggingEnabled = bool.fromEnvironment(
    'REMOTE_LOGGING_ENABLED',
    defaultValue: false,
  );

  static const String betterStackIngestionHost = String.fromEnvironment(
    'BETTERSTACK_INGESTION_HOST',
  );

  static const String betterStackSourceToken = String.fromEnvironment(
    'BETTERSTACK_SOURCE_TOKEN',
  );

  static const String telegramBotToken = String.fromEnvironment(
    'TELEGRAM_BOT_TOKEN',
  );

  static bool get isRemoteLoggingConfigured =>
      remoteLoggingEnabled &&
      betterStackIngestionHost.isNotEmpty &&
      betterStackSourceToken.isNotEmpty;

  static bool get isTelegramConfigured => telegramBotToken.isNotEmpty;
}
