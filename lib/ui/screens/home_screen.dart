import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../domain/entities/audio_recording.dart';
import '../../providers/session_providers.dart';
import '../widgets/microphone_button.dart';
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
          children: [
            // App name
            Text(
              'Hiragana',
              style: AppTypography.headlineMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            // Settings button
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              onPressed: () {
                // Navigate to settings
              },
              tooltip: 'Settings',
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
          
          // Secondary actions during recording
          if (recordingState.isRecording || recordingState.isPaused)
            _buildRecordingActions(recordingState),
        ],
      ),
    );
  }
  
  Widget _buildRecordingActions(LiveRecordingState recordingState) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Cancel button
        _ActionButton(
          icon: Icons.close_rounded,
          label: 'Cancel',
          color: AppColors.error,
          onTap: () => _cancelRecording(),
        ),
        const SizedBox(width: 32),
        // Pause/Resume button
        _ActionButton(
          icon: recordingState.isPaused
              ? Icons.play_arrow_rounded
              : Icons.pause_rounded,
          label: recordingState.isPaused ? 'Resume' : 'Pause',
          color: AppColors.warning,
          onTap: () => _togglePause(recordingState),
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
        child: Column(
          children: [
            // Tip text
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
            const SizedBox(height: 24),
            // Quick actions
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _QuickAction(
                  icon: Icons.history_rounded,
                  label: 'History',
                  onTap: () {
                    // Navigate to history
                  },
                ),
                const SizedBox(width: 48),
                _QuickAction(
                  icon: Icons.bar_chart_rounded,
                  label: 'Stats',
                  onTap: () {
                    // Navigate to stats
                  },
                ),
              ],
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
      } else {
        _showPermissionDeniedSnackBar();
      }
    } else if (recordingState.isRecording) {
      // Stop recording and process
      final recording = await recorder.stopRecording();
      if (recording != null) {
        _processRecording(recording);
      }
    } else if (recordingState.isPaused) {
      // Resume recording
      await recorder.resumeRecording();
    }
  }
  
  void _handleRecordingLongPress(LiveRecordingState recordingState) {
    HapticFeedback.heavyImpact();
    // Could show additional options
  }
  
  Future<void> _togglePause(LiveRecordingState recordingState) async {
    final recorder = ref.read(recordingProvider.notifier);
    if (recordingState.isPaused) {
      await recorder.resumeRecording();
    } else {
      await recorder.pauseRecording();
    }
  }
  
  Future<void> _cancelRecording() async {
    final recorder = ref.read(recordingProvider.notifier);
    await recorder.cancelRecording();
  }
  
  void _processRecording(AudioRecording recording) {
    // Create session and navigate to live transcription
    final sessionNotifier = ref.read(currentSessionProvider.notifier);
    sessionNotifier.createSessionFromRecording(recording);
    
    // TODO: Navigate to live transcription screen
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

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  
  const _QuickAction({
    required this.icon,
    required this.label,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return ScaleTapAnimation(
      onTap: onTap,
      child: Column(
        children: [
          Icon(
            icon,
            color: theme.colorScheme.onSurfaceVariant,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
