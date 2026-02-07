import '../entities/semantic_block.dart';
import '../../core/utils/result.dart';
import '../../core/utils/app_error.dart';

/// Repository interface for managing semantic blocks.
/// 
/// Blocks are the core unit of content and require careful
/// version management and efficient querying.
abstract class BlockRepository {
  /// Creates a new block for a session
  Future<Result<SemanticBlock, StorageError>> createBlock({
    required String sessionId,
    required String rawText,
    required int orderIndex,
    Duration? audioStartTime,
    Duration? audioEndTime,
    double? confidenceScore,
    String? languageCode,
  });
  
  /// Creates multiple blocks at once
  Future<Result<List<SemanticBlock>, StorageError>> createBlocks(
    List<SemanticBlock> blocks,
  );
  
  /// Gets a block by ID
  Future<Result<SemanticBlock, StorageError>> getBlock(String id);
  
  /// Gets all blocks for a session
  Future<Result<List<SemanticBlock>, StorageError>> getBlocksForSession(
    String sessionId,
  );
  
  /// Updates a block (including adding new versions)
  Future<Result<SemanticBlock, StorageError>> updateBlock(SemanticBlock block);
  
  /// Updates multiple blocks
  Future<Result<List<SemanticBlock>, StorageError>> updateBlocks(
    List<SemanticBlock> blocks,
  );
  
  /// Deletes a block
  Future<Result<void, StorageError>> deleteBlock(String id);
  
  /// Deletes all blocks for a session
  Future<Result<void, StorageError>> deleteBlocksForSession(String sessionId);
  
  /// Merges multiple blocks into one
  Future<Result<SemanticBlock, StorageError>> mergeBlocks(
    List<String> blockIds,
    String mergedText,
  );
  
  /// Splits a block into multiple blocks
  Future<Result<List<SemanticBlock>, StorageError>> splitBlock(
    String blockId,
    List<String> splitTexts,
  );
  
  /// Reorders blocks within a session
  Future<Result<void, StorageError>> reorderBlocks(
    String sessionId,
    List<String> orderedBlockIds,
  );
  
  /// Gets the total token usage across all blocks
  Future<Result<int, StorageError>> getTotalTokenUsage({
    String? sessionId,
    DateTime? startDate,
    DateTime? endDate,
  });
  
  /// Watches blocks for a session
  Stream<List<SemanticBlock>> watchBlocksForSession(String sessionId);
  
  /// Watches a specific block
  Stream<SemanticBlock?> watchBlock(String id);
}
