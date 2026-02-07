import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/entities/semantic_block.dart';
import '../domain/entities/llm_entities.dart';
import 'service_providers.dart';
import 'settings_provider.dart';
import 'session_providers.dart';

/// Block processing state
enum BlockProcessingStatus {
  idle,
  processing,
  success,
  error,
}

/// State for a block being processed
class BlockProcessingState {
  final String? blockId;
  final BlockProcessingStatus status;
  final String? errorMessage;
  final double progress;
  
  const BlockProcessingState({
    this.blockId,
    this.status = BlockProcessingStatus.idle,
    this.errorMessage,
    this.progress = 0,
  });
  
  BlockProcessingState copyWith({
    String? blockId,
    BlockProcessingStatus? status,
    String? errorMessage,
    double? progress,
  }) {
    return BlockProcessingState(
      blockId: blockId ?? this.blockId,
      status: status ?? this.status,
      errorMessage: errorMessage,
      progress: progress ?? this.progress,
    );
  }
}

/// Block processing notifier
class BlockProcessingNotifier extends Notifier<BlockProcessingState> {
  @override
  BlockProcessingState build() => const BlockProcessingState();
  
  /// Process a block with the selected rewrite mode
  Future<SemanticBlock?> processBlock(
    SemanticBlock block,
    RewriteMode mode,
  ) async {
    state = BlockProcessingState(
      blockId: block.id,
      status: BlockProcessingStatus.processing,
      progress: 0,
    );
    
    try {
      final llmManager = ref.read(llmManagerProvider);
      final settings = ref.read(settingsProvider);
      
      // Get strength from settings (already a SimplificationStrength)
      final strength = settings.simplificationStrength;
      
      // Create request
      final request = LLMRequest(
        text: block.currentText,
        mode: mode,
        strength: strength,
        provider: llmManager.currentProvider,
        model: llmManager.currentService.availableModels.first,
      );
      
      state = state.copyWith(progress: 0.3);
      
      // Process with LLM
      final result = await llmManager.processText(request);
      
      state = state.copyWith(progress: 0.8);
      
      return result.fold(
        onSuccess: (response) {
          // Create new version
          final newVersion = BlockVersion(
            id: const Uuid().v4(),
            text: response.processedText,
            createdAt: DateTime.now(),
            type: _getVersionType(mode),
            rewriteMode: mode.name,
            provider: response.provider.key,
            model: response.model.modelId,
            inputTokens: response.inputTokens,
            outputTokens: response.outputTokens,
            processingTimeMs: response.processingTime.inMilliseconds,
          );
          
          // Add version to block
          final updatedBlock = block.addVersion(newVersion).copyWith(
            status: BlockStatus.processed,
          );
          
          state = const BlockProcessingState(
            status: BlockProcessingStatus.success,
            progress: 1.0,
          );
          
          // Update the current session
          ref.read(currentSessionProvider.notifier).updateBlock(updatedBlock);
          
          return updatedBlock;
        },
        onFailure: (error) {
          state = BlockProcessingState(
            blockId: block.id,
            status: BlockProcessingStatus.error,
            errorMessage: error.message,
          );
          return null;
        },
      );
    } catch (e) {
      state = BlockProcessingState(
        blockId: block.id,
        status: BlockProcessingStatus.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }
  
  BlockVersionType _getVersionType(RewriteMode mode) {
    return switch (mode) {
      RewriteMode.simplify => BlockVersionType.simplified,
      RewriteMode.clarify => BlockVersionType.clarified,
      RewriteMode.compress => BlockVersionType.compressed,
      RewriteMode.expand => BlockVersionType.expanded,
      RewriteMode.rephrase => BlockVersionType.rephrased,
      RewriteMode.structure => BlockVersionType.structured,
      RewriteMode.executive => BlockVersionType.executive,
      RewriteMode.notes => BlockVersionType.notes,
    };
  }
  
  void reset() {
    state = const BlockProcessingState();
  }
}

/// Block processing provider
final blockProcessingProvider = NotifierProvider<BlockProcessingNotifier, BlockProcessingState>(BlockProcessingNotifier.new);

/// Notifier for selected block
class SelectedBlockNotifier extends Notifier<SemanticBlock?> {
  @override
  SemanticBlock? build() => null;
  
  void selectBlock(SemanticBlock? block) {
    state = block;
  }
  
  void clear() {
    state = null;
  }
}

/// Currently selected block for editing
final selectedBlockProvider = NotifierProvider<SelectedBlockNotifier, SemanticBlock?>(SelectedBlockNotifier.new);

/// Notifier for raw text visibility
class ShowRawTextNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.watch(settingsProvider).showRawTextByDefault;
  }
  
  void toggle() {
    state = !state;
  }
  
  void set(bool value) {
    state = value;
  }
}

/// Show raw text toggle for block editor
final showRawTextProvider = NotifierProvider<ShowRawTextNotifier, bool>(ShowRawTextNotifier.new);
