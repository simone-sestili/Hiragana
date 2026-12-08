import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/services/note_sender.dart';
import 'package:hiragana/data/storage/local_storage_service.dart';
import 'package:hiragana/domain/entities/app_settings.dart';
import 'package:hiragana/providers/service_providers.dart';
import 'package:hiragana/providers/settings_provider.dart';
import 'package:hiragana/ui/widgets/send_note_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  late Set<String> failing;
  late List<String?> errors;
  late int sentCount;

  setUp(() {
    calls = [];
    failing = {};
    errors = [];
    sentCount = 0;
    // Haptic feedback goes through the platform channel.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
  });

  Future<ProviderContainer> pumpButton(
    WidgetTester tester,
    AppSettings settings,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService();
    await storage.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          settingsProvider.overrideWith(
            () => SettingsNotifier(settings, storage),
          ),
          noteSenderProvider.overrideWithValue(
            NoteSender(
              telegram: (note, s) async {
                calls.add(SendTarget.telegram);
                return true;
              },
              campfire: (note, destination) async {
                calls.add(destination.id);
                return !failing.contains(destination.id);
              },
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                child: SendNoteButton(
                  transcription: 'ciao',
                  wordCount: 1,
                  onError: errors.add,
                  onSent: () => sentCount++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(SendNoteButton)),
    );
  }

  const configured = AppSettings(
    telegramChatId: '42',
    campfireDestinations: [_home, _work],
  );

  testWidgets('a tap repeats the last used computer', (tester) async {
    await pumpButton(tester, configured.copyWith(sendTarget: 'work'));
    expect(find.text('PC lavoro'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, ['work']);
    expect(sentCount, 1);
    expect(errors.last, isNull);
  });

  testWidgets('a long press chooses a computer, sends and remembers it', (
    tester,
  ) async {
    final container = await pumpButton(tester, configured);
    expect(find.text('Telegram'), findsOneWidget);

    await tester.longPress(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'PC casa'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, ['home']);
    expect(container.read(settingsProvider).sendTarget, 'home');
    expect(sentCount, 1);
  });

  testWidgets('"Tutti" sends to Telegram and every computer', (tester) async {
    final container = await pumpButton(tester, configured);

    await tester.longPress(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Tutti'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendTarget.telegram, 'home', 'work']);
    expect(container.read(settingsProvider).sendTarget, SendTarget.all);
    expect(sentCount, 1);
  });

  testWidgets('falls back to Telegram when the computer was removed', (
    tester,
  ) async {
    await pumpButton(tester, configured.copyWith(sendTarget: 'gone'));
    expect(find.text('Telegram'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendTarget.telegram]);
  });

  testWidgets('shows the failure and sends only the missing part on retry', (
    tester,
  ) async {
    failing = {'work'};
    await pumpButton(tester, configured.copyWith(sendTarget: SendTarget.all));

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendTarget.telegram, 'home', 'work']);
    expect(errors.last, contains('PC lavoro'));
    expect(sentCount, 0);

    calls.clear();
    failing = {};
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, ['work']);
    expect(errors.last, isNull);
    expect(sentCount, 1);
  });
}
