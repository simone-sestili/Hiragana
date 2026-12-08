import 'package:equatable/equatable.dart';

/// Aggregate usage statistics
class UsageStatistics extends Equatable {
  /// Total recording time
  final Duration totalRecordingTime;

  /// Total number of sessions
  final int totalSessions;

  /// Total number of blocks created
  final int totalBlocks;

  /// Total words transcribed
  final int totalWords;

  /// Total characters transcribed
  final int totalCharacters;

  /// Total tokens used (all providers)
  final int totalTokens;

  /// Total output tokens (all providers)
  final int totalOutputTokens;

  /// Tokens used by Azure OpenAI
  final int azureTokens;

  /// Output tokens used by Azure OpenAI
  final int azureOutputTokens;

  /// Tokens used by Google Gemini
  final int geminiTokens;

  /// Output tokens used by Google Gemini
  final int geminiOutputTokens;

  /// Total estimated cost (USD)
  final double totalEstimatedCost;

  /// Azure estimated cost (USD)
  final double azureEstimatedCost;

  /// Gemini estimated cost (USD)
  final double geminiEstimatedCost;

  /// Statistics by day for trends
  final List<DailyStatistics> dailyStats;

  /// Statistics by week
  final List<WeeklyStatistics> weeklyStats;

  /// Statistics by month
  final List<MonthlyStatistics> monthlyStats;

  /// Most used rewrite mode
  final String? mostUsedMode;

  /// Average tokens per minute of speech
  final double averageTokensPerMinute;

  /// Average words per session
  final double averageWordsPerSession;

  const UsageStatistics({
    this.totalRecordingTime = Duration.zero,
    this.totalSessions = 0,
    this.totalBlocks = 0,
    this.totalWords = 0,
    this.totalCharacters = 0,
    this.totalTokens = 0,
    this.totalOutputTokens = 0,
    this.azureTokens = 0,
    this.azureOutputTokens = 0,
    this.geminiTokens = 0,
    this.geminiOutputTokens = 0,
    this.totalEstimatedCost = 0.0,
    this.azureEstimatedCost = 0.0,
    this.geminiEstimatedCost = 0.0,
    this.dailyStats = const [],
    this.weeklyStats = const [],
    this.monthlyStats = const [],
    this.mostUsedMode,
    this.averageTokensPerMinute = 0.0,
    this.averageWordsPerSession = 0.0,
  });

