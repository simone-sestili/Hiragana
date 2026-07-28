import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/storage/local_storage_service.dart';
import 'package:hiragana/domain/entities/app_settings.dart';
import 'package:hiragana/domain/entities/usage_statistics.dart';
import 'package:hiragana/main.dart';
import 'package:hiragana/providers/service_providers.dart';
import 'package:hiragana/providers/session_providers.dart';
import 'package:hiragana/providers/settings_provider.dart';
import 'package:hiragana/providers/statistics_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('boots into the Hiragana home experience', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService();
    await storage.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          settingsProvider.overrideWith(
            () => SettingsNotifier(const AppSettings(), storage),
          ),
          sessionsListProvider.overrideWith(
            () => SessionsListNotifier(const [], storage),
          ),
          statisticsProvider.overrideWith(
            () => StatisticsNotifier(const UsageStatistics()),
          ),
        ],
        child: const HiraganaApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Hiragana'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
