import 'package:flutter_test/flutter_test.dart';
import 'package:hiragana/domain/entities/usage_statistics.dart';

void main() {
  group('UsageStatistics', () {
    test('records Azure usage in aggregate and provider totals', () {
      const original = UsageStatistics(totalTokens: 10);
      final updated = original.recordUsage(
        TokenUsageEvent(
          id: 'event-1',
          sessionId: 'session-1',
          provider: 'azure',
          model: 'model',
          operation: 'rewrite',
          inputTokens: 4,
          outputTokens: 6,
          estimatedCost: 0.02,
          timestamp: DateTime.utc(2026),
        ),
      );

      expect(updated.totalTokens, 20);
      expect(updated.totalOutputTokens, 6);
      expect(updated.azureTokens, 10);
      expect(updated.geminiTokens, 0);
      expect(updated.totalEstimatedCost, closeTo(0.02, 0.000001));
    });

    test('round-trips daily statistics through JSON', () {
      final original = UsageStatistics(
        totalRecordingTime: const Duration(minutes: 3),
        totalSessions: 2,
        totalTokens: 50,
        dailyStats: [
          DailyStatistics(
            date: DateTime.utc(2026, 1, 2),
            sessions: 2,
            tokens: 50,
            recordingTime: const Duration(minutes: 3),
            words: 200,
            cost: 0.04,
          ),
        ],
      );

      expect(UsageStatistics.fromJson(original.toJson()), original);
    });

    test('round-trips monthly statistics through JSON', () {
      const original = UsageStatistics(
        monthlyStats: [
          MonthlyStatistics(
            year: 2026,
            month: 11,
            sessions: 2,
            tokens: 90,
            outputTokens: 40,
            azureOutputTokens: 30,
            geminiOutputTokens: 10,
            recordingTime: Duration(minutes: 4),
            words: 300,
            cost: 0.05,
            azureCost: 0.04,
            geminiCost: 0.01,
          ),
        ],
      );

      expect(UsageStatistics.fromJson(original.toJson()), original);
    });

    test('limits statistics to one month', () {
      final statistics = UsageStatistics(
        totalSessions: 5,
        dailyStats: [
          DailyStatistics(date: DateTime(2026, 11, 30), tokens: 7),
          DailyStatistics(date: DateTime(2026, 12, 1), tokens: 9),
        ],
        monthlyStats: const [
          MonthlyStatistics(
            year: 2026,
            month: 11,
            sessions: 2,
            tokens: 60,
            outputTokens: 20,
            azureOutputTokens: 20,
            recordingTime: Duration(minutes: 3),
            cost: 0.03,
            azureCost: 0.03,
          ),
        ],
      );

      final november = statistics.forMonth(2026, 11);
      expect(november.totalSessions, 2);
      expect(november.totalOutputTokens, 20);
      expect(november.azureOutputTokens, 20);
      expect(november.azureEstimatedCost, closeTo(0.03, 0.000001));
      expect(november.averageTokensPerMinute, 20);
      expect(november.dailyStats.single.tokens, 7);

      final october = statistics.forMonth(2026, 10);
      expect(october.totalSessions, 0);
      expect(october.dailyStats, isEmpty);
    });

    test('formats time and cost for display', () {
      const statistics = UsageStatistics(
        totalRecordingTime: Duration(minutes: 125),
        totalEstimatedCost: 1.236,
      );

      expect(statistics.formattedTotalTime, '2h 5m');
      expect(statistics.formattedTotalCost, r'$1.24');
    });
  });
}
