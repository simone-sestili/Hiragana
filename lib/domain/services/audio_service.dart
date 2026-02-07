import '../entities/audio_recording.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Abstract service interface for audio recording.
/// 
/// Handles microphone access, recording, and audio file management.
abstract class AudioRecorderService {
  /// Current recording state
  LiveRecordingState get currentState;
  
  /// Stream of recording state updates
  Stream<LiveRecordingState> get stateStream;
  
  /// Stream of amplitude updates during recording
  Stream<double> get amplitudeStream;
  
  /// Checks and requests microphone permission
  Future<Result<bool, AudioError>> requestPermission();
  
  /// Starts a new recording
  Future<Result<void, AudioError>> startRecording({
    String? outputPath,
    int? sampleRate,
    int? bitRate,
  });
  
  /// Pauses the current recording
  Future<Result<void, AudioError>> pauseRecording();
  
  /// Resumes a paused recording
  Future<Result<void, AudioError>> resumeRecording();
  
  /// Stops recording and returns the audio file info
  Future<Result<AudioRecording, AudioError>> stopRecording();
  
  /// Cancels the current recording without saving
  Future<Result<void, AudioError>> cancelRecording();
  
  /// Gets the current recording duration
  Duration get currentDuration;
  
  /// Whether recording is currently in progress
  bool get isRecording;
  
  /// Whether recording is paused
  bool get isPaused;
  
  /// Disposes of resources
  void dispose();
}

/// Abstract service interface for audio playback.
abstract class AudioPlayerService {
  /// Current playback position
  Duration get currentPosition;
  
  /// Total duration of loaded audio
  Duration get totalDuration;
  
  /// Whether audio is currently playing
  bool get isPlaying;
  
  /// Stream of playback position updates
  Stream<Duration> get positionStream;
  
  /// Stream of playback state updates
  Stream<bool> get playingStream;
  
  /// Loads an audio file for playback
  Future<Result<void, AudioError>> load(String filePath);
  
  /// Starts or resumes playback
  Future<Result<void, AudioError>> play();
  
  /// Pauses playback
  Future<Result<void, AudioError>> pause();
  
  /// Stops playback
  Future<Result<void, AudioError>> stop();
  
  /// Seeks to a specific position
  Future<Result<void, AudioError>> seek(Duration position);
  
  /// Sets playback speed
  Future<Result<void, AudioError>> setSpeed(double speed);
  
  /// Disposes of resources
  void dispose();
}
