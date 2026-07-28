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
