import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../domain/entities/audio_recording.dart';
import '../../domain/entities/transcription_session.dart';
import '../../providers/settings_provider.dart';
import '../../providers/session_providers.dart';
import '../../providers/service_providers.dart';
import '../../providers/statistics_providers.dart';
import '../../core/constants/token_pricing.dart';
import '../widgets/microphone_button.dart';
import '../widgets/undo_toast.dart';
import '../animations/animations.dart';
import '../../core/logging/betterstack_logger.dart';
import '../../data/services/telegram_service.dart';

/// Home screen with the central recording button.
///
/// This is the primary interface for voice capture.
/// Design focus: minimal chrome, calm, premium feel.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _tipController;
  int _currentTip = 0;

  // For undo delete functionality
  AudioRecording? _pendingDeleteRecording;
  Timer? _deleteTimer;

  final List<String> _tips = [
    'Tap to start recording your thoughts',
    'Speak naturally, we\'ll handle the rest',
    'Your voice becomes structured text',
    'Think out loud, clarify later',
  ];

  @override
  void initState() {
    super.initState();
    _tipController =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              setState(() {
                _currentTip = (_currentTip + 1) % _tips.length;
              });
              _tipController.forward(from: 0);
            }
          });
    _tipController.forward();
  }

  @override
  void dispose() {
    _tipController.dispose();
    _deleteTimer?.cancel();
    // If there's a pending deletion when disposing, delete it immediately
    if (_pendingDeleteRecording != null) {
      _performActualDeletion(_pendingDeleteRecording!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recordingState = ref.watch(recordingProvider);
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: theme.brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarColor: theme.scaffoldBackgroundColor,
      ),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top section with branding
              _buildHeader(theme, recordingState),

              // Main recording area
              Expanded(child: _buildRecordingArea(recordingState)),

              // Bottom section with tips
              _buildBottomSection(theme, recordingState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, LiveRecordingState recordingState) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: AnimatedOpacity(
        opacity: recordingState.isRecording ? 0.3 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logo.png',
              height: AppTypography.headlineMedium.fontSize ?? 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Text(
              'Hiragana',
              style: AppTypography.headlineMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingArea(LiveRecordingState recordingState) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Duration display when recording
                  AnimatedOpacity(
                    opacity:
                        recordingState.isRecording || recordingState.isPaused
                        ? 1.0
                        : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Column(
                      children: [
                        Text(
                          recordingState.formattedDuration,
                          style: AppTypography.displayMedium.copyWith(
                            color: recordingState.isRecording
                                ? AppColors.recordingActive
                                : AppColors.warning,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          recordingState.isRecording ? 'Recording' : 'Paused',
                          style: AppTypography.labelLarge.copyWith(
                            color: recordingState.isRecording
                                ? AppColors.recordingActive
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Waveform visualization
                  if (recordingState.isRecording)
                    SizedBox(
                      width: 280,
                      height: 60,
                      child: WaveformAnimation(
                        amplitudes: recordingState.recentAmplitudes,
                        color: AppColors.recordingActive.withValues(alpha: 0.7),
                        barCount: 30,
                      ),
                    )
                  else
                    const SizedBox(height: 60),

                  const SizedBox(height: 40),

                  // Main microphone button
                  MicrophoneButton(
                    state: _getButtonState(recordingState),
                    amplitudes: recordingState.recentAmplitudes,
                    onTap: () => _handleRecordingTap(recordingState),
                    onLongPress: () =>
                        _handleRecordingLongPress(recordingState),
                  ),

                  const SizedBox(height: 40),

                  // Secondary actions - only show when paused
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position:
                              Tween<Offset>(
                                begin: const Offset(0, 0.3),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOut,
                                ),
                              ),
                          child: child,
                        ),
                      );
                    },
                    child: recordingState.isPaused
                        ? _buildPausedActions(recordingState)
                        : const SizedBox(height: 80, key: ValueKey('empty')),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPausedActions(LiveRecordingState recordingState) {
    return Row(
      key: const ValueKey('paused-actions'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Stop button
        _ActionButton(
          icon: Icons.stop_rounded,
          label: 'Stop',
          color: AppColors.transcribing,
          onTap: () => _stopRecording(),
        ),
        const SizedBox(width: 32),
        // Delete button
        _ActionButton(
          icon: Icons.delete_rounded,
          label: 'Delete',
          color: AppColors.error,
          onTap: () => _deleteRecording(),
        ),
      ],
    );
  }

  Widget _buildBottomSection(
    ThemeData theme,
    LiveRecordingState recordingState,
  ) {
    return AnimatedOpacity(
      opacity: recordingState.isIdle ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 150),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: Text(
                _tips[_currentTip],
                key: ValueKey(_currentTip),
                style: AppTypography.bodyMedium.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            Opacity(
              opacity: recordingState.isIdle ? 1.0 : 0.35,
              child: InkWell(
                onTap: recordingState.isIdle ? _handleFileUpload : null,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.file_upload_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Upload an audio file',
                        style: AppTypography.bodySmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  RecordButtonState _getButtonState(LiveRecordingState recordingState) {
    return switch (recordingState.state) {
      RecordingState.idle => RecordButtonState.idle,
      RecordingState.recording => RecordButtonState.recording,
      RecordingState.paused => RecordButtonState.paused,
      RecordingState.processing => RecordButtonState.processing,
    };
  }

  Future<void> _handleRecordingTap(LiveRecordingState recordingState) async {
    final recorder = ref.read(recordingProvider.notifier);

    if (recordingState.isIdle) {
      // Check permission and start recording
      final hasPermission = await recorder.requestPermission();
      if (hasPermission) {
        await recorder.startRecording();
        // Enable wakelock if the setting is on
        final keepAwake = ref.read(settingsProvider).keepScreenAwake;
        if (keepAwake) {
          WakelockPlus.enable();
        }
      } else {
        BetterStackLogger.warn('Microphone permission denied');
        _showPermissionDeniedSnackBar();
      }
    } else if (recordingState.isRecording) {
      await recorder.pauseRecording();
    } else if (recordingState.isPaused) {
      await recorder.resumeRecording();
    }
  }

  void _handleRecordingLongPress(LiveRecordingState recordingState) {
    HapticFeedback.heavyImpact();
    // Could show additional options
  }

  Future<void> _stopRecording() async {
    final recorder = ref.read(recordingProvider.notifier);

    // Disable wakelock
    WakelockPlus.disable();

    // Set to processing state immediately to show spinner
    final recordingNotifier = ref.read(recordingProvider.notifier);
    recordingNotifier.setProcessing();

    final recording = await recorder.stopRecording();
    if (recording != null) {
      await _processRecording(recording);
    } else {
      BetterStackLogger.warn(
        'No recording returned, cannot proceed with transcription',
      );
      // Reset to idle if no recording
      recordingNotifier.resetToIdle();
    }
  }

  Future<void> _deleteRecording() async {
    final recorder = ref.read(recordingProvider.notifier);
    // Disable wakelock
    WakelockPlus.disable();
    // Stop the recording but keep the file
    final recording = await recorder.stopRecording();

    if (!mounted || recording == null) return;

    // Cancel any previous pending deletion
    _deleteTimer?.cancel();
    if (_pendingDeleteRecording != null) {
      await _performActualDeletion(_pendingDeleteRecording!);
    }
    if (!mounted) return;

    // Store the recording for potential undo
    _pendingDeleteRecording = recording;

    // Show undo toast with circular countdown
    UndoToast.show(
      context,
      message: 'Recording deleted',
      accentColor: AppColors.primaryLight,
      onUndo: _undoDelete,
      onDismiss: () {
        // Timer will handle actual deletion
      },
    );

    // Start timer to delete file after 5 seconds
    _deleteTimer = Timer(const Duration(seconds: 5), () async {
      if (_pendingDeleteRecording != null) {
        await _performActualDeletion(_pendingDeleteRecording!);
        _pendingDeleteRecording = null;
      }
    });
  }

  void _undoDelete() {
    BetterStackLogger.debug('Undo delete triggered');
    // Cancel the deletion timer
    _deleteTimer?.cancel();

    if (_pendingDeleteRecording == null) return;

    // Add the recording to history
    final sessionNotifier = ref.read(sessionsListProvider.notifier);
    final currentSession = ref.read(currentSessionProvider.notifier);

    // Create a session from the recording
    final session = currentSession.createSessionFromRecording(
      _pendingDeleteRecording!,
    );

    // Add to history
    sessionNotifier.addSession(session);

    // Clear pending deletion
    _pendingDeleteRecording = null;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Recording restored'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _performActualDeletion(AudioRecording recording) async {
    try {
      final file = File(recording.filePath);
      if (await file.exists()) {
        await file.delete();
        BetterStackLogger.debug('Audio file deleted');
      }

      // Also delete transcript file if it exists
      final transcriptFile = File(
        recording.filePath.replaceAll('.m4a', '.txt'),
      );
      if (await transcriptFile.exists()) {
        await transcriptFile.delete();
        BetterStackLogger.debug('Transcript file deleted');
      }
    } catch (e) {
      BetterStackLogger.error(
        'Error during file deletion',
        data: {'failureType': e.runtimeType.toString()},
      );
    }
  }

  Future<void> _processRecording(AudioRecording recording) async {
    // Set recording state to processing
    final recordingNotifier = ref.read(recordingProvider.notifier);
    recordingNotifier.setProcessing();

    final sessionNotifier = ref.read(currentSessionProvider.notifier);
    final sessionsNotifier = ref.read(sessionsListProvider.notifier);
    final transcriptionService = ref.read(transcriptionServiceProvider);
    final settings = ref.read(settingsProvider);

    var session = sessionNotifier.createSessionFromRecording(recording);
    sessionsNotifier.addSession(session);

    session = session.copyWith(
      status: SessionStatus.transcribing,
      updatedAt: DateTime.now(),
    );
    sessionNotifier.updateSession(session);
    sessionsNotifier.updateSession(session);

    final result = await transcriptionService.transcribeFile(
      recording.filePath,
      languageCode: settings.languageCode,
      detectLanguage: true,
      audioDuration: recording.duration,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      final transcription = result.valueOrNull!;

      final transcriptPath = await _writeTranscriptFile(
        recording.filePath,
        transcription.text,
        settings.storagePath,
      );

      // Calculate cost using token pricing config
      final deploymentName =
          settings.azureDeploymentName ?? 'gpt-4o-transcribe';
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
          'transcriptPath': ?transcriptPath,
          'inputTokens': transcription.inputTokens,
          'outputTokens': transcription.outputTokens,
        },
      );
      sessionNotifier.updateSession(updated);
      sessionsNotifier.updateSession(updated);

      // Update statistics
      ref
          .read(statisticsProvider.notifier)
          .addSession(
            duration: recording.duration,
            words: transcription.wordCount,
            blocks: 0,
            inputTokens: transcription.inputTokens,
            outputTokens: transcription.outputTokens,
            cost: estimatedCost,
            provider: settings.selectedProvider,
          );

      // Reset recording state to idle
      recordingNotifier.resetToIdle();

      // Show transcription result to user
      if (mounted) {
        _showTranscriptionResult(transcription.text);
      }
    } else {
      final error = result.errorOrNull;
      BetterStackLogger.error(
        'Transcription failed',
        data: {'failureCode': error?.code},
      );

      final updated = session.copyWith(
        status: SessionStatus.failed,
        errorMessage: error?.message,
        updatedAt: DateTime.now(),
      );
      sessionNotifier.updateSession(updated);
      sessionsNotifier.updateSession(updated);

      // Reset recording state to idle
      recordingNotifier.resetToIdle();

      if (mounted) {
        _showErrorDialog(
          'Transcription Failed',
          error?.message ?? 'An unknown error occurred during transcription.',
        );
      }
    }
  }

  void _showTranscriptionResult(String transcription) {
    final chatId = ref.read(settingsProvider).telegramChatId;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TranscriptionResultSheet(
        transcription: transcription,
        telegramChatId: chatId,
      ),
    );
  }

  Future<String?> _writeTranscriptFile(
    String audioPath,
    String text,
    String? configuredBasePath,
  ) async {
    try {
      final basePath = await _resolveBasePath(configuredBasePath);
      if (basePath == null) return null;

      final fileName = audioPath.split(Platform.pathSeparator).last;
      final dotIndex = fileName.lastIndexOf('.');
      final nameWithoutExt = dotIndex == -1
          ? fileName
          : fileName.substring(0, dotIndex);

      final transcriptsDir = Directory('$basePath/transcripts');
      if (!await transcriptsDir.exists()) {
        await transcriptsDir.create(recursive: true);
      }

      final transcriptPath = '${transcriptsDir.path}/$nameWithoutExt.txt';
      await File(transcriptPath).writeAsString(text);
      BetterStackLogger.debug('Transcript file written successfully');
      return transcriptPath;
    } catch (e) {
      BetterStackLogger.error(
        'Error writing transcript file',
        data: {'failureType': e.runtimeType.toString()},
      );
      return null;
    }
  }

  Future<String?> _resolveBasePath(String? configuredBasePath) async {
    if (configuredBasePath != null && configuredBasePath.isNotEmpty) {
      return configuredBasePath;
    }

    Directory? directory;
    if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    if (directory == null) return null;

    return '${directory.path}/Hiragana';
  }

  // ── File upload ──────────────────────────────────────────────────────

  Future<void> _handleFileUpload() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.audio);

      if (result == null || result.files.isEmpty) return; // user cancelled
      final picked = result.files.single;

      if (picked.path == null) {
        _showErrorSnackBar('Could not access the selected file.');
        return;
      }

      final sourceFile = File(picked.path!);
      if (!await sourceFile.exists()) {
        _showErrorSnackBar('The selected file does not exist.');
        return;
      }

      // Validate it's a readable audio file by probing its duration
      final player = ja.AudioPlayer();
      Duration audioDuration;
      try {
        final dur = await player.setFilePath(sourceFile.path);
        if (dur == null || dur.inMilliseconds <= 0) {
          _showErrorSnackBar(
            'The file does not appear to be a valid audio file.',
          );
          return;
        }
        audioDuration = dur;
      } catch (_) {
        _showErrorSnackBar(
          'Unable to read the audio file. The format may not be supported.',
        );
        return;
      } finally {
        await player.dispose();
      }

      // Show processing state immediately so the user sees the spinner
      final recordingNotifier = ref.read(recordingProvider.notifier);
      recordingNotifier.setProcessing();

      // Copy to the recordings folder so it lives alongside recorded files
      final settings = ref.read(settingsProvider);
      final basePath = await _resolveBasePath(settings.storagePath);
      if (basePath == null) {
        _showErrorSnackBar('Storage is not available.');
        return;
      }

      final recordingsDir = Directory('$basePath/recordings');
      if (!await recordingsDir.exists()) {
        await recordingsDir.create(recursive: true);
      }

      final ext = picked.extension ?? 'm4a';
      final ts = DateTime.now();
      final destName =
          '${ts.year}${ts.month.toString().padLeft(2, '0')}${ts.day.toString().padLeft(2, '0')}'
          '_${ts.hour.toString().padLeft(2, '0')}${ts.minute.toString().padLeft(2, '0')}'
          '${ts.second.toString().padLeft(2, '0')}_imported.$ext';
      final destPath = '${recordingsDir.path}/$destName';
      await sourceFile.copy(destPath);

      final fileSize = await File(destPath).length();

      final recording = AudioRecording(
        id: const Uuid().v4(),
        filePath: destPath,
        duration: audioDuration,
        fileSizeBytes: fileSize,
        sampleRate: 44100,
        channels: 1,
        bitDepth: 16,
        format: ext,
        createdAt: ts,
      );

      await _processRecording(recording);
    } catch (e) {
      BetterStackLogger.error(
        'File upload failed',
        data: {'failureType': e.runtimeType.toString()},
      );
      ref.read(recordingProvider.notifier).resetToIdle();
      if (mounted) {
        _showErrorDialog(
          'Import Failed',
          'Something went wrong while importing the file.\n\n${e.toString()}',
        );
      }
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedSnackBar() {
    BetterStackLogger.warn('Showing permission denied snackbar');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Microphone permission is required for recording'),
        action: SnackBarAction(
          label: 'Settings',
          onPressed: () {
            // Open app settings
          },
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleTapAnimation(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap?.call();
      },
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(label, style: AppTypography.labelSmall.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Beautiful bottom sheet to display transcription result
///
/// Uses a single copy button with inline feedback (check icon + "Copied!")
/// matching the style used in the history detail dialog.
class _TranscriptionResultSheet extends StatefulWidget {
  final String transcription;
  final String? telegramChatId;

  const _TranscriptionResultSheet({
    required this.transcription,
    this.telegramChatId,
  });

  @override
  State<_TranscriptionResultSheet> createState() =>
      _TranscriptionResultSheetState();
}

class _TranscriptionResultSheetState extends State<_TranscriptionResultSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _copied = false;
  bool _sendingTelegram = false;
  bool _telegramSent = false;
  String? _telegramError;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.transcription));
    setState(() => _copied = true);
    HapticFeedback.mediumImpact();

    // Auto-dismiss after brief visual feedback
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  Future<void> _sendToTelegram() async {
    final chatId = widget.telegramChatId;
    if (chatId == null || chatId.trim().isEmpty) {
      setState(
        () => _telegramError =
            'Configura il tuo Telegram Chat ID nelle Impostazioni',
      );
      return;
    }

    setState(() {
      _sendingTelegram = true;
      _telegramError = null;
    });
    HapticFeedback.lightImpact();

    final ok = await TelegramService.sendTranscription(
      chatId: chatId,
      transcription: widget.transcription,
      wordCount: _wordCount,
      recordedAt: DateTime.now(),
    );

    if (!mounted) return;
    setState(() {
      _sendingTelegram = false;
      _telegramSent = ok;
      if (!ok) _telegramError = 'Invio fallito. Controlla la connessione.';
    });

    if (ok) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) Navigator.pop(context);
      });
    }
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

    return GestureDetector(
      onTap: () => Navigator.pop(context),
      behavior: HitTestBehavior.opaque,
      child: GestureDetector(
        onTap: () {}, // Prevent dismissal when tapping content
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.25,
          maxChildSize: 0.95,
          snap: true,
          snapSizes: const [0.5, 0.7],
          builder: (context, scrollController) {
            return Container(
              padding: EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.3,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _animationController,
                        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_circle_outline,
                              color: AppColors.success,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Transcription Complete',
                                  style: AppTypography.titleLarge.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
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
                            icon: Icon(
                              Icons.close,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 1),

                  // Transcription content
                  Expanded(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _animationController,
                        curve: const Interval(0.2, 0.6, curve: Curves.easeOut),
                      ),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.all(24),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: SelectableText(
                            widget.transcription,
                            style: AppTypography.bodyLarge.copyWith(
                              color: theme.colorScheme.onSurface,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Action buttons
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, 0.5),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _animationController,
                              curve: const Interval(
                                0.4,
                                0.8,
                                curve: Curves.easeOut,
                              ),
                            ),
                          ),
                      child: Row(
                        children: [
                          // Copy button
                          Expanded(
                            child: OutlinedButton.icon(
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
                                  _copied ? 'Copied!' : 'Copy',
                                  key: ValueKey(_copied),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                foregroundColor: _copied
                                    ? AppColors.success
                                    : AppColors.primaryLight,
                                side: BorderSide(
                                  color: _copied
                                      ? AppColors.success
                                      : AppColors.primaryLight,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Send to Telegram button
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _sendingTelegram
                                  ? null
                                  : _sendToTelegram,
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _sendingTelegram
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        _telegramSent
                                            ? Icons.check
                                            : Icons.send_rounded,
                                        key: ValueKey(_telegramSent),
                                      ),
                              ),
                              label: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Text(
                                  _sendingTelegram
                                      ? 'Invio...'
                                      : _telegramSent
                                      ? 'Inviato!'
                                      : 'Telegram',
                                  key: ValueKey(
                                    _sendingTelegram
                                        ? 'sending'
                                        : _telegramSent
                                        ? 'sent'
                                        : 'idle',
                                  ),
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                backgroundColor: _telegramSent
                                    ? AppColors.success
                                    : AppColors.primaryLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Inline Telegram error (replaces hidden snackbar)
                  if (_telegramError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 16,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _telegramError!,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
