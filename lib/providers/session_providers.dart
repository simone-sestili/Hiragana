import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/entities/audio_recording.dart';
import '../domain/entities/semantic_block.dart';
import '../domain/entities/transcription_session.dart';
import 'service_providers.dart';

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
      state = newState;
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
    await recorder.startRecording();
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
  @override
  List<TranscriptionSession> build() => [];
  
  void setSessions(List<TranscriptionSession> sessions) {
    state = sessions;
  }
  
  void addSession(TranscriptionSession session) {
    state = [session, ...state];
  }
  
  void updateSession(TranscriptionSession session) {
    state = state.map((s) => s.id == session.id ? session : s).toList();
  }
  
  void removeSession(String id) {
    state = state.where((s) => s.id != id).toList();
  }
  
  void removeSessions(List<String> ids) {
    state = state.where((s) => !ids.contains(s.id)).toList();
  }
  
  void toggleFavorite(String id) {
    state = state.map((s) {
      if (s.id == id) {
        return s.copyWith(isFavorite: !s.isFavorite);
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
