import '../entities/usage_statistics.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Repository interface for usage statistics and token accounting.
/// 
/// This repository handles all analytics and cost tracking,
/// providing insights for the statistics screen.
abstract class StatisticsRepository {
  /// Records a token usage event
  Future<Result<void, StorageError>> recordTokenUsage(TokenUsageEvent event);
  
  /// Gets aggregate usage statistics
  Future<Result<UsageStatistics, StorageError>> getUsageStatistics();
  
  /// Gets daily statistics for a date range
  Future<Result<List<DailyStatistics>, StorageError>> getDailyStatistics({
    required DateTime startDate,
    required DateTime endDate,
  });
  
  /// Gets weekly statistics
  Future<Result<List<WeeklyStatistics>, StorageError>> getWeeklyStatistics({
    int weeks = 4,
  });
  
  /// Gets monthly statistics
  Future<Result<List<MonthlyStatistics>, StorageError>> getMonthlyStatistics({
    int months = 12,
  });
  
  /// Gets statistics for a specific provider
  Future<Result<UsageStatistics, StorageError>> getStatisticsByProvider(
    String provider,
  );
  
  /// Gets token usage events
  Future<Result<List<TokenUsageEvent>, StorageError>> getTokenUsageEvents({
    String? sessionId,
    String? provider,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  });
  
  /// Gets the total estimated cost
  Future<Result<double, StorageError>> getTotalEstimatedCost({
    DateTime? startDate,
    DateTime? endDate,
  });
  
  /// Gets estimated cost by provider
  Future<Result<Map<String, double>, StorageError>> getCostByProvider({
    DateTime? startDate,
    DateTime? endDate,
  });
  
  /// Gets the most used rewrite mode
  Future<Result<String?, StorageError>> getMostUsedMode();
  
  /// Clears all statistics (use with caution)
  Future<Result<void, StorageError>> clearStatistics();
  
  /// Watches for statistics updates
  Stream<UsageStatistics> watchStatistics();
}
