import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/app_constants.dart';
import '../../core/logging/betterstack_logger.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/transcription_session.dart';
import '../../domain/entities/semantic_block.dart';
import '../../domain/entities/usage_statistics.dart';

/// Local storage service using SharedPreferences.
/// 
/// Note: In a production app with large data volumes, you'd want to
/// use SQLite or a similar database. SharedPreferences is suitable
/// for settings and small amounts of cached data.
class LocalStorageService {
  late SharedPreferences _prefs;
  
  /// Request storage permission if needed
  Future<bool> ensureStoragePermission() async {
    final status = await Permission.storage.request();
    if (status.isGranted) return true;
    // For Android 13+ (API 33+), try manageExternalStorage
    final manageStatus = await Permission.manageExternalStorage.request();
    return manageStatus.isGranted;
  }

  /// Initialize the storage service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // Settings
  // ══════════════════════════════════════════════════════════════════════════
  
  Future<AppSettings> getSettings() async {
    final json = _prefs.getString(StorageKeys.settings);
    if (json == null) return AppSettings.defaults();
    
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (e) {
      return AppSettings.defaults();
    }
  }
  
  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(StorageKeys.settings, jsonEncode(settings.toJson()));
    BetterStackLogger.debug('Settings saved successfully');
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // Sessions
  // ══════════════════════════════════════════════════════════════════════════
  
  static const _sessionsKey = 'sessions';
  
  Future<List<TranscriptionSession>> getAllSessions() async {
    final json = _prefs.getString(_sessionsKey);
    if (json == null) return [];
    
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => TranscriptionSession.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }
  
  Future<TranscriptionSession?> getSession(String id) async {
    final sessions = await getAllSessions();
    return sessions.cast<TranscriptionSession?>().firstWhere(
      (s) => s?.id == id,
      orElse: () => null,
    );
  }
  
  Future<void> saveSession(TranscriptionSession session) async {
    if (!await ensureStoragePermission()) {
      BetterStackLogger.error('Storage permission denied when saving session');
      throw Exception('Storage permission denied');
    }
    final sessions = await getAllSessions();
    final index = sessions.indexWhere((s) => s.id == session.id);
    
    if (index >= 0) {
      sessions[index] = session;
    } else {
      sessions.insert(0, session);
    }
    
    await _prefs.setString(_sessionsKey, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }
  
  Future<void> deleteSession(String id) async {
    if (!await ensureStoragePermission()) {
      BetterStackLogger.error('Storage permission denied when deleting session');
      throw Exception('Storage permission denied');
    }
    final sessions = await getAllSessions();
    sessions.removeWhere((s) => s.id == id);
    await _prefs.setString(_sessionsKey, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // Blocks
  // ══════════════════════════════════════════════════════════════════════════
  
  Future<List<SemanticBlock>> getBlocksForSession(String sessionId) async {
    final session = await getSession(sessionId);
    return session?.blocks ?? [];
  }
  
  Future<SemanticBlock?> getBlock(String blockId) async {
    final sessions = await getAllSessions();
    for (final session in sessions) {
      final block = session.blocks.cast<SemanticBlock?>().firstWhere(
        (b) => b?.id == blockId,
        orElse: () => null,
      );
      if (block != null) return block;
    }
    return null;
  }
  
  Future<void> saveBlock(SemanticBlock block) async {
    final sessions = await getAllSessions();
    for (var i = 0; i < sessions.length; i++) {
      final blockIndex = sessions[i].blocks.indexWhere((b) => b.id == block.id);
      if (blockIndex >= 0) {
        final updatedBlocks = [...sessions[i].blocks];
        updatedBlocks[blockIndex] = block;
        sessions[i] = sessions[i].copyWith(blocks: updatedBlocks);
        BetterStackLogger.debug('Block updated in session', data: {
          'sessionId': sessions[i].id,
        });
        break;
      }
    }
    await _prefs.setString(_sessionsKey, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }
  
  Future<void> deleteBlock(String blockId) async {
    BetterStackLogger.info('Deleting block', data: {
      'blockId': blockId,
    });
    
    final sessions = await getAllSessions();
    for (var i = 0; i < sessions.length; i++) {
      final updatedBlocks = sessions[i].blocks.where((b) => b.id != blockId).toList();
      if (updatedBlocks.length != sessions[i].blocks.length) {
        sessions[i] = sessions[i].copyWith(blocks: updatedBlocks);
        BetterStackLogger.debug('Block deleted from session', data: {
          'sessionId': sessions[i].id,
        });
        break;
      }
    }
    await _prefs.setString(_sessionsKey, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // Statistics
  // ══════════════════════════════════════════════════════════════════════════
  
  static const _statsKey = 'statistics';
  
  Future<UsageStatistics> getStatistics() async {
    final json = _prefs.getString(_statsKey);
    if (json == null) {
      BetterStackLogger.debug('No statistics found, returning empty');
      return UsageStatistics.empty();
    }
    
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return UsageStatistics.fromJson(map);
    } catch (e) {
      BetterStackLogger.error('Failed to parse statistics', data: {
        'error': e.toString(),
      });
      return UsageStatistics.empty();
    }
  }
  
  Future<void> saveStatistics(UsageStatistics statistics) async {
    await _prefs.setString(_statsKey, jsonEncode(statistics.toJson()));
  }
  
  Future<void> recordTokenUsage(TokenUsageEvent event) async {
    BetterStackLogger.debug('Recording token usage', data: {
      'tokens': event.totalTokens,
    });
    
    final stats = await getStatistics();
    final updated = stats.recordUsage(event);
    await saveStatistics(updated);
  }
}
