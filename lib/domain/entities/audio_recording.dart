import 'package:equatable/equatable.dart';

/// Recording state for the audio recorder
enum RecordingState {
  /// Idle, ready to record
  idle,
  
  /// Currently recording
  recording,
  
  /// Recording paused
  paused,
  
  /// Processing/saving recording
  processing,
}

/// Represents an audio recording with its metadata.
class AudioRecording extends Equatable {
  /// Unique identifier
  final String id;
  
  /// File path where recording is stored
  final String filePath;
  
  /// Duration of the recording
  final Duration duration;
  
  /// File size in bytes
  final int fileSizeBytes;
  
  /// Sample rate (Hz)
  final int sampleRate;
  
  /// Number of channels (1 = mono, 2 = stereo)
  final int channels;
  
  /// Bit depth
  final int bitDepth;
  
  /// Audio format/codec
  final String format;
  
  /// When recording was created
  final DateTime createdAt;
  
  /// Waveform amplitude data for visualization
  final List<double>? waveformData;
  
  const AudioRecording({
    required this.id,
    required this.filePath,
    required this.duration,
    required this.fileSizeBytes,
    required this.sampleRate,
    required this.channels,
    required this.bitDepth,
    required this.format,
    required this.createdAt,
    this.waveformData,
  });
  
  /// File size formatted as KB/MB
  String get formattedFileSize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    } else if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }
  
  /// Duration formatted as MM:SS
  String get formattedDuration {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  @override
  List<Object?> get props => [
    id, filePath, duration, fileSizeBytes, sampleRate,
    channels, bitDepth, format, createdAt, waveformData,
  ];
}

/// Live recording state during an active recording session
class LiveRecordingState extends Equatable {
  /// Current recording state
  final RecordingState state;
  
  /// Current duration of recording
  final Duration currentDuration;
  
  /// Current audio amplitude (0-1) for visualization
  final double currentAmplitude;
  
  /// Recent amplitude samples for waveform
  final List<double> recentAmplitudes;
  
  /// Whether microphone permission is granted
  final bool hasPermission;
  
  /// Error message if recording failed
  final String? errorMessage;
  
  const LiveRecordingState({
    required this.state,
    this.currentDuration = Duration.zero,
    this.currentAmplitude = 0.0,
    this.recentAmplitudes = const [],
    this.hasPermission = false,
    this.errorMessage,
  });
  
  /// Whether currently recording
  bool get isRecording => state == RecordingState.recording;
  
  /// Whether paused
  bool get isPaused => state == RecordingState.paused;
  
  /// Whether idle
  bool get isIdle => state == RecordingState.idle;
  
  /// Formatted current duration
  String get formattedDuration {
    final minutes = currentDuration.inMinutes;
    final seconds = currentDuration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  LiveRecordingState copyWith({
    RecordingState? state,
    Duration? currentDuration,
    double? currentAmplitude,
    List<double>? recentAmplitudes,
    bool? hasPermission,
    String? errorMessage,
  }) {
    return LiveRecordingState(
      state: state ?? this.state,
      currentDuration: currentDuration ?? this.currentDuration,
      currentAmplitude: currentAmplitude ?? this.currentAmplitude,
      recentAmplitudes: recentAmplitudes ?? this.recentAmplitudes,
      hasPermission: hasPermission ?? this.hasPermission,
      errorMessage: errorMessage,
    );
  }
  
  @override
  List<Object?> get props => [
    state, currentDuration, currentAmplitude, 
    recentAmplitudes, hasPermission, errorMessage,
  ];
}
