import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../domain/entities/semantic_block.dart';
import '../../domain/entities/llm_entities.dart';
import '../../domain/entities/transcription_session.dart';
import '../../providers/session_providers.dart';
import '../../providers/block_providers.dart';
import '../widgets/semantic_block_card.dart';

/// Block editor screen for viewing and editing semantic blocks.
class BlockEditorScreen extends ConsumerStatefulWidget {
  const BlockEditorScreen({super.key});

  @override
  ConsumerState<BlockEditorScreen> createState() => _BlockEditorScreenState();
}

class _BlockEditorScreenState extends ConsumerState<BlockEditorScreen> {
  @override
  Widget build(BuildContext context) {
    final session = ref.watch(currentSessionProvider);
    final showRawText = ref.watch(showRawTextProvider);
    final processingState = ref.watch(blockProcessingProvider);
    final theme = Theme.of(context);

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Session')),
        body: const Center(child: Text('No session selected')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(session.title),
        actions: [
          IconButton(
            icon: Icon(showRawText ? Icons.visibility_off : Icons.visibility),
            onPressed: () {
              ref.read(showRawTextProvider.notifier).toggle();
            },
            tooltip: showRawText ? 'Show simplified' : 'Show raw',
          ),
          IconButton(
            icon: const Icon(Icons.auto_fix_high),
            onPressed: () => _simplifyAllBlocks(session.blocks),
            tooltip: 'Simplify all',
          ),
          PopupMenuButton<String>(
            onSelected: (action) => _handleMenuAction(action, session),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.share),
                  title: Text('Export'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(Icons.copy),
                  title: Text('Copy all'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'regenerate',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Regenerate all'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Processing indicator
          if (processingState.status == BlockProcessingStatus.processing)
            LinearProgressIndicator(
              value: processingState.progress,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryLight),
            ),

          // Session metadata
          _buildSessionHeader(session, theme),

          // Blocks list
          Expanded(
            child: session.blocks.isEmpty
                ? _buildEmptyState(theme)
                : _buildBlocksList(session.blocks, showRawText),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRewriteOptions(session.blocks),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Process'),
      ),
    );
  }

  Widget _buildSessionHeader(TranscriptionSession session, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.surfaceContainer,
      child: Row(
        children: [
          _StatChip(
            icon: Icons.timer_outlined,
            label: session.formattedDuration,
          ),
          const SizedBox(width: 16),
          _StatChip(
            icon: Icons.layers_outlined,
            label: '${session.blocks.length} blocks',
          ),
          const SizedBox(width: 16),
          _StatChip(
            icon: Icons.text_fields,
            label: '${session.totalWordCount} words',
          ),
          const Spacer(),
          if (session.totalTokensUsed > 0)
            _StatChip(
              icon: Icons.token,
              label: '${session.totalTokensUsed} tokens',
              color: AppColors.primaryLight,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.layers_outlined,
            size: 80,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No blocks yet',
            style: AppTypography.titleLarge.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Transcription will create semantic blocks',
            style: AppTypography.bodyMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlocksList(List<SemanticBlock> blocks, bool showRawText) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: blocks.length,
      itemBuilder: (context, index) {
        final block = blocks[index];
        final selectedBlock = ref.watch(selectedBlockProvider);

        return SemanticBlockCard(
          block: block,
          showRawText: showRawText,
          isSelected: selectedBlock?.id == block.id,
          index: index,
          onTap: () {
            ref.read(selectedBlockProvider.notifier).selectBlock(block);
          },
          onToggleRawText: () {
            ref.read(showRawTextProvider.notifier).toggle();
          },
          onAction: (action) => _handleBlockAction(action, block),
        );
      },
    );
  }

  void _handleBlockAction(String action, SemanticBlock block) {
    final processingNotifier = ref.read(blockProcessingProvider.notifier);
    final sessionNotifier = ref.read(currentSessionProvider.notifier);

    switch (action) {
      case 'simplify':
        processingNotifier.processBlock(block, RewriteMode.simplify);
        break;
      case 'compress':
        processingNotifier.processBlock(block, RewriteMode.compress);
        break;
      case 'expand':
        processingNotifier.processBlock(block, RewriteMode.expand);
        break;
      case 'structure':
        processingNotifier.processBlock(block, RewriteMode.structure);
        break;
      case 'undo':
        sessionNotifier.updateBlock(block.undo());
        break;
      case 'redo':
        sessionNotifier.updateBlock(block.redo());
        break;
    }
  }

  void _simplifyAllBlocks(List<SemanticBlock> blocks) {
    final processingNotifier = ref.read(blockProcessingProvider.notifier);
    for (final block in blocks) {
      if (!block.hasBeenProcessed) {
        processingNotifier.processBlock(block, RewriteMode.simplify);
      }
    }
  }

  void _showRewriteOptions(List<SemanticBlock> blocks) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rewrite All Blocks', style: AppTypography.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: RewriteMode.values
                  .map(
                    (mode) => ActionChip(
                      label: Text(mode.displayName),
                      onPressed: () {
                        Navigator.pop(context);
                        _processAllBlocks(blocks, mode);
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _processAllBlocks(List<SemanticBlock> blocks, RewriteMode mode) {
    final processingNotifier = ref.read(blockProcessingProvider.notifier);
    for (final block in blocks) {
      processingNotifier.processBlock(block, mode);
    }
  }

  void _handleMenuAction(String action, session) {
    switch (action) {
      case 'export':
        // Export session
        break;
      case 'copy':
        // Copy all text
        break;
      case 'regenerate':
        _simplifyAllBlocks(session.blocks);
        break;
    }
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _StatChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: effectiveColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.labelMedium.copyWith(color: effectiveColor),
        ),
      ],
    );
  }
}
