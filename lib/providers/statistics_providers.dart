import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/usage_statistics.dart';

/// Statistics state notifier
class StatisticsNotifier extends Notifier<UsageStatistics> {
  @override
  UsageStatistics build() => const UsageStatistics();
  
  void updateStatistics(UsageStatistics stats) {
    state = stats;
  }
  
  void addTokenUsage({
    required int tokens,
    required String provider,
    required double cost,
  }) {
    // Update totals
    state = UsageStatistics(
      totalRecordingTime: state.totalRecordingTime,
      totalSessions: state.totalSessions,
      totalBlocks: state.totalBlocks,
      totalWords: state.totalWords,
      totalCharacters: state.totalCharacters,
      totalTokens: state.totalTokens + tokens,
      azureTokens: provider == 'azure' 
          ? state.azureTokens + tokens 
          : state.azureTokens,
      geminiTokens: provider == 'gemini'
          ? state.geminiTokens + tokens
          : state.geminiTokens,
      totalEstimatedCost: state.totalEstimatedCost + cost,
      azureEstimatedCost: provider == 'azure'
          ? state.azureEstimatedCost + cost
          : state.azureEstimatedCost,
      geminiEstimatedCost: provider == 'gemini'
          ? state.geminiEstimatedCost + cost
          : state.geminiEstimatedCost,
      dailyStats: state.dailyStats,
      weeklyStats: state.weeklyStats,
      monthlyStats: state.monthlyStats,
      mostUsedMode: state.mostUsedMode,
      averageTokensPerMinute: state.averageTokensPerMinute,
      averageWordsPerSession: state.averageWordsPerSession,
    );
  }
  
  void addSession({
    required Duration duration,
    required int words,
    required int blocks,
  }) {
    final newTotalSessions = state.totalSessions + 1;
    final newTotalRecordingTime = state.totalRecordingTime + duration;
    final newTotalWords = state.totalWords + words;
    final newTotalBlocks = state.totalBlocks + blocks;
    
    state = UsageStatistics(
      totalRecordingTime: newTotalRecordingTime,
      totalSessions: newTotalSessions,
      totalBlocks: newTotalBlocks,
      totalWords: newTotalWords,
      totalCharacters: state.totalCharacters,
      totalTokens: state.totalTokens,
      azureTokens: state.azureTokens,
      geminiTokens: state.geminiTokens,
      totalEstimatedCost: state.totalEstimatedCost,
      azureEstimatedCost: state.azureEstimatedCost,
      geminiEstimatedCost: state.geminiEstimatedCost,
      dailyStats: state.dailyStats,
      weeklyStats: state.weeklyStats,
      monthlyStats: state.monthlyStats,
      mostUsedMode: state.mostUsedMode,
      averageTokensPerMinute: state.totalRecordingTime.inMinutes > 0
          ? state.totalTokens / state.totalRecordingTime.inMinutes
          : 0,
      averageWordsPerSession: newTotalSessions > 0
          ? newTotalWords / newTotalSessions
          : 0,
    );
  }
  
  void reset() {
    state = const UsageStatistics();
  }
}

/// Statistics provider
final statisticsProvider = NotifierProvider<StatisticsNotifier, UsageStatistics>(StatisticsNotifier.new);

/// Total tokens used today
final todayTokensProvider = Provider<int>((ref) {
  final stats = ref.watch(statisticsProvider);
  final today = DateTime.now();
  final todayStats = stats.dailyStats.where((d) =>
      d.date.year == today.year &&
      d.date.month == today.month &&
      d.date.day == today.day);
  
  if (todayStats.isEmpty) return 0;
  return todayStats.first.tokens;
});

/// Provider usage breakdown
final providerBreakdownProvider = Provider<Map<String, double>>((ref) {
  final stats = ref.watch(statisticsProvider);
  final total = stats.totalTokens;
  
  if (total == 0) {
    return {'Azure': 0.5, 'Gemini': 0.5};
  }
  
  return {
    'Azure': stats.azureTokens / total,
    'Gemini': stats.geminiTokens / total,
  };
});