  /// Formatted total recording time
  String get formattedTotalTime {
    final hours = totalRecordingTime.inHours;
    final minutes = totalRecordingTime.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Formatted total cost
  String get formattedTotalCost => '\$${totalEstimatedCost.toStringAsFixed(2)}';

  /// Empty statistics factory
  factory UsageStatistics.empty() => const UsageStatistics();

  /// Statistics limited to one calendar month: totals from [monthlyStats],
  /// trend points from the days of [dailyStats] that fall in that month.
  UsageStatistics forMonth(int year, int month) {
    final m =
        monthlyStats
            .where((s) => s.year == year && s.month == month)
            .firstOrNull ??
        MonthlyStatistics(year: year, month: month);
    return UsageStatistics(
      totalRecordingTime: m.recordingTime,
      totalSessions: m.sessions,
      totalWords: m.words,
      totalTokens: m.tokens,
      totalOutputTokens: m.outputTokens,
      azureOutputTokens: m.azureOutputTokens,
      geminiOutputTokens: m.geminiOutputTokens,
      totalEstimatedCost: m.cost,
      azureEstimatedCost: m.azureCost,
      geminiEstimatedCost: m.geminiCost,
      dailyStats: dailyStats
          .where((d) => d.date.year == year && d.date.month == month)
          .toList(),
      monthlyStats: [m],
      averageTokensPerMinute: m.recordingTime.inMinutes > 0
          ? m.tokens / m.recordingTime.inMinutes
          : 0,
    );
  }

  /// Record a token usage event
  UsageStatistics recordUsage(TokenUsageEvent event) {
    final newTokens = event.totalTokens;
    return UsageStatistics(
      totalRecordingTime: totalRecordingTime,
      totalSessions: totalSessions,
      totalBlocks: totalBlocks,
      totalWords: totalWords,
      totalCharacters: totalCharacters,
      totalTokens: totalTokens + newTokens,
      totalOutputTokens: totalOutputTokens + event.outputTokens,
      azureTokens: event.provider == 'azure'
          ? azureTokens + newTokens
          : azureTokens,
      azureOutputTokens: event.provider == 'azure'
          ? azureOutputTokens + event.outputTokens
          : azureOutputTokens,
      geminiTokens: event.provider == 'gemini'
          ? geminiTokens + newTokens
          : geminiTokens,
      geminiOutputTokens: event.provider == 'gemini'
          ? geminiOutputTokens + event.outputTokens
          : geminiOutputTokens,
      totalEstimatedCost: totalEstimatedCost + event.estimatedCost,
      azureEstimatedCost: event.provider == 'azure'
          ? azureEstimatedCost + event.estimatedCost
          : azureEstimatedCost,
      geminiEstimatedCost: event.provider == 'gemini'
          ? geminiEstimatedCost + event.estimatedCost
          : geminiEstimatedCost,
      dailyStats: dailyStats,
      weeklyStats: weeklyStats,
      monthlyStats: monthlyStats,
      mostUsedMode: mostUsedMode,
      averageTokensPerMinute: averageTokensPerMinute,
      averageWordsPerSession: averageWordsPerSession,
    );
  }

  /// JSON serialization
  Map<String, dynamic> toJson() => {
    'totalRecordingTimeMs': totalRecordingTime.inMilliseconds,
    'totalSessions': totalSessions,
    'totalBlocks': totalBlocks,
    'totalWords': totalWords,
    'totalCharacters': totalCharacters,
    'totalTokens': totalTokens,
    'totalOutputTokens': totalOutputTokens,
    'azureTokens': azureTokens,
    'azureOutputTokens': azureOutputTokens,
    'geminiTokens': geminiTokens,
    'geminiOutputTokens': geminiOutputTokens,
    'totalEstimatedCost': totalEstimatedCost,
    'azureEstimatedCost': azureEstimatedCost,
    'geminiEstimatedCost': geminiEstimatedCost,
    'dailyStats': dailyStats
        .map(
          (d) => ({
            'date': d.date.toIso8601String(),
            'sessions': d.sessions,
            'tokens': d.tokens,
            'recordingTimeMs': d.recordingTime.inMilliseconds,
            'words': d.words,
            'cost': d.cost,
          }),
        )
        .toList(),
    'monthlyStats': monthlyStats
        .map(
          (m) => ({
            'year': m.year,
            'month': m.month,
            'sessions': m.sessions,
            'tokens': m.tokens,
            'outputTokens': m.outputTokens,
            'azureOutputTokens': m.azureOutputTokens,
            'geminiOutputTokens': m.geminiOutputTokens,
            'recordingTimeMs': m.recordingTime.inMilliseconds,
            'words': m.words,
            'cost': m.cost,
            'azureCost': m.azureCost,
            'geminiCost': m.geminiCost,
          }),
        )
        .toList(),
    'mostUsedMode': mostUsedMode,
    'averageTokensPerMinute': averageTokensPerMinute,
    'averageWordsPerSession': averageWordsPerSession,
  };

  /// JSON deserialization
  factory UsageStatistics.fromJson(Map<String, dynamic> json) {
    return UsageStatistics(
      totalRecordingTime: Duration(
        milliseconds: json['totalRecordingTimeMs'] as int? ?? 0,
      ),
      totalSessions: json['totalSessions'] as int? ?? 0,
      totalBlocks: json['totalBlocks'] as int? ?? 0,
      totalWords: json['totalWords'] as int? ?? 0,
      totalCharacters: json['totalCharacters'] as int? ?? 0,
      totalTokens: json['totalTokens'] as int? ?? 0,
      totalOutputTokens: json['totalOutputTokens'] as int? ?? 0,
      azureTokens: json['azureTokens'] as int? ?? 0,
      azureOutputTokens: json['azureOutputTokens'] as int? ?? 0,
      geminiTokens: json['geminiTokens'] as int? ?? 0,
      geminiOutputTokens: json['geminiOutputTokens'] as int? ?? 0,
      totalEstimatedCost: json['totalEstimatedCost'] as double? ?? 0.0,
      azureEstimatedCost: json['azureEstimatedCost'] as double? ?? 0.0,
      geminiEstimatedCost: json['geminiEstimatedCost'] as double? ?? 0.0,
      dailyStats: ((json['dailyStats'] as List?) ?? []).map((d) {
        final map = d as Map<String, dynamic>;
        return DailyStatistics(
          date: DateTime.parse(map['date'] as String),
          sessions: map['sessions'] as int? ?? 0,
          tokens: map['tokens'] as int? ?? 0,
          recordingTime: Duration(
            milliseconds: map['recordingTimeMs'] as int? ?? 0,
          ),
          words: map['words'] as int? ?? 0,
          cost: map['cost'] as double? ?? 0.0,
        );
      }).toList(),
      monthlyStats: ((json['monthlyStats'] as List?) ?? []).map((m) {
        final map = m as Map<String, dynamic>;
        return MonthlyStatistics(
          year: map['year'] as int,
          month: map['month'] as int,
          sessions: map['sessions'] as int? ?? 0,
          tokens: map['tokens'] as int? ?? 0,
          outputTokens: map['outputTokens'] as int? ?? 0,
          azureOutputTokens: map['azureOutputTokens'] as int? ?? 0,
          geminiOutputTokens: map['geminiOutputTokens'] as int? ?? 0,
          recordingTime: Duration(
            milliseconds: map['recordingTimeMs'] as int? ?? 0,
          ),
          words: map['words'] as int? ?? 0,
          cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
          azureCost: (map['azureCost'] as num?)?.toDouble() ?? 0.0,
          geminiCost: (map['geminiCost'] as num?)?.toDouble() ?? 0.0,
        );
      }).toList(),
      mostUsedMode: json['mostUsedMode'] as String?,
      averageTokensPerMinute: json['averageTokensPerMinute'] as double? ?? 0.0,
      averageWordsPerSession: json['averageWordsPerSession'] as double? ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [
    totalRecordingTime,
    totalSessions,
    totalBlocks,
    totalWords,
    totalCharacters,
    totalTokens,
    totalOutputTokens,
    azureTokens,
    azureOutputTokens,
    geminiTokens,
    geminiOutputTokens,
    totalEstimatedCost,
    azureEstimatedCost,
    geminiEstimatedCost,
    dailyStats,
    weeklyStats,
    monthlyStats,
    mostUsedMode,
    averageTokensPerMinute,
    averageWordsPerSession,
  ];
}

/// Daily statistics
class DailyStatistics extends Equatable {
  final DateTime date;
  final int sessions;
  final int tokens;
  final Duration recordingTime;
  final int words;
  final double cost;

  const DailyStatistics({
    required this.date,
    this.sessions = 0,
    this.tokens = 0,
    this.recordingTime = Duration.zero,
    this.words = 0,
    this.cost = 0.0,
  });

  @override
  List<Object?> get props => [
    date,
    sessions,
    tokens,
    recordingTime,
    words,
    cost,
  ];
}

/// Weekly statistics
class WeeklyStatistics extends Equatable {
  final DateTime weekStart;
  final int sessions;
  final int tokens;
  final Duration recordingTime;
  final int words;
  final double cost;

  const WeeklyStatistics({
    required this.weekStart,
    this.sessions = 0,
    this.tokens = 0,
    this.recordingTime = Duration.zero,
    this.words = 0,
    this.cost = 0.0,
  });

  @override
  List<Object?> get props => [
    weekStart,
    sessions,
    tokens,
    recordingTime,
    words,
    cost,
  ];
}

/// Monthly statistics
class MonthlyStatistics extends Equatable {
  final int year;
  final int month;
  final int sessions;
  final int tokens;
  final int outputTokens;
  final int azureOutputTokens;
  final int geminiOutputTokens;
  final Duration recordingTime;
  final int words;
  final double cost;
  final double azureCost;
  final double geminiCost;

  const MonthlyStatistics({
    required this.year,
    required this.month,
    this.sessions = 0,
    this.tokens = 0,
    this.outputTokens = 0,
    this.azureOutputTokens = 0,
    this.geminiOutputTokens = 0,
    this.recordingTime = Duration.zero,
    this.words = 0,
    this.cost = 0.0,
    this.azureCost = 0.0,
    this.geminiCost = 0.0,
  });

  String get monthName {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  @override
  List<Object?> get props => [
    year,
    month,
    sessions,
    tokens,
    outputTokens,
    azureOutputTokens,
    geminiOutputTokens,
    recordingTime,
    words,
    cost,
    azureCost,
    geminiCost,
  ];
}

/// Token usage event for tracking
class TokenUsageEvent extends Equatable {
  final String id;
  final String sessionId;
  final String? blockId;
  final String provider;
  final String model;
  final String operation;
  final int inputTokens;
  final int outputTokens;
  final double estimatedCost;
  final DateTime timestamp;

  const TokenUsageEvent({
    required this.id,
    required this.sessionId,
    this.blockId,
    required this.provider,
    required this.model,
    required this.operation,
    required this.inputTokens,
    required this.outputTokens,
    required this.estimatedCost,
    required this.timestamp,
  });

  int get totalTokens => inputTokens + outputTokens;

  @override
  List<Object?> get props => [
    id,
    sessionId,
    blockId,
    provider,
    model,
    operation,
    inputTokens,
    outputTokens,
    estimatedCost,
    timestamp,
  ];
}
