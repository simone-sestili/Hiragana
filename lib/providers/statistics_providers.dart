import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/usage_statistics.dart';
import '../data/storage/local_storage_service.dart';
import 'service_providers.dart';

/// Statistics state notifier
///
/// Loads persisted statistics from storage on init and persists
/// every update so data survives app restarts and updates.
class StatisticsNotifier extends Notifier<UsageStatistics> {
  StatisticsNotifier([this._initialStats]);

  final UsageStatistics? _initialStats;

  @override
  UsageStatistics build() {
    return _initialStats ?? const UsageStatistics();
  }

  LocalStorageService get _storage => ref.read(localStorageProvider);

  void updateStatistics(UsageStatistics stats) {
    state = stats;
    _persist();
  }

  void addTokenUsage({
    required int inputTokens,
    required int outputTokens,
    required String provider,
    required double cost,
  }) {
    final tokens = inputTokens + outputTokens;
    state = UsageStatistics(
      totalRecordingTime: state.totalRecordingTime,
      totalSessions: state.totalSessions,
      totalBlocks: state.totalBlocks,
      totalWords: state.totalWords,
      totalCharacters: state.totalCharacters,
      totalTokens: state.totalTokens + tokens,
      totalOutputTokens: state.totalOutputTokens + outputTokens,
      azureTokens: provider == 'azure'
          ? state.azureTokens + tokens
          : state.azureTokens,
      azureOutputTokens: provider == 'azure'
          ? state.azureOutputTokens + outputTokens
          : state.azureOutputTokens,
      geminiTokens: provider == 'gemini'
          ? state.geminiTokens + tokens
          : state.geminiTokens,
      geminiOutputTokens: provider == 'gemini'
          ? state.geminiOutputTokens + outputTokens
          : state.geminiOutputTokens,
      totalEstimatedCost: state.totalEstimatedCost + cost,
      azureEstimatedCost: provider == 'azure'
          ? state.azureEstimatedCost + cost
          : state.azureEstimatedCost,
      geminiEstimatedCost: provider == 'gemini'
          ? state.geminiEstimatedCost + cost
          : state.geminiEstimatedCost,
      dailyStats: _updateDailyStats(
        state.dailyStats,
        tokens: tokens,
        cost: cost,
      ),
      weeklyStats: state.weeklyStats,
      monthlyStats: state.monthlyStats,
      mostUsedMode: state.mostUsedMode,
      averageTokensPerMinute: state.totalRecordingTime.inMinutes > 0
          ? (state.totalTokens + tokens) / state.totalRecordingTime.inMinutes
          : 0,
      averageWordsPerSession: state.totalSessions > 0
          ? state.totalWords / state.totalSessions
          : 0,
    );
    _persist();
  }

  void addSession({
    required Duration duration,
    required int words,
    required int blocks,
    int inputTokens = 0,
    int outputTokens = 0,
    double cost = 0.0,
    String provider = 'azure',
  }) {
    final totalNewTokens = inputTokens + outputTokens;
    final newTotalSessions = state.totalSessions + 1;
    final newTotalRecordingTime = state.totalRecordingTime + duration;
    final newTotalWords = state.totalWords + words;
    final newTotalBlocks = state.totalBlocks + blocks;
    final newTotalTokens = state.totalTokens + totalNewTokens;

    state = UsageStatistics(
      totalRecordingTime: newTotalRecordingTime,
      totalSessions: newTotalSessions,
      totalBlocks: newTotalBlocks,
      totalWords: newTotalWords,
      totalCharacters: state.totalCharacters,
      totalTokens: newTotalTokens,
      totalOutputTokens: state.totalOutputTokens + outputTokens,
      azureTokens: provider == 'azure'
          ? state.azureTokens + totalNewTokens
          : state.azureTokens,
      azureOutputTokens: provider == 'azure'
          ? state.azureOutputTokens + outputTokens
          : state.azureOutputTokens,
      geminiTokens: provider == 'gemini'
          ? state.geminiTokens + totalNewTokens
          : state.geminiTokens,
      geminiOutputTokens: provider == 'gemini'
          ? state.geminiOutputTokens + outputTokens
          : state.geminiOutputTokens,
      totalEstimatedCost: state.totalEstimatedCost + cost,
      azureEstimatedCost: provider == 'azure'
          ? state.azureEstimatedCost + cost
          : state.azureEstimatedCost,
      geminiEstimatedCost: provider == 'gemini'
          ? state.geminiEstimatedCost + cost
          : state.geminiEstimatedCost,
      dailyStats: _updateDailyStats(
        state.dailyStats,
        sessions: 1,
        words: words,
        tokens: totalNewTokens,
        recordingTime: duration,
        cost: cost,
      ),
      weeklyStats: state.weeklyStats,
      monthlyStats: state.monthlyStats,
      mostUsedMode: state.mostUsedMode,
      averageTokensPerMinute: newTotalRecordingTime.inMinutes > 0
          ? newTotalTokens / newTotalRecordingTime.inMinutes
          : 0,
      averageWordsPerSession: newTotalSessions > 0
          ? newTotalWords / newTotalSessions
          : 0,
    );
    _persist();
  }

  /// Update daily statistics for today
  List<DailyStatistics> _updateDailyStats(
    List<DailyStatistics> current, {
    int sessions = 0,
    int words = 0,
    int tokens = 0,
    Duration recordingTime = Duration.zero,
    double cost = 0.0,
  }) {
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    final updated = [...current];
    final existingIndex = updated.indexWhere(
      (d) =>
          d.date.year == todayKey.year &&
          d.date.month == todayKey.month &&
          d.date.day == todayKey.day,
    );

    if (existingIndex >= 0) {
      final existing = updated[existingIndex];
      updated[existingIndex] = DailyStatistics(
        date: todayKey,
        sessions: existing.sessions + sessions,
        tokens: existing.tokens + tokens,
        recordingTime: existing.recordingTime + recordingTime,
        words: existing.words + words,
        cost: existing.cost + cost,
      );
    } else {
      updated.add(
        DailyStatistics(
          date: todayKey,
          sessions: sessions,
          tokens: tokens,
          recordingTime: recordingTime,
          words: words,
          cost: cost,
        ),
      );
      // Keep only last 30 days
      if (updated.length > 30) {
        updated.sort((a, b) => a.date.compareTo(b.date));
        updated.removeRange(0, updated.length - 30);
      }
    }

    return updated;
  }

  void _persist() {
    _storage.saveStatistics(state);
  }

  void reset() {
    state = const UsageStatistics();
    _persist();
  }
}

/// Statistics provider
final statisticsProvider =
    NotifierProvider<StatisticsNotifier, UsageStatistics>(
      StatisticsNotifier.new,
    );

/// Total tokens used today
final todayTokensProvider = Provider<int>((ref) {
  final stats = ref.watch(statisticsProvider);
  final today = DateTime.now();
  final todayStats = stats.dailyStats.where(
    (d) =>
        d.date.year == today.year &&
        d.date.month == today.month &&
        d.date.day == today.day,
  );

  if (todayStats.isEmpty) return 0;
  return todayStats.first.tokens;
});

/// Provider usage breakdown (output tokens)
final providerBreakdownProvider = Provider<Map<String, double>>((ref) {
  final stats = ref.watch(statisticsProvider);
  final total = stats.totalOutputTokens;

  if (total == 0) {
    return {'Azure': 0.5, 'Gemini': 0.5};
  }

  return {
    'Azure': stats.azureOutputTokens / total,
    'Gemini': stats.geminiOutputTokens / total,
  };
});
