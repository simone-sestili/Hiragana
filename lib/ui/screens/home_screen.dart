import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../domain/entities/audio_recording.dart';
import '../../domain/entities/transcription_session.dart';
import '../../providers/settings_provider.dart';
import '../../providers/session_providers.dart';
import '../../providers/service_providers.dart';
import '../widgets/microphone_button.dart';
import '../widgets/undo_toast.dart';
import '../animations/animations.dart';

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
    _tipController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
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
          child: Column(
            children: [
              // Top section with branding
              _buildHeader(theme, recordingState),
              
              // Main recording area
              Expanded(
                child: _buildRecordingArea(recordingState),
              ),
              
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Duration display when recording
          AnimatedOpacity(
            opacity: recordingState.isRecording || recordingState.isPaused ? 1.0 : 0.0,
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
            onLongPress: () => _handleRecordingLongPress(recordingState),
          ),
          
          const SizedBox(height: 40),
          
          // Secondary actions - only show when paused
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.3),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  )),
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
          color: AppColors.success,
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
  
  Widget _buildBottomSection(ThemeData theme, LiveRecordingState recordingState) {
    return AnimatedOpacity(
      opacity: recordingState.isRecording ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AnimatedSwitcher(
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
      } else {
        _showPermissionDeniedSnackBar();
      }
    } else if (recordingState.isRecording) {
      // Pause recording
      await recorder.pauseRecording();
    } else if (recordingState.isPaused) {
      // Resume recording
      await recorder.resumeRecording();
    }
  }
  
  void _handleRecordingLongPress(LiveRecordingState recordingState) {
    HapticFeedback.heavyImpact();
    // Could show additional options
  }
  
  Future<void> _stopRecording() async {
    // print('🎙️ [DEBUG] Stop recording called');
    final recorder = ref.read(recordingProvider.notifier);
    final recording = await recorder.stopRecording();
    // print('🎙️ [DEBUG] Recording stopped, result: ${recording != null ? recording.filePath : "null"}');
    if (recording != null) {
      await _processRecording(recording);
    } else {
      // print('🎙️ [DEBUG] WARNING: Recording is null, transcription will not proceed');
    }
  }
  
  Future<void> _deleteRecording() async {
    final recorder = ref.read(recordingProvider.notifier);
    // Stop the recording but keep the file
    final recording = await recorder.stopRecording();
    
    if (!mounted || recording == null) return;
    
    // Cancel any previous pending deletion
    _deleteTimer?.cancel();
    if (_pendingDeleteRecording != null) {
      await _performActualDeletion(_pendingDeleteRecording!);
    }
    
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
      }
      
      // Also delete transcript file if it exists
      final transcriptFile = File(recording.filePath.replaceAll('.m4a', '.txt'));
      if (await transcriptFile.exists()) {
        await transcriptFile.delete();
      }
    } catch (e) {
      // Silently fail - file might already be deleted
    }
  }
  
  Future<void> _togglePause(LiveRecordingState recordingState) async {
    final recorder = ref.read(recordingProvider.notifier);
    if (recordingState.isPaused) {
      await recorder.resumeRecording();
    } else {
      await recorder.pauseRecording();
    }
  }
  
  Future<void> _processRecording(AudioRecording recording) async {
    // print('🎙️ [DEBUG] Starting transcription process for: ${recording.filePath}');
    
    final sessionNotifier = ref.read(currentSessionProvider.notifier);
    final sessionsNotifier = ref.read(sessionsListProvider.notifier);
    final transcriptionService = ref.read(transcriptionServiceProvider);
    final settings = ref.read(settingsProvider);

    // print('🎙️ [DEBUG] Creating session from recording...');
    var session = sessionNotifier.createSessionFromRecording(recording);
    sessionsNotifier.addSession(session);

    // print('🎙️ [DEBUG] Updating session status to transcribing...');
    session = session.copyWith(
      status: SessionStatus.transcribing,
      updatedAt: DateTime.now(),
    );
    sessionNotifier.updateSession(session);
    sessionsNotifier.updateSession(session);

    // print('🎙️ [DEBUG] Calling transcription service with file: ${recording.filePath}');
    // print('🎙️ [DEBUG] Settings - apiKey: ${settings.azureApiKey?.substring(0, 10)}..., endpoint: ${settings.azureEndpoint}');
    
    final result = await transcriptionService.transcribeFile(
      recording.filePath,
      languageCode: settings.languageCode,
      detectLanguage: true,
    );

    // print('🎙️ [DEBUG] Transcription result: ${result.isSuccess ? "SUCCESS" : "FAILURE"}');
    
    if (!mounted) return;

    if (result.isSuccess) {
      final transcription = result.valueOrNull!;
      // print('🎙️ [DEBUG] Transcription text length: ${transcription.text.length} chars');
      // print('🎙️ [DEBUG] Transcription text preview: ${transcription.text.substring(0, transcription.text.length > 100 ? 100 : transcription.text.length)}');
      
      final transcriptPath = await _writeTranscriptFile(
        recording.filePath,
        transcription.text,
        settings.storagePath,
      );

      // print('🎙️ [DEBUG] Transcript file written to: $transcriptPath');

      final updated = session.copyWith(
        status: SessionStatus.completed,
        rawTranscription: transcription.text,
        languageCode: transcription.languageCode ?? settings.languageCode,
        updatedAt: DateTime.now(),
        metadata: {
          ...?session.metadata,
          if (transcriptPath != null) 'transcriptPath': transcriptPath,
        },
      );
      sessionNotifier.updateSession(updated);
      sessionsNotifier.updateSession(updated);
      
      // print('🎙️ [DEBUG] Session updated to completed status');
    } else {
      final error = result.errorOrNull;
      // print('🎙️ [DEBUG] Transcription failed with error: ${error?.message}');
      // print('🎙️ [DEBUG] Error code: ${error?.code}');
      
      final updated = session.copyWith(
        status: SessionStatus.failed,
        errorMessage: error?.message,
        updatedAt: DateTime.now(),
      );
      sessionNotifier.updateSession(updated);
      sessionsNotifier.updateSession(updated);
    }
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
      final nameWithoutExt = dotIndex == -1 ? fileName : fileName.substring(0, dotIndex);

      final transcriptsDir = Directory('$basePath/transcripts');
      if (!await transcriptsDir.exists()) {
        await transcriptsDir.create(recursive: true);
      }

      final transcriptPath = '${transcriptsDir.path}/$nameWithoutExt.txt';
      await File(transcriptPath).writeAsString(text);
      return transcriptPath;
    } catch (_) {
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

    if (Platform.isAndroid) {
      final pathSegments = directory.path.split('/');
      final storageIndex = pathSegments.indexWhere((s) => s == 'storage');
      if (storageIndex != -1 && pathSegments.length > storageIndex + 2) {
        final baseDir = pathSegments.sublist(0, storageIndex + 3).join('/');
        return '$baseDir/Recordings/Hiragana';
      }
    }

    return '${directory.path}/Recordings/Hiragana';
  }
  
  void _showPermissionDeniedSnackBar() {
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
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}


