import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/audio_recording.dart';
import '../../domain/services/audio_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';
import '../../core/logging/betterstack_logger.dart';

/// Implementation of AudioRecorderService using the record package.
class AudioRecorderServiceImpl implements AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  final _stateController = StreamController<LiveRecordingState>.broadcast();
  final _amplitudeController = StreamController<double>.broadcast();

  LiveRecordingState _currentState = const LiveRecordingState(
    state: RecordingState.idle,
    hasPermission: false,
  );

  Timer? _durationTimer;
  Timer? _amplitudeTimer;
  String? _currentRecordingPath;
  DateTime? _recordingStartTime;
  DateTime? _pauseStartTime;
  Duration _pausedDuration = Duration.zero;

  @override
  LiveRecordingState get currentState => _currentState;

  @override
  Stream<LiveRecordingState> get stateStream => _stateController.stream;

  @override
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  @override
  Duration get currentDuration => _currentState.currentDuration;

  @override
  bool get isRecording => _currentState.isRecording;

  @override
  bool get isPaused => _currentState.isPaused;

  void _updateState(LiveRecordingState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }

  @override
  Future<Result<bool, AudioError>> requestPermission() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      _updateState(_currentState.copyWith(hasPermission: hasPermission));
      return Success(hasPermission);
    } catch (e) {
      return Failure(AudioError.permissionDenied());
    }
  }

  @override
  Future<Result<void, AudioError>> startRecording({
    String? outputPath,
    int? sampleRate,
    int? bitRate,
  }) async {
    try {
      // Check permission first
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        return Failure(AudioError.permissionDenied());
      }

      // Generate output path if not provided
      if (outputPath == null) {
        final directory = await getApplicationDocumentsDirectory();
        final recordingsDir = Directory('${directory.path}/recordings');
        if (!await recordingsDir.exists()) {
          await recordingsDir.create(recursive: true);
          BetterStackLogger.debug('Created recordings directory');
        }
        final id = const Uuid().v4();
        outputPath = '${recordingsDir.path}/$id.m4a';
      }

      _currentRecordingPath = outputPath;
      _recordingStartTime = DateTime.now();
      _pausedDuration = Duration.zero;

      // Configure and start recording
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 44100,
          bitRate: 128000,
          numChannels: 1,
        ),
        path: outputPath,
      );

      _updateState(
        _currentState.copyWith(
          state: RecordingState.recording,
          hasPermission: true,
          currentDuration: Duration.zero,
          currentAmplitude: 0,
          recentAmplitudes: [],
        ),
      );

      // Start duration timer
      _durationTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (_currentState.isRecording && _recordingStartTime != null) {
          final elapsed =
              DateTime.now().difference(_recordingStartTime!) - _pausedDuration;
          _updateState(_currentState.copyWith(currentDuration: elapsed));
        }
      });

      // Start amplitude monitoring
      _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 50), (
        _,
      ) async {
        if (_currentState.isRecording) {
          try {
            final amplitude = await _recorder.getAmplitude();
            final normalized = _normalizeAmplitude(amplitude.current);

            final recentAmplitudes = [
              ..._currentState.recentAmplitudes,
              normalized,
            ];
            if (recentAmplitudes.length > 50) {
              recentAmplitudes.removeAt(0);
            }

            _updateState(
              _currentState.copyWith(
                currentAmplitude: normalized,
                recentAmplitudes: recentAmplitudes,
              ),
            );
            _amplitudeController.add(normalized);
          } catch (_) {}
        }
      });

      return const Success(null);
    } catch (e) {
      return Failure(AudioError.recordingFailed(details: e.toString()));
    }
  }

  double _normalizeAmplitude(double amplitude) {
    // Amplitude comes as negative dB, normalize to 0-1
    // -160 dB = silence, 0 dB = max
    if (amplitude.isInfinite || amplitude.isNaN) return 0;
    final normalized = (amplitude + 60) / 60;
    return normalized.clamp(0.0, 1.0);
  }

  @override
  Future<Result<void, AudioError>> pauseRecording() async {
    try {
      if (!_currentState.isRecording) {
        return const Failure(
          AudioError(
            message: 'No recording in progress',
            code: 'NOT_RECORDING',
          ),
        );
      }

      await _recorder.pause();
      _pauseStartTime = DateTime.now();

      _updateState(_currentState.copyWith(state: RecordingState.paused));

      return const Success(null);
    } catch (e) {
      return Failure(AudioError.recordingFailed(details: e.toString()));
    }
  }

  @override
  Future<Result<void, AudioError>> resumeRecording() async {
    try {
      if (!_currentState.isPaused) {
        return const Failure(
          AudioError(message: 'Recording is not paused', code: 'NOT_PAUSED'),
        );
      }

      await _recorder.resume();
      if (_pauseStartTime != null) {
        _pausedDuration += DateTime.now().difference(_pauseStartTime!);
        _pauseStartTime = null;
      }

      _updateState(_currentState.copyWith(state: RecordingState.recording));

      return const Success(null);
    } catch (e) {
      return Failure(AudioError.recordingFailed(details: e.toString()));
    }
  }

  @override
  Future<Result<AudioRecording, AudioError>> stopRecording() async {
    try {
      _durationTimer?.cancel();
      _amplitudeTimer?.cancel();

      final path = await _recorder.stop();

      if (path == null || _currentRecordingPath == null) {
        return const Failure(
          AudioError(message: 'No recording file found', code: 'NO_FILE'),
        );
      }

      final file = File(_currentRecordingPath!);
      final fileSize = await file.length();

      final recording = AudioRecording(
        id: const Uuid().v4(),
        filePath: _currentRecordingPath!,
        duration: _currentState.currentDuration,
        fileSizeBytes: fileSize,
        sampleRate: 44100,
        channels: 1,
        bitDepth: 16,
        format: 'm4a',
        createdAt: DateTime.now(),
        waveformData: _currentState.recentAmplitudes,
      );

      _updateState(
        const LiveRecordingState(
          state: RecordingState.idle,
          hasPermission: true,
        ),
      );

      _currentRecordingPath = null;
      _recordingStartTime = null;
      _pauseStartTime = null;
      _pausedDuration = Duration.zero;

      return Success(recording);
    } catch (e) {
      return Failure(AudioError.recordingFailed(details: e.toString()));
    }
  }

  @override
  Future<Result<void, AudioError>> cancelRecording() async {
    try {
      _durationTimer?.cancel();
      _amplitudeTimer?.cancel();

      await _recorder.stop();

      // Delete the file if it exists
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }

      _updateState(
        const LiveRecordingState(
          state: RecordingState.idle,
          hasPermission: true,
        ),
      );

      _currentRecordingPath = null;
      _recordingStartTime = null;
      _pauseStartTime = null;
      _pausedDuration = Duration.zero;

      return const Success(null);
    } catch (e) {
      return Failure(AudioError.recordingFailed(details: e.toString()));
    }
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _amplitudeTimer?.cancel();
    _stateController.close();
    _amplitudeController.close();
    _recorder.dispose();
  }
}
