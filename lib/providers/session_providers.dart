import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../domain/entities/audio_recording.dart';
import '../domain/entities/semantic_block.dart';
import '../domain/entities/transcription_session.dart';
import '../data/storage/local_storage_service.dart';
import 'service_providers.dart';
import 'settings_provider.dart';

/// Recording state for the home screen
class RecordingNotifier extends Notifier<LiveRecordingState> {
  @override
    LiveRecordingState build() {
      _init();
      return const LiveRecordingState(
        state: RecordingState.idle,
        hasPermission: false,
      );
    }
  
  void _init() {
    final recorder = ref.read(audioRecorderProvider);
    recorder.stateStream.listen((newState) {
      // Don't override processing state from the recorder
      if (state.state != RecordingState.processing) {
        state = newState;
      }
    });
  }
  
  Future<bool> requestPermission() async {
    final recorder = ref.read(audioRecorderProvider);
    final result = await recorder.requestPermission();
    return result.fold(
      onSuccess: (granted) => granted,
      onFailure: (_) => false,
    );
  }
  
  Future<void> startRecording() async {
    final recorder = ref.read(audioRecorderProvider);
    final settings = ref.read(settingsProvider);
    
    // Generate output path with datetime format
    String outputPath;
    if (settings.storagePath != null && settings.storagePath!.isNotEmpty) {
      // Use configured storage path
      final recordingsDir = Directory('${settings.storagePath}/recordings');
      if (!await recordingsDir.exists()) {
        await recordingsDir.create(recursive: true);
      }
      final timestamp = DateTime.now();
      final filename = '${timestamp.year}${timestamp.month.toString().padLeft(2, '0')}${timestamp.day.toString().padLeft(2, '0')}_${timestamp.hour.toString().padLeft(2, '0')}${timestamp.minute.toString().padLeft(2, '0')}${timestamp.second.toString().padLeft(2, '0')}.m4a';
      outputPath = '${recordingsDir.path}/$filename';
    } else {
      // Use default path
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      
      if (directory == null) {
        // Fallback - let the recorder use its default
        await recorder.startRecording();
        return;
      }
      
      // Create default path
      String basePath;
      if (Platform.isAndroid) {
        final pathSegments = directory.path.split('/');
        final storageIndex = pathSegments.indexWhere((s) => s == 'storage');
        if (storageIndex != -1 && pathSegments.length > storageIndex + 2) {
          final baseDir = pathSegments.sublist(0, storageIndex + 3).join('/');
          basePath = '$baseDir/Recordings/Hiragana';
        } else {
          basePath = '${directory.path}/Recordings/Hiragana';
        }
      } else {
        basePath = '${directory.path}/Recordings/Hiragana';
      }
      
      final recordingsDir = Directory('$basePath/recordings');
      if (!await recordingsDir.exists()) {
        await recordingsDir.create(recursive: true);
      }
      
      final timestamp = DateTime.now();
      final filename = '${timestamp.year}${timestamp.month.toString().padLeft(2, '0')}${timestamp.day.toString().padLeft(2, '0')}_${timestamp.hour.toString().padLeft(2, '0')}${timestamp.minute.toString().padLeft(2, '0')}${timestamp.second.toString().padLeft(2, '0')}.m4a';
      outputPath = '${recordingsDir.path}/$filename';
    }
    
    await recorder.startRecording(outputPath: outputPath);
  }
  
  Future<void> pauseRecording() async {
    final recorder = ref.read(audioRecorderProvider);
    await recorder.pauseRecording();
  }
  
  Future<void> resumeRecording() async {
    final recorder = ref.read(audioRecorderProvider);
    await recorder.resumeRecording();
  }
  
  Future<AudioRecording?> stopRecording() async {
    final recorder = ref.read(audioRecorderProvider);
    final result = await recorder.stopRecording();
    return result.valueOrNull;
  }
  
  Future<void> cancelRecording() async {
    final recorder = ref.read(audioRecorderProvider);
    await recorder.cancelRecording();
  }

  /// Set recording state to processing
  void setProcessing() {
    state = state.copyWith(state: RecordingState.processing);
  }

