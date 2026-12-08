import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/llm/llm_manager.dart';
import '../data/audio/audio_recorder_service.dart';
import '../data/audio/audio_player_service.dart';
import '../data/services/note_sender.dart';
import '../data/services/semantic_segmenter_impl.dart';
import '../data/storage/local_storage_service.dart';
import '../data/services/azure_transcription_service.dart';
import '../domain/services/llm_service.dart';
import '../domain/services/audio_service.dart';
import '../domain/services/semantic_segmenter.dart';
import '../domain/services/transcription_service.dart';
import 'settings_provider.dart';

/// LLM Manager provider - singleton for the application lifetime
final llmManagerProvider = Provider<LLMManager>((ref) {
  final manager = LLMManagerImpl();
  ref.onDispose(() => manager.dispose());
  return manager;
});

/// Local storage service provider (overridden in main after init)
final localStorageProvider = Provider<LocalStorageService>((ref) {
  throw UnimplementedError('localStorageProvider must be overridden in main');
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

/// Transcription service provider (Azure OpenAI)
final transcriptionServiceProvider = Provider<TranscriptionService>((ref) {
  final settings = ref.watch(settingsProvider);
  return AzureTranscriptionService(
    apiKey: settings.azureApiKey,
    endpoint: settings.azureEndpoint,
    deploymentName: settings.azureDeploymentName,
    apiVersion: settings.azureApiVersion,
  );
});

/// Sends a transcription to Telegram and/or Campfire Notes
final noteSenderProvider = Provider<NoteSender>((ref) => NoteSender());

/// Semantic segmenter provider
final semanticSegmenterProvider = Provider<SemanticSegmenter>((ref) {
  return SemanticSegmenterImpl();
});
