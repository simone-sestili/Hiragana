import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/campfire_service.dart';

const _id = '0123456789abcdef0123456789abcdef';

void main() {
  group('CampfireService.isSendUrl', () {
    test('accepts the send URL shown by Campfire Notes', () {
      expect(
        CampfireService.isSendUrl(
          'https://campfire-inbox.me.workers.dev/v1/mailboxes/$_id/notes',
        ),
        isTrue,
      );
      expect(
        CampfireService.isSendUrl(
          ' https://inbox.example/v1/mailboxes/$_id/notes\n',
        ),
        isTrue,
      );
    });

    test('rejects anything else', () {
      for (final url in [
        '',
        'https://inbox.example',
        'http://inbox.example/v1/mailboxes/$_id/notes',
        'https://inbox.example/v1/mailboxes/short/notes',
        'https://inbox.example/v1/mailboxes/$_id',
        'https://inbox.example/v1/mailboxes/$_id/notes/extra',
        'https://inbox.example/v1/mailboxes/${_id.toUpperCase()}/notes',
      ]) {
        expect(CampfireService.isSendUrl(url), isFalse, reason: url);
      }
    });
  });

  group('CampfireService.buildPayload', () {
    test('describes the note with the fields of the Inbox protocol', () {
      final payload = CampfireService.buildPayload(
        transcription: 'Buongiorno',
        title: 'Idea',
        wordCount: 1,
        recordedAt: DateTime.parse('2026-12-07T11:30:00+01:00'),
        idempotencyKey: 'session-1',
      );

      expect(payload, {
        'body': 'Buongiorno',
        'title': 'Idea',
        'createdAt': '2026-12-07T10:30:00.000Z',
        'metadata': {'source': 'hiragana', 'wordCount': '1'},
        'idempotencyKey': 'session-1',
      });
    });

    test('leaves out what it does not have', () {
      final payload = CampfireService.buildPayload(transcription: 'ciao');

      expect(payload, {
        'body': 'ciao',
        'metadata': {'source': 'hiragana'},
      });
    });

    test('keeps the title acceptable to the server', () {
      final multiline = CampfireService.buildPayload(
        transcription: 'x',
        title: '  one\ntwo  ',
      );
      final long = CampfireService.buildPayload(
        transcription: 'x',
        title: 'a' * 300,
      );
      final blank = CampfireService.buildPayload(
        transcription: 'x',
        title: '  \n ',
      );

      expect(multiline['title'], 'one two');
      expect((long['title'] as String).length, 200);
      expect(blank.containsKey('title'), isFalse);
    });
  });
}
