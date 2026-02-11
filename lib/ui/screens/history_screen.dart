import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../providers/session_providers.dart';
import '../widgets/session_history_card.dart';
import '../widgets/undo_toast.dart';
import '../../domain/entities/transcription_session.dart';

/// History screen showing all transcription sessions.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  TranscriptionSession? _pendingDeleteSession;
  Timer? _deleteTimer;
  
  @override
  void dispose() {
    _deleteTimer?.cancel();
    // If there's a pending deletion when disposing, delete it immediately
    if (_pendingDeleteSession != null) {
      _performActualDeletion(_pendingDeleteSession!);
    }
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(sessionsListProvider);
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Show search
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // Show filters
            },
          ),
        ],
      ),
      body: sessions.isEmpty
          ? _buildEmptyState(theme)
          : _buildSessionsList(sessions, ref),
    );
  }
  
  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_rounded,
            size: 80,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No sessions yet',
            style: AppTypography.titleLarge.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start recording to create your first session',
            style: AppTypography.bodyMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSessionsList(List sessions, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return SessionHistoryCard(
          session: session,
          onTap: () => _showTranscriptionDialog(context, session),
          onLongPress: () => _showOptionsBottomSheet(context, session),
          onDelete: () => _deleteSession(session),
          onFavorite: () {
            ref.read(sessionsListProvider.notifier).toggleFavorite(session.id);
          },
        );
      },
    );
  }
  
  void _showTranscriptionDialog(BuildContext context, TranscriptionSession session) {
    final transcription = session.rawTranscription;
    
    if (transcription == null || transcription.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transcription available'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Dialog(
          insetPadding: EdgeInsets.all(24),
          backgroundColor: Theme.of(context).colorScheme.surface,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 700),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.title,
                              style: AppTypography.titleLarge.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${transcription.length} characters',
                              style: AppTypography.bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Transcription content
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        transcription,
                        style: AppTypography.bodyLarge.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Copy button
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        _copyTranscription(session);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Transcription'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppColors.primaryLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }
  
  void _copyTranscription(TranscriptionSession session) {
    final transcription = session.rawTranscription;
    
    if (transcription == null || transcription.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transcription available'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    Clipboard.setData(ClipboardData(text: transcription));
    HapticFeedback.mediumImpact();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transcription copied to clipboard'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _showOptionsBottomSheet(BuildContext context, TranscriptionSession session) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.edit, color: AppColors.info),
                title: const Text('Rename'),
                onTap: () {
                  Navigator.pop(context);
                  _showRenameDialog(context, session);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy, color: AppColors.primaryLight),
                title: const Text('Copy Transcription'),
                onTap: () {
                  Navigator.pop(context);
                  _copyTranscription(session);
                },
              ),
              ListTile(
                leading: Icon(
                  session.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: AppColors.primaryLight,
                ),
                title: Text(session.isFavorite ? 'Remove from Favorites' : 'Add to Favorites'),
                onTap: () {
                  Navigator.pop(context);
                  ref.read(sessionsListProvider.notifier).toggleFavorite(session.id);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share, color: AppColors.info),
                title: const Text('Share'),
                onTap: () {
                  Navigator.pop(context);
                  // Implement share functionality
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.pop(context);
                  _deleteSession(session);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );

  }

  void _showRenameDialog(BuildContext context, TranscriptionSession session) {
    final controller = TextEditingController(text: session.title);
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          backgroundColor: theme.colorScheme.surface,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rename Session',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Session Title',
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: () {
                        final newTitle = controller.text.trim();
                        if (newTitle.isNotEmpty && newTitle != session.title) {
                          final updated = session.copyWith(title: newTitle);
                          ref.read(sessionsListProvider.notifier).updateSession(updated);
                        }
                        Navigator.pop(context);
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  void _deleteSession(TranscriptionSession session) {
    // Cancel any previous pending deletion
    _deleteTimer?.cancel();
    if (_pendingDeleteSession != null) {
      _performActualDeletion(_pendingDeleteSession!);
    }
    
    // Remove from list immediately (visual feedback)
    ref.read(sessionsListProvider.notifier).removeSession(session.id);
    
    // Store the session for potential undo
    _pendingDeleteSession = session;
    
    // Show undo toast with circular countdown
    UndoToast.show(
      context,
      message: 'Session deleted',
      accentColor: AppColors.primaryLight,
      onUndo: _undoDelete,
      onDismiss: () {
        // Timer will handle actual deletion
      },
    );
    
    // Start timer to delete files after 5 seconds
    _deleteTimer = Timer(const Duration(seconds: 5), () {
      if (_pendingDeleteSession != null) {
        _performActualDeletion(_pendingDeleteSession!);
        _pendingDeleteSession = null;
      }
    });
  }
  
  void _undoDelete() {
    // Cancel the deletion timer
    _deleteTimer?.cancel();
    
    if (_pendingDeleteSession == null) return;
    
    // Restore the session to the list
    ref.read(sessionsListProvider.notifier).addSession(_pendingDeleteSession!);
    
    // Clear pending deletion
    _pendingDeleteSession = null;
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Session restored'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
  
  Future<void> _performActualDeletion(TranscriptionSession session) async {
    try {
      // Delete audio file if it exists
      if (session.audioFilePath != null) {
        final audioFile = File(session.audioFilePath!);
        if (await audioFile.exists()) {
          await audioFile.delete();
        }
      }
      
      // Delete transcript file if it exists
      final transcriptPath = session.metadata?['transcriptPath'] as String?;
      if (transcriptPath != null) {
        final transcriptFile = File(transcriptPath);
        if (await transcriptFile.exists()) {
          await transcriptFile.delete();
        }
      }
    } catch (e) {
      // Silently fail - files might already be deleted
    }
  }

}
