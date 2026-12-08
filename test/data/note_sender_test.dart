import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/note_sender.dart';
import 'package:hiragana/domain/entities/app_settings.dart';

const _sendUrl =
    'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes';

final _note = OutgoingNote(
  transcription: 'ciao',
  recordedAt: DateTime.utc(2026, 12, 7),
  wordCount: 1,
  idempotencyKey: 'session-1',
);

const _configured = AppSettings(
  telegramChatId: '42',
  campfireSendUrl: _sendUrl,
);

void main() {
  late List<SendDestination> calls;
  late bool telegramWorks;
  late bool campfireWorks;
  late NoteSender sender;

  setUp(() {
    calls = [];
    telegramWorks = true;
    campfireWorks = true;
    sender = NoteSender(
      telegram: (note, settings) async {
        calls.add(SendDestination.telegram);
        return telegramWorks;
      },
      campfire: (note, settings) async {
        calls.add(SendDestination.campfire);
        return campfireWorks;
      },
    );
  });

  group('NoteSender', () {
    test('sends only where the mode says', () async {
      final telegram = await sender.send(_note, _configured, SendMode.telegram);
      final campfire = await sender.send(_note, _configured, SendMode.campfire);

      expect(calls, [SendDestination.telegram, SendDestination.campfire]);
      expect(telegram.delivered, {SendDestination.telegram});
      expect(campfire.delivered, {SendDestination.campfire});
      expect(telegram.isComplete && campfire.isComplete, isTrue);
    });

    test('sends to both destinations in order', () async {
      final outcome = await sender.send(_note, _configured, SendMode.both);

      expect(calls, [SendDestination.telegram, SendDestination.campfire]);
      expect(outcome.isComplete, isTrue);
      expect(outcome.errorMessage, isNull);
    });

    test(
      'reports a destination that is not configured, without sending',
      () async {
        final outcome = await sender.send(
          _note,
          const AppSettings(telegramChatId: '42'),
          SendMode.campfire,
        );

        expect(calls, isEmpty);
        expect(outcome.isComplete, isFalse);
        expect(outcome.failures.keys, [SendDestination.campfire]);
        expect(outcome.errorMessage, contains('Campfire Notes'));
      },
    );

    test('treats an invalid send URL as not configured', () async {
      final outcome = await sender.send(
        _note,
        const AppSettings(campfireSendUrl: 'https://example.com'),
        SendMode.campfire,
      );

      expect(calls, isEmpty);
      expect(outcome.isComplete, isFalse);
    });

    test('keeps what arrived when the other destination fails', () async {
      campfireWorks = false;

      final outcome = await sender.send(_note, _configured, SendMode.both);

      expect(outcome.delivered, {SendDestination.telegram});
      expect(outcome.failures.keys, [SendDestination.campfire]);
      expect(outcome.isComplete, isFalse);
    });

    test('a retry skips the destinations that already worked', () async {
      campfireWorks = false;
      final first = await sender.send(_note, _configured, SendMode.both);
      calls.clear();
      campfireWorks = true;

      final retry = await sender.send(
        _note,
        _configured,
        SendMode.both,
        alreadyDelivered: first.delivered,
      );

      expect(calls, [SendDestination.campfire]);
      expect(retry.isComplete, isTrue);
      expect(retry.delivered, {
        SendDestination.telegram,
        SendDestination.campfire,
      });
    });
  });
}
