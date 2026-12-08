import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/data/storage/local_storage_service.dart';
import 'package:hiragana/providers/service_providers.dart';
import 'package:hiragana/providers/statistics_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService();
    await storage.init();
    container = ProviderContainer(
      overrides: [localStorageProvider.overrideWithValue(storage)],
    );
  });

  tearDown(() => container.dispose());

  test('accumulates usage in the current month per provider', () {
    final notifier = container.read(statisticsProvider.notifier);
    notifier.addSession(
      duration: const Duration(minutes: 2),
      words: 100,
      blocks: 0,
      inputTokens: 10,
      outputTokens: 5,
      cost: 0.02,
    );
    notifier.addTokenUsage(
      inputTokens: 4,
      outputTokens: 3,
      provider: 'gemini',
      cost: 0.01,
    );

    final now = DateTime.now();
    final month = container.read(statisticsProvider).monthlyStats.single;
    expect((month.year, month.month), (now.year, now.month));
    expect(month.sessions, 1);
    expect(month.words, 100);
    expect(month.tokens, 22);
    expect(month.outputTokens, 8);
    expect(month.azureOutputTokens, 5);
    expect(month.geminiOutputTokens, 3);
    expect(month.azureCost, closeTo(0.02, 0.000001));
    expect(month.geminiCost, closeTo(0.01, 0.000001));
  });

  test('period selection filters the exposed statistics', () {
    container
        .read(statisticsProvider.notifier)
        .addSession(duration: const Duration(minutes: 1), words: 10, blocks: 0);
    expect(container.read(periodStatisticsProvider).totalSessions, 1);

    container.read(statisticsPeriodProvider.notifier).select(DateTime(2000, 1));
    expect(container.read(periodStatisticsProvider).totalSessions, 0);

    container.read(statisticsPeriodProvider.notifier).select(null);
    expect(container.read(periodStatisticsProvider).totalSessions, 1);
  });
}
