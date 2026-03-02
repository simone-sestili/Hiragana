import 'dart:math' as math;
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
    this.size = 150,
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
    
    // Smooth the amplitudes with multiple passes of weighted moving average
    final smoothed = _smoothAmplitudes(amplitudes, passes: 3);
    
    final segmentAngle = (2 * math.pi) / smoothed.length;
    
    // Calculate all points on the circle
    final points = <Offset>[];
    for (var i = 0; i < smoothed.length; i++) {
      final angle = i * segmentAngle - math.pi / 2;
      final amplitude = smoothed[i];
      final radius = baseRadius + (amplitude * 15);
      
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      points.add(Offset(x, y));
    }
    
    if (points.length < 2) return;
    
    // Draw smooth closed path using Catmull-Rom → cubic Bézier conversion
    final path = Path();
    path.moveTo(points[0].dx, points[0].dy);
    
    for (var i = 0; i < points.length; i++) {
      final p0 = points[(i - 1 + points.length) % points.length];
      final p1 = points[i];
      final p2 = points[(i + 1) % points.length];
      final p3 = points[(i + 2) % points.length];
      
      // Catmull-Rom to cubic bezier control points
      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
      );
      
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }
    
    canvas.drawPath(path, paint);
  }
  
  /// Smooth amplitudes using weighted moving average (circular buffer)
  List<double> _smoothAmplitudes(List<double> amps, {int passes = 3}) {
    var result = List<double>.from(amps);
    for (var pass = 0; pass < passes; pass++) {
      final smoothed = List<double>.from(result);
      for (var i = 0; i < result.length; i++) {
        final prev = result[(i - 1 + result.length) % result.length];
        final curr = result[i];
        final next = result[(i + 1) % result.length];
        smoothed[i] = (prev + curr * 2 + next) / 4;
      }
      result = smoothed;
    }
    return result;
  }
  
  @override
  bool shouldRepaint(_CircularWaveformPainter oldDelegate) {
    return oldDelegate.amplitudes != amplitudes;
  }
}
