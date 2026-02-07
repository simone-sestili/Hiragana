import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/llm/llm_manager.dart';
import '../data/audio/audio_recorder_service.dart';
import '../data/audio/audio_player_service.dart';
import '../data/services/semantic_segmenter_impl.dart';
import '../domain/services/llm_service.dart';
import '../domain/services/audio_service.dart';
import '../domain/services/semantic_segmenter.dart';

/// LLM Manager provider - singleton for the application lifetime
final llmManagerProvider = Provider<LLMManager>((ref) {
  final manager = LLMManagerImpl();
  ref.onDispose(() => manager.dispose());
  return manager;
});

/// Audio recorder service provider
final audioRecorderProvider = Provider<AudioRecorderService>((ref) {
  final recorder = AudioRecorderServiceImpl();
  ref.onDispose(() => recorder.dispose());
  return recorder;
});

/// Audio player service provider
final audioPlayerProvider = Provider<AudioPlayerService>((ref) {
  final player = AudioPlayerServiceImpl();
  ref.onDispose(() => player.dispose());
  return player;
});

/// Semantic segmenter provider
final semanticSegmenterProvider = Provider<SemanticSegmenter>((ref) {
  return SemanticSegmenterImpl();
});
