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

const _sendUrl =
    'https://inbox.example/v1/mailboxes/0123456789abcdef0123456789abcdef/notes';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<SendDestination> calls;
  late bool campfireWorks;
  late List<String?> errors;
  late int sentCount;

  setUp(() {
    calls = [];
    campfireWorks = true;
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
                calls.add(SendDestination.telegram);
                return true;
              },
              campfire: (note, s) async {
                calls.add(SendDestination.campfire);
                return campfireWorks;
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
    campfireSendUrl: _sendUrl,
  );

  testWidgets('a tap repeats the last used destination', (tester) async {
    await pumpButton(tester, configured.copyWith(sendMode: SendMode.campfire));
    expect(find.text('Campfire'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendDestination.campfire]);
    expect(sentCount, 1);
    expect(errors.last, isNull);
  });

  testWidgets('a long press chooses a destination, sends and remembers it', (
    tester,
  ) async {
    final container = await pumpButton(tester, configured);
    expect(find.text('Telegram'), findsOneWidget);

    await tester.longPress(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telegram + Campfire Notes'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendDestination.telegram, SendDestination.campfire]);
    expect(container.read(settingsProvider).sendMode, SendMode.both);
    expect(sentCount, 1);
  });

  testWidgets('shows the failure and sends only the missing part on retry', (
    tester,
  ) async {
    campfireWorks = false;
    await pumpButton(tester, configured.copyWith(sendMode: SendMode.both));

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendDestination.telegram, SendDestination.campfire]);
    expect(errors.last, contains('Campfire Notes'));
    expect(sentCount, 0);

    calls.clear();
    campfireWorks = true;
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(calls, [SendDestination.campfire]);
    expect(errors.last, isNull);
    expect(sentCount, 1);
  });
}