  /// Set recording state back to idle
  void resetToIdle() {
    state = state.copyWith(
      state: RecordingState.idle,
      currentDuration: Duration.zero,
      currentAmplitude: 0.0,
      recentAmplitudes: [],
    );
  }
}

/// Recording state provider
final recordingProvider = NotifierProvider<RecordingNotifier, LiveRecordingState>(RecordingNotifier.new);

/// Current session being edited/viewed
class CurrentSessionNotifier extends Notifier<TranscriptionSession?> {
  @override
  TranscriptionSession? build() => null;
  
  void setSession(TranscriptionSession? session) {
    state = session;
  }
  
  void updateSession(TranscriptionSession session) {
    if (state?.id == session.id) {
      state = session;
    }
  }
  
  void updateBlock(SemanticBlock block) {
    if (state != null) {
      state = state!.updateBlock(block);
    }
  }
  
  void clearSession() {
    state = null;
  }
  
  /// Creates a new session from a recording
  TranscriptionSession createSessionFromRecording(
    AudioRecording recording, {
    String? rawTranscription,
    List<SemanticBlock>? blocks,
  }) {
    final now = DateTime.now();
    final session = TranscriptionSession(
      id: const Uuid().v4(),
      title: _generateTitle(now),
      status: SessionStatus.recording,
      audioFilePath: recording.filePath,
      rawTranscription: rawTranscription,
      blocks: blocks ?? [],
      recordingDuration: recording.duration,
      createdAt: now,
      updatedAt: now,
    );
    state = session;
    return session;
  }
  
  String _generateTitle(DateTime date) {
    final hour = date.hour;
    final timeOfDay = hour < 12 ? 'Morning' : hour < 17 ? 'Afternoon' : 'Evening';
    return '$timeOfDay Thought - ${date.month}/${date.day}';
  }
}

/// Current session provider
final currentSessionProvider = NotifierProvider<CurrentSessionNotifier, TranscriptionSession?>(CurrentSessionNotifier.new);

/// Sessions list state
class SessionsListNotifier extends Notifier<List<TranscriptionSession>> {
  SessionsListNotifier([this._initialSessions, this._storageOverride]);

  final List<TranscriptionSession>? _initialSessions;
  final LocalStorageService? _storageOverride;
  late final LocalStorageService _storage;

  @override
  List<TranscriptionSession> build() {
    _storage = _storageOverride ?? ref.read(localStorageProvider);
    return _initialSessions ?? [];
  }
  
  void setSessions(List<TranscriptionSession> sessions) {
    state = sessions;
  }
  
  void addSession(TranscriptionSession session) {
    state = [session, ...state];
    _storage.saveSession(session);
  }
  
  void updateSession(TranscriptionSession session) {
    state = state.map((s) => s.id == session.id ? session : s).toList();
    _storage.saveSession(session);
  }
  
  void removeSession(String id) {
    state = state.where((s) => s.id != id).toList();
    _storage.deleteSession(id);
  }
  
  void removeSessions(List<String> ids) {
    state = state.where((s) => !ids.contains(s.id)).toList();
    for (final id in ids) {
      _storage.deleteSession(id);
    }
  }
  
  void toggleFavorite(String id) {
    state = state.map((s) {
      if (s.id == id) {
        final updated = s.copyWith(isFavorite: !s.isFavorite);
        _storage.saveSession(updated);
        return updated;
      }
      return s;
    }).toList();
  }
}

/// Sessions list provider
final sessionsListProvider = NotifierProvider<SessionsListNotifier, List<TranscriptionSession>>(SessionsListNotifier.new);

/// Recent sessions (last 5)
final recentSessionsProvider = Provider<List<TranscriptionSession>>((ref) {
  final sessions = ref.watch(sessionsListProvider);
  return sessions.take(5).toList();
});

/// Favorite sessions
final favoriteSessionsProvider = Provider<List<TranscriptionSession>>((ref) {
  final sessions = ref.watch(sessionsListProvider);
  return sessions.where((s) => s.isFavorite).toList();
});
