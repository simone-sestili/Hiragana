import '../../domain/entities/app_settings.dart';
import 'campfire_service.dart';
import 'telegram_service.dart';

/// A place a transcription can be sent to.
enum SendDestination { telegram, campfire }

/// Everything a destination may need to deliver one transcription.
class OutgoingNote {
  final String transcription;
  final String? title;
  final DateTime recordedAt;
  final int wordCount;

  /// Stable per transcription, so a retry does not create a second note.
  final String idempotencyKey;

  const OutgoingNote({
    required this.transcription,
    required this.recordedAt,
    required this.wordCount,
    required this.idempotencyKey,
    this.title,
  });
}

/// What happened to one send: where it arrived and why it did not elsewhere.
class SendOutcome {
  final Set<SendDestination> delivered;
  final Map<SendDestination, String> failures;

  const SendOutcome({this.delivered = const {}, this.failures = const {}});

  bool get isComplete => failures.isEmpty;

  /// User-facing text for every failure, one per line; null when complete.
  String? get errorMessage => isComplete ? null : failures.values.join('\n');
}

/// Delivers one note to one destination; returns whether it arrived.
typedef DestinationSend =
    Future<bool> Function(OutgoingNote note, AppSettings settings);

/// Sends a transcription to the destinations of a [SendMode].
///
/// Each destination is a [DestinationSend], so a new one is a new enum value,
/// a configuration check and a function; the UI does not change. Failures are
/// reported per destination so a retry can skip the ones that already worked.
class NoteSender {
  NoteSender({DestinationSend? telegram, DestinationSend? campfire})
    : _senders = {
        SendDestination.telegram: telegram ?? _sendToTelegram,
        SendDestination.campfire: campfire ?? _sendToCampfire,
      };

  final Map<SendDestination, DestinationSend> _senders;

  static Set<SendDestination> destinationsFor(SendMode mode) => switch (mode) {
    SendMode.telegram => {SendDestination.telegram},
    SendMode.campfire => {SendDestination.campfire},
    SendMode.both => {SendDestination.telegram, SendDestination.campfire},
  };

  static bool isConfigured(SendDestination destination, AppSettings settings) =>
      switch (destination) {
        SendDestination.telegram =>
          settings.telegramChatId?.trim().isNotEmpty ?? false,
        SendDestination.campfire => CampfireService.isSendUrl(
          settings.campfireSendUrl ?? '',
        ),
      };

  static String _notConfiguredMessage(SendDestination destination) =>
      switch (destination) {
        SendDestination.telegram =>
          'Configura il tuo Telegram Chat ID nelle Impostazioni',
        SendDestination.campfire =>
          'Configura il send URL di Campfire Notes nelle Impostazioni',
      };

  static String _failedMessage(SendDestination destination) =>
      switch (destination) {
        SendDestination.telegram =>
          'Invio a Telegram fallito. Controlla la connessione.',
        SendDestination.campfire =>
          'Invio a Campfire Notes fallito. Controlla la connessione e il send URL.',
      };

  /// Sends [note] to every destination of [mode] that is not in
  /// [alreadyDelivered] (the result of a previous, partly failed attempt).
  Future<SendOutcome> send(
    OutgoingNote note,
    AppSettings settings,
    SendMode mode, {
    Set<SendDestination> alreadyDelivered = const {},
  }) async {
    final delivered = {...alreadyDelivered};
    final failures = <SendDestination, String>{};

    for (final destination in destinationsFor(mode)) {
      if (delivered.contains(destination)) continue;
      if (!isConfigured(destination, settings)) {
        failures[destination] = _notConfiguredMessage(destination);
        continue;
      }
      final ok = await _senders[destination]!(note, settings);
      if (ok) {
        delivered.add(destination);
      } else {
        failures[destination] = _failedMessage(destination);
      }
    }
    return SendOutcome(delivered: delivered, failures: failures);
  }
}

Future<bool> _sendToTelegram(OutgoingNote note, AppSettings settings) {
  return TelegramService.sendTranscription(
    chatId: settings.telegramChatId!,
    transcription: note.transcription,
    sessionTitle: note.title,
    wordCount: note.wordCount,
    recordedAt: note.recordedAt,
  );
}

Future<bool> _sendToCampfire(OutgoingNote note, AppSettings settings) {
  return CampfireService.sendNote(
    sendUrl: settings.campfireSendUrl!,
    transcription: note.transcription,
    title: note.title,
    wordCount: note.wordCount,
    recordedAt: note.recordedAt,
    idempotencyKey: note.idempotencyKey,
  );
}
