import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../../domain/services/audio_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Implementation of AudioPlayerService using just_audio.
class AudioPlayerServiceImpl implements AudioPlayerService {
  final AudioPlayer _player = AudioPlayer();
  
  @override
  Duration get currentPosition => _player.position;
  
  @override
  Duration get totalDuration => _player.duration ?? Duration.zero;
  
  @override
  bool get isPlaying => _player.playing;
  
  @override
  Stream<Duration> get positionStream => _player.positionStream;
  
  @override
  Stream<bool> get playingStream => _player.playingStream;
  
  @override
  Future<Result<void, AudioError>> load(String filePath) async {
    try {
      await _player.setFilePath(filePath);
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  Future<Result<void, AudioError>> play() async {
    try {
      await _player.play();
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  Future<Result<void, AudioError>> pause() async {
    try {
      await _player.pause();
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  Future<Result<void, AudioError>> stop() async {
    try {
      await _player.stop();
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  Future<Result<void, AudioError>> seek(Duration position) async {
    try {
      await _player.seek(position);
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  Future<Result<void, AudioError>> setSpeed(double speed) async {
    try {
      await _player.setSpeed(speed);
      return const Success(null);
    } catch (e) {
      return Failure(AudioError.playbackFailed(details: e.toString()));
    }
  }
  
  @override
  void dispose() {
    _player.dispose();
  }
}
