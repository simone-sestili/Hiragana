import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../domain/entities/semantic_block.dart';
import '../animations/animations.dart';

/// A card widget representing a semantic block.
/// 
/// Features:
/// - Toggle between raw and simplified text
/// - Block actions menu
/// - Version indicator
/// - Processing state
class SemanticBlockCard extends StatefulWidget {
  final SemanticBlock block;
  final bool showRawText;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onToggleRawText;
  final Function(String action)? onAction;
  final int index;
  
  const SemanticBlockCard({
    super.key,
    required this.block,
    this.showRawText = false,
    this.isSelected = false,
    this.onTap,
    this.onToggleRawText,
    this.onAction,
    required this.index,
  });
  
  @override
  State<SemanticBlockCard> createState() => _SemanticBlockCardState();
}

class _SemanticBlockCardState extends State<SemanticBlockCard> {
  bool _isExpanded = false;
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return StaggeredFadeIn(
      index: widget.index,
      child: ScaleTapAnimation(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? AppColors.primaryContainer
                : theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isSelected
                  ? AppColors.primaryLight
                  : Colors.transparent,
              width: 2,
            ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primaryLight.withValues(alpha: 0.2),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(theme),
              
              // Content
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: AnimatedCrossFade(
                  firstChild: Text(
                    widget.block.currentText,
                    style: AppTypography.blockContent.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  secondChild: Text(
                    widget.block.rawText,
                    style: AppTypography.blockContent.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  crossFadeState: widget.showRawText
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
              ),
              
              // Processing indicator
              if (widget.block.status == BlockStatus.processing)
                LinearProgressIndicator(
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(AppColors.primaryLight),
                ),
              
              // Expanded actions
              if (_isExpanded) _buildActions(theme),
              
              // Footer
              _buildFooter(theme),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          // Status indicator
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getStatusColor(),
            ),
          ),
          const SizedBox(width: 8),
          
          // Block type badge
          if (widget.block.hasBeenProcessed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.blockSimplified.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                widget.block.activeVersion.type.displayName,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.blockSimplified,
                ),
              ),
            ),
          
          const Spacer(),
          
          // Raw/simplified toggle
          IconButton(
            icon: Icon(
              widget.showRawText ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            onPressed: widget.onToggleRawText,
            tooltip: widget.showRawText ? 'Show simplified' : 'Show raw',
            color: theme.colorScheme.onSurfaceVariant,
          ),
          
          // More actions
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20),
            onPressed: () => setState(() => _isExpanded = !_isExpanded),
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
  
  Widget _buildActions(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _ActionChip(
            icon: Icons.auto_fix_high,
            label: 'Simplify',
            onTap: () => widget.onAction?.call('simplify'),
          ),
          _ActionChip(
            icon: Icons.compress,
            label: 'Compress',
            onTap: () => widget.onAction?.call('compress'),
          ),
          _ActionChip(
            icon: Icons.expand,
            label: 'Expand',
            onTap: () => widget.onAction?.call('expand'),
          ),
          _ActionChip(
            icon: Icons.format_list_bulleted,
            label: 'Structure',
            onTap: () => widget.onAction?.call('structure'),
          ),
          if (widget.block.canUndo)
            _ActionChip(
              icon: Icons.undo,
              label: 'Undo',
              onTap: () => widget.onAction?.call('undo'),
            ),
          if (widget.block.canRedo)
            _ActionChip(
              icon: Icons.redo,
              label: 'Redo',
              onTap: () => widget.onAction?.call('redo'),
            ),
        ],
      ),
    );
  }
  
  Widget _buildFooter(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          // Word count
          Text(
            '${widget.block.wordCount} words',
            style: AppTypography.labelSmall.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Version count
          if (widget.block.versions.length > 1)
            Text(
              'v${widget.block.activeVersionIndex + 1}/${widget.block.versions.length}',
              style: AppTypography.labelSmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          
          const Spacer(),
          
          // Token usage
          if (widget.block.totalTokensUsed > 0)
            Row(
              children: [
                Icon(
                  Icons.token,
                  size: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '${widget.block.totalTokensUsed}',
                  style: AppTypography.labelSmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
  
  Color _getStatusColor() {
    return switch (widget.block.status) {
      BlockStatus.raw => AppColors.blockRaw,
      BlockStatus.processing => AppColors.blockProcessing,
      BlockStatus.processed => AppColors.blockSimplified,
      BlockStatus.failed => AppColors.error,
    };
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  
  const _ActionChip({
    required this.icon,
    required this.label,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onPressed: () {
        HapticFeedback.lightImpact();
        onTap?.call();
      },
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      labelStyle: AppTypography.labelSmall,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
