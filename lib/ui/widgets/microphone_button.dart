import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../animations/animations.dart';

/// The main microphone button for recording.
/// 
/// Features:
/// - Idle: Breathing animation with subtle pulse
/// - Recording: Pulsing red rings
/// - Paused: Static with pause indicator
class MicrophoneButton extends StatelessWidget {
  final RecordButtonState state;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double size;
  final List<double> amplitudes;
  
  const MicrophoneButton({
    super.key,
    required this.state,
    this.onTap,
    this.onLongPress,
    this.size = 120,
    this.amplitudes = const [],
  });
  
  @override
  Widget build(BuildContext context) {
    final isInteractive = state != RecordButtonState.processing;
    
    return ScaleTapAnimation(
      onTap: isInteractive ? () {
        if (onTap != null) {
          HapticFeedback.mediumImpact();
          onTap!();
        }
      } : null,
      scaleDown: 0.9,
      child: SizedBox(
        width: size * 1.5,
        height: size * 1.5,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Pulse rings for recording state
            if (state == RecordButtonState.recording)
              PulseRingAnimation(
                size: size * 1.5,
                color: AppColors.recordingActive,
                isActive: true,
              ),
            
            // Main button with breathing animation
            BreathingAnimation(
              isActive: state == RecordButtonState.idle,
              minScale: 0.95,
              maxScale: 1.05,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _getGradient(),
                  boxShadow: [
                    BoxShadow(
                      color: _getShadowColor(),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: _buildIcon(),
              ),
            ),
            
            // Waveform ring when recording
            if (state == RecordButtonState.recording && amplitudes.isNotEmpty)
              SizedBox(
                width: size + 40,
                height: size + 40,
                child: CustomPaint(
                  painter: _CircularWaveformPainter(
                    amplitudes: amplitudes,
                    color: AppColors.recordingActive.withValues(alpha: 0.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  LinearGradient _getGradient() {
    return switch (state) {
      RecordButtonState.idle => const LinearGradient(
        colors: [AppColors.primary, AppColors.primaryLight],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      RecordButtonState.recording => const LinearGradient(
        colors: [AppColors.recordingActive, Color(0xFFFF6B6B)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      RecordButtonState.paused => const LinearGradient(
        colors: [AppColors.warning, Color(0xFFFFD93D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      RecordButtonState.processing => const LinearGradient(
        colors: [AppColors.transcribing, Color(0xFF64B5F6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    };
  }
  
  Color _getShadowColor() {
    return switch (state) {
      RecordButtonState.idle => AppColors.primaryLight.withValues(alpha: 0.4),
      RecordButtonState.recording => AppColors.recordingActive.withValues(alpha: 0.5),
      RecordButtonState.paused => AppColors.warning.withValues(alpha: 0.4),
      RecordButtonState.processing => AppColors.transcribing.withValues(alpha: 0.4),
    };
  }
  
  Widget _buildIcon() {
    if (state == RecordButtonState.processing) {
      return Center(
        child: SizedBox(
          width: size * 0.4,
          height: size * 0.4,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.white),
          ),
        ),
      );
    }
    
    final iconData = switch (state) {
      RecordButtonState.idle => Icons.mic_rounded,
      RecordButtonState.recording => Icons.pause_rounded,
      RecordButtonState.paused => Icons.play_arrow_rounded,
      RecordButtonState.processing => Icons.mic_rounded, // Fallback, won't be used
    };
    
    return Center(
      child: Icon(
        iconData,
        size: size * 0.4,
        color: AppColors.white,
      ),
    );
  }
}

/// States for the record button
enum RecordButtonState {
  idle,
  recording,
  paused,
  processing,
}

class _CircularWaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  
  _CircularWaveformPainter({
    required this.amplitudes,
    required this.color,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    if (amplitudes.isEmpty) return;
    
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2 - 10;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    
    final path = Path();
    final segmentAngle = (2 * 3.14159) / amplitudes.length;
    
    for (var i = 0; i < amplitudes.length; i++) {
      final angle = i * segmentAngle - 3.14159 / 2;
      final amplitude = amplitudes[i];
      final radius = baseRadius + (amplitude * 15);
      
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    
    path.close();
    canvas.drawPath(path, paint);
  }
  
  double cos(double angle) => 
      (angle * 180 / 3.14159).abs() < 90 ? 
      _cos(angle) : _cos(angle);
  
  double sin(double angle) => _sin(angle);
  
  double _cos(double radians) {
    const pi = 3.14159265359;
    radians = radians % (2 * pi);
    if (radians < 0) radians += 2 * pi;
    
    // Taylor series approximation
    double result = 1.0;
    double term = 1.0;
    for (int i = 1; i <= 10; i++) {
      term *= -radians * radians / ((2 * i - 1) * (2 * i));
      result += term;
    }
    return result;
  }
  
  double _sin(double radians) {
    const pi = 3.14159265359;
    radians = radians % (2 * pi);
    
    double result = radians;
    double term = radians;
    for (int i = 1; i <= 10; i++) {
      term *= -radians * radians / ((2 * i) * (2 * i + 1));
      result += term;
    }
    return result;
  }
  
  @override
  bool shouldRepaint(_CircularWaveformPainter oldDelegate) {
    return oldDelegate.amplitudes != amplitudes;
  }
}
