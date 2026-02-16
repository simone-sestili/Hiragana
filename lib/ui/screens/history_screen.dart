import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/token_pricing.dart';
import '../../core/logging/betterstack_logger.dart';
import '../../providers/session_providers.dart';
import '../../providers/service_providers.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_providers.dart';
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
  
  // Search state
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  
  // Filter state
  _HistoryFilter _currentFilter = _HistoryFilter.all;
  
  @override
  void dispose() {
    _deleteTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    if (_pendingDeleteSession != null) {
      _performActualDeletion(_pendingDeleteSession!);
    }
    super.dispose();
  }
  
  /// Filter and search sessions
  List<TranscriptionSession> _getFilteredSessions(List<TranscriptionSession> sessions) {
    var filtered = sessions;
    
    // Apply filter
    switch (_currentFilter) {
      case _HistoryFilter.all:
        break;
      case _HistoryFilter.favorites:
        filtered = filtered.where((s) => s.isFavorite).toList();
      case _HistoryFilter.today:
        final now = DateTime.now();
        filtered = filtered.where((s) =>
            s.createdAt.year == now.year &&
            s.createdAt.month == now.month &&
            s.createdAt.day == now.day).toList();
      case _HistoryFilter.thisWeek:
        final now = DateTime.now();
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        filtered = filtered.where((s) => s.createdAt.isAfter(
            DateTime(weekStart.year, weekStart.month, weekStart.day))).toList();
      case _HistoryFilter.thisMonth:
        final now = DateTime.now();
        filtered = filtered.where((s) =>
            s.createdAt.year == now.year &&
            s.createdAt.month == now.month).toList();
    }
    
    // Apply search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((s) {
        return s.title.toLowerCase().contains(query) ||
            (s.rawTranscription?.toLowerCase().contains(query) ?? false) ||
            s.tags.any((t) => t.toLowerCase().contains(query));
      }).toList();
    }
    
    return filtered;
  }
  
  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(sessionsListProvider);
    final filteredSessions = _getFilteredSessions(sessions);
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search transcriptions...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  filled: false,
                ),
                style: TextStyle(color: theme.colorScheme.onSurface),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text('History'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchQuery = '';
                  _searchController.clear();
                } else {
                  _searchFocusNode.requestFocus();
                }
              });
            },
          ),
          PopupMenuButton<_HistoryFilter>(
            icon: Icon(
              Icons.filter_list,
              color: _currentFilter != _HistoryFilter.all
                  ? AppColors.primaryLight
                  : null,
            ),
            tooltip: 'Filter',
            onSelected: (filter) => setState(() => _currentFilter = filter),
            itemBuilder: (context) => [
              _buildFilterItem(_HistoryFilter.all, 'All sessions', Icons.list),
              _buildFilterItem(_HistoryFilter.favorites, 'Favorites', Icons.favorite),
              _buildFilterItem(_HistoryFilter.today, 'Today', Icons.today),
              _buildFilterItem(_HistoryFilter.thisWeek, 'This week', Icons.date_range),
              _buildFilterItem(_HistoryFilter.thisMonth, 'This month', Icons.calendar_month),
            ],
          ),
        ],
      ),
      body: sessions.isEmpty
          ? _buildEmptyState(theme)
          : filteredSessions.isEmpty
              ? _buildNoResultsState(theme)
              : _buildSessionsList(filteredSessions, ref),
    );
  }
  
  PopupMenuEntry<_HistoryFilter> _buildFilterItem(
    _HistoryFilter filter, String label, IconData icon,
  ) {
    return PopupMenuItem<_HistoryFilter>(
      value: filter,
      child: Row(
        children: [
          Icon(icon, size: 20, color: _currentFilter == filter
              ? AppColors.primaryLight
              : null),
          const SizedBox(width: 12),
          Text(label),
          if (_currentFilter == filter) ...[
            const Spacer(),
            const Icon(Icons.check, size: 18, color: AppColors.primaryLight),
          ],
        ],
      ),
    );
  }
  
  Widget _buildNoResultsState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty ? 'No results found' : 'No sessions match this filter',
            style: AppTypography.titleMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              _searchQuery = '';
              _searchController.clear();
              _currentFilter = _HistoryFilter.all;
              _isSearching = false;
            }),
            child: const Text('Clear filters'),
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
        return _TranscriptionDetailDialog(
          session: session,
          transcription: transcription,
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
          child: SingleChildScrollView(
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
                leading: const Icon(Icons.refresh, color: AppColors.warning),
                title: const Text('Redo Transcription'),
                onTap: () {
                  Navigator.pop(context);
                  _retranscribeSession(session);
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
      ),
    );

  }

  Future<void> _retranscribeSession(TranscriptionSession session) async {
    final audioPath = session.audioFilePath;
    if (audioPath == null) return;

    final audioFile = File(audioPath);
    if (!await audioFile.exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio file not found — it may have been deleted'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Mark session as transcribing
    final sessionsNotifier = ref.read(sessionsListProvider.notifier);
    sessionsNotifier.updateSession(session.copyWith(
      status: SessionStatus.transcribing,
      updatedAt: DateTime.now(),
    ));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Re-transcribing…'),
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final transcriptionService = ref.read(transcriptionServiceProvider);
      final settings = ref.read(settingsProvider);

      final result = await transcriptionService.transcribeFile(
        audioPath,
        languageCode: settings.languageCode,
        detectLanguage: true,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        final transcription = result.valueOrNull!;

        // Write new transcript file
        final transcriptPath = session.metadata?['transcriptPath'] as String?;
        if (transcriptPath != null) {
          try {
            await File(transcriptPath).writeAsString(transcription.text);
          } catch (_) {}
        }

        final deploymentName = settings.azureDeploymentName ?? 'gpt-4o-transcribe';
        final estimatedCost = TokenPricingConfig.calculateCost(
          deploymentName: deploymentName,
          inputTokens: transcription.inputTokens,
          outputTokens: transcription.outputTokens,
        );

        final updated = session.copyWith(
          status: SessionStatus.completed,
          rawTranscription: transcription.text,
          totalTokensUsed: transcription.totalTokens,
          estimatedCost: estimatedCost,
          updatedAt: DateTime.now(),
          metadata: {
            ...?session.metadata,
            'inputTokens': transcription.inputTokens,
            'outputTokens': transcription.outputTokens,
          },
        );
        sessionsNotifier.updateSession(updated);

        // Update statistics with new token usage
        ref.read(statisticsProvider.notifier).addTokenUsage(
          inputTokens: transcription.inputTokens,
          outputTokens: transcription.outputTokens,
          provider: settings.selectedProvider,
          cost: estimatedCost,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transcription updated successfully'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        final error = result.errorOrNull;
        BetterStackLogger.error('Re-transcription failed', data: {
          'sessionId': session.id,
          'errorMessage': error?.message,
        });

        sessionsNotifier.updateSession(session.copyWith(
          status: SessionStatus.failed,
          errorMessage: error?.message,
          updatedAt: DateTime.now(),
        ));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Transcription failed: ${error?.message ?? 'Unknown error'}'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      BetterStackLogger.error('Re-transcription error', data: {'error': e.toString()});

      sessionsNotifier.updateSession(session.copyWith(
        status: SessionStatus.failed,
        errorMessage: e.toString(),
        updatedAt: DateTime.now(),
      ));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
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

/// Filter options for history
enum _HistoryFilter {
  all,
  favorites,
  today,
  thisWeek,
  thisMonth,
}

/// Transcription detail dialog with improved copy button and word count
class _TranscriptionDetailDialog extends StatefulWidget {
  final TranscriptionSession session;
  final String transcription;

  const _TranscriptionDetailDialog({
    required this.session,
    required this.transcription,
  });

  @override
  State<_TranscriptionDetailDialog> createState() => _TranscriptionDetailDialogState();
}

class _TranscriptionDetailDialogState extends State<_TranscriptionDetailDialog> {
  bool _copied = false;

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.transcription));
    HapticFeedback.mediumImpact();
    setState(() => _copied = true);
    
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  int get _wordCount {
    return widget.transcription
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: theme.colorScheme.surface,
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
                          widget.session.title,
                          style: AppTypography.titleLarge.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_wordCount words',
                          style: AppTypography.bodySmall.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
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
            // Transcription content with reduced line height
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    widget.transcription,
                    style: AppTypography.bodyLarge.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.4, // Reduced from 1.6
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            // Copy button with inline feedback (same style as history)
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _copyToClipboard,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _copied ? Icons.check : Icons.copy,
                      key: ValueKey(_copied),
                    ),
                  ),
                  label: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _copied ? 'Copied!' : 'Copy Transcription',
                      key: ValueKey(_copied),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: _copied ? AppColors.success : AppColors.primaryLight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
