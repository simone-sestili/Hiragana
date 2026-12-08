import '../../domain/entities/app_settings.dart';
import 'campfire_service.dart';
import 'telegram_service.dart';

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
/// A destination is [SendTarget.telegram] or a Campfire Notes computer's id.
class SendOutcome {
  final Set<String> delivered;
  final Map<String, String> failures;

  const SendOutcome({this.delivered = const {}, this.failures = const {}});

  bool get isComplete => failures.isEmpty;

  /// User-facing text for every failure, one per line; null when complete.
  String? get errorMessage => isComplete ? null : failures.values.join('\n');
}

/// Delivers one note to Telegram; returns whether it arrived.
typedef TelegramSend =
    Future<bool> Function(OutgoingNote note, AppSettings settings);

/// Delivers one note to one Campfire Notes computer; true if it arrived.
typedef CampfireSend =
    Future<bool> Function(OutgoingNote note, CampfireDestination destination);

/// Sends a transcription to the destinations a send target stands for.
///
/// Failures are reported per destination so a retry can skip the ones that
/// already worked.
class NoteSender {
  NoteSender({TelegramSend? telegram, CampfireSend? campfire})
    : _telegram = telegram ?? _sendToTelegram,
      _campfire = campfire ?? _sendToCampfire;

  final TelegramSend _telegram;
  final CampfireSend _campfire;

  /// The destinations [target] stands for, in sending order: Telegram first.
  static List<String> destinationsFor(String target, AppSettings settings) =>
      target == SendTarget.all
      ? [
          SendTarget.telegram,
          for (final d in settings.campfireDestinations) d.id,
        ]
      : [target];

  /// Null once the note arrived, otherwise the message to show the user.
  Future<String?> _deliver(
    String destination,
    OutgoingNote note,
    AppSettings settings,
  ) async {
    if (destination == SendTarget.telegram) {
      if (settings.telegramChatId?.trim().isEmpty ?? true) {
        return 'Configura il tuo Telegram Chat ID nelle Impostazioni';
      }
      return await _telegram(note, settings)
          ? null
          : 'Invio a Telegram fallito. Controlla la connessione.';
    }

    final computer = settings.campfireDestinations
        .where((d) => d.id == destination)
        .firstOrNull;
    final name = computer?.displayName ?? 'Campfire Notes';
    if (computer == null || !CampfireService.isSendUrl(computer.sendUrl)) {
      return 'Configura il send URL di "$name" nelle Impostazioni';
    }
    return await _campfire(note, computer)
        ? null
        : 'Invio a "$name" fallito. Controlla la connessione e il send URL.';
  }

  /// Sends [note] to every destination of [target] that is not in
  /// [alreadyDelivered] (the result of a previous, partly failed attempt).
  Future<SendOutcome> send(
    OutgoingNote note,
    AppSettings settings,
    String target, {
    Set<String> alreadyDelivered = const {},
  }) async {
    final delivered = {...alreadyDelivered};
    final failures = <String, String>{};

    for (final destination in destinationsFor(target, settings)) {
      if (delivered.contains(destination)) continue;
      final failure = await _deliver(destination, note, settings);
      if (failure == null) {
        delivered.add(destination);
      } else {
        failures[destination] = failure;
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

Future<bool> _sendToCampfire(OutgoingNote note, CampfireDestination computer) {
  return CampfireService.sendNote(
    sendUrl: computer.sendUrl,
    transcription: note.transcription,
    title: note.title,
    wordCount: note.wordCount,
    recordedAt: note.recordedAt,
    idempotencyKey: note.idempotencyKey,
  );
}
