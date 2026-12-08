import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/note_sender.dart';
import 'package:hiragana/domain/entities/app_settings.dart';

const _home = CampfireDestination(
  id: 'home',
  alias: 'PC casa',
  sendUrl:
      'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes',
);

const _work = CampfireDestination(
  id: 'work',
  alias: 'PC lavoro',
  sendUrl:
      'https://inbox.example/v1/mailboxes/fedcba9876543210fedcba9876543210/notes',
);

final _note = OutgoingNote(
  transcription: 'ciao',
  recordedAt: DateTime.utc(2026, 12, 7),
  wordCount: 1,
  idempotencyKey: 'session-1',
);

const _configured = AppSettings(
  telegramChatId: '42',
  campfireDestinations: [_home, _work],
);

void main() {
  late List<String> calls;
  late Set<String> failing;
  late NoteSender sender;

  setUp(() {
    calls = [];
    failing = {};
    sender = NoteSender(
      telegram: (note, settings) async {
        calls.add(SendTarget.telegram);
        return !failing.contains(SendTarget.telegram);
      },
      campfire: (note, destination) async {
        calls.add(destination.id);
        return !failing.contains(destination.id);
      },
    );
  });

  group('NoteSender', () {
    test('sends only where the target says', () async {
      final telegram = await sender.send(
        _note,
        _configured,
        SendTarget.telegram,
      );
      final work = await sender.send(_note, _configured, 'work');

      expect(calls, [SendTarget.telegram, 'work']);
      expect(telegram.delivered, {SendTarget.telegram});
      expect(work.delivered, {'work'});
      expect(telegram.isComplete && work.isComplete, isTrue);
    });

    test('sends to Telegram and every computer in order', () async {
      final outcome = await sender.send(_note, _configured, SendTarget.all);

      expect(calls, [SendTarget.telegram, 'home', 'work']);
      expect(outcome.isComplete, isTrue);
      expect(outcome.errorMessage, isNull);
    });

    test(
      'names the computer that is not configured, without sending',
      () async {
        final outcome = await sender.send(
          _note,
          const AppSettings(
            campfireDestinations: [
              CampfireDestination(
                id: 'home',
                alias: 'PC casa',
                sendUrl: 'https://example.com',
              ),
            ],
          ),
          'home',
        );

        expect(calls, isEmpty);
        expect(outcome.isComplete, isFalse);
        expect(outcome.failures.keys, ['home']);
        expect(outcome.errorMessage, contains('PC casa'));
      },
    );

    test('reports a computer that was removed', () async {
      final outcome = await sender.send(_note, _configured, 'gone');

      expect(calls, isEmpty);
      expect(outcome.failures.keys, ['gone']);
    });

    test('reports Telegram without a chat ID, without sending', () async {
      final outcome = await sender.send(
        _note,
        const AppSettings(),
        SendTarget.telegram,
      );

      expect(calls, isEmpty);
      expect(outcome.failures.keys, [SendTarget.telegram]);
      expect(outcome.errorMessage, contains('Telegram'));
    });

    test('keeps what arrived when one computer fails', () async {
      failing = {'work'};

      final outcome = await sender.send(_note, _configured, SendTarget.all);

      expect(outcome.delivered, {SendTarget.telegram, 'home'});
      expect(outcome.failures.keys, ['work']);
      expect(outcome.errorMessage, contains('PC lavoro'));
      expect(outcome.isComplete, isFalse);
    });

    test('a retry skips the destinations that already worked', () async {
      failing = {'work'};
      final first = await sender.send(_note, _configured, SendTarget.all);
      calls.clear();
      failing = {};

      final retry = await sender.send(
        _note,
        _configured,
        SendTarget.all,
        alreadyDelivered: first.delivered,
      );

      expect(calls, ['work']);
      expect(retry.isComplete, isTrue);
      expect(retry.delivered, {SendTarget.telegram, 'home', 'work'});
    });
  });
}
