import '../entities/transcription_session.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Repository interface for managing transcription sessions.
/// 
/// This abstraction allows for different storage implementations
/// (local, cloud, hybrid) while maintaining a consistent API.
abstract class SessionRepository {
  /// Creates a new transcription session
  Future<Result<TranscriptionSession, StorageError>> createSession({
    required String title,
    String? audioFilePath,
  });
  
  /// Gets a session by ID
  Future<Result<TranscriptionSession, StorageError>> getSession(String id);
  
  /// Gets all sessions, optionally filtered and sorted
  Future<Result<List<TranscriptionSession>, StorageError>> getAllSessions({
    bool? favoritesOnly,
    List<String>? tags,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    SessionSortBy sortBy = SessionSortBy.updatedAt,
    bool descending = true,
  });
  
  /// Gets recent sessions (last N)
  Future<Result<List<TranscriptionSession>, StorageError>> getRecentSessions({
    int limit = 10,
  });
  
  /// Updates an existing session
  Future<Result<TranscriptionSession, StorageError>> updateSession(
    TranscriptionSession session,
  );
  
  /// Deletes a session and all its blocks
  Future<Result<void, StorageError>> deleteSession(String id);
  
  /// Deletes multiple sessions
  Future<Result<void, StorageError>> deleteSessions(List<String> ids);
  
  /// Toggles favorite status
  Future<Result<TranscriptionSession, StorageError>> toggleFavorite(String id);
  
  /// Updates session tags
  Future<Result<TranscriptionSession, StorageError>> updateTags(
    String id, 
    List<String> tags,
  );
  
  /// Gets all unique tags across sessions
  Future<Result<List<String>, StorageError>> getAllTags();
  
  /// Exports a session to text format
  Future<Result<String, StorageError>> exportToText(
    String id, {
    bool includeRawText = false,
    bool includeMetadata = false,
  });
  
  /// Gets session count
  Future<Result<int, StorageError>> getSessionCount();
  
  /// Watches a specific session for changes
  Stream<TranscriptionSession?> watchSession(String id);
  
  /// Watches all sessions for changes
  Stream<List<TranscriptionSession>> watchAllSessions();
}

/// Sorting options for sessions
enum SessionSortBy {
  createdAt,
  updatedAt,
  title,
  duration,
  wordCount,
}
