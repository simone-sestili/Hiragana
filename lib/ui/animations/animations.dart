import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Breathing animation for the idle microphone button.
/// 
/// Creates a calm, subtle pulsing effect that draws attention
/// without being distracting.
class BreathingAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double minScale;
  final double maxScale;
  final bool isActive;
  
  const BreathingAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2000),
    this.minScale = 0.95,
    this.maxScale = 1.0,
    this.isActive = true,
  });
  
  @override
  State<BreathingAnimation> createState() => _BreathingAnimationState();
}

class _BreathingAnimationState extends State<BreathingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    
    _scaleAnimation = Tween<double>(
      begin: widget.minScale,
      end: widget.maxScale,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
    
    if (widget.isActive) {
      _controller.repeat(reverse: true);
    }
  }
  
  @override
  void didUpdateWidget(BreathingAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0;
      }
    }
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Pulsing ring animation for recording state.
class PulseRingAnimation extends StatefulWidget {
  final double size;
  final Color color;
  final int ringCount;
  final Duration duration;
  final bool isActive;
  
  const PulseRingAnimation({
    super.key,
    required this.size,
    required this.color,
    this.ringCount = 3,
    this.duration = const Duration(milliseconds: 1500),
    this.isActive = true,
  });
  
  @override
  State<PulseRingAnimation> createState() => _PulseRingAnimationState();
}

class _PulseRingAnimationState extends State<PulseRingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    
    if (widget.isActive) {
      _controller.repeat();
    }
  }
  
  @override
  void didUpdateWidget(PulseRingAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller.repeat();
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _PulseRingPainter(
              progress: _controller.value,
              color: widget.color,
              ringCount: widget.ringCount,
            ),
          );
        },
      ),
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final int ringCount;
  
  _PulseRingPainter({
    required this.progress,
    required this.color,
    required this.ringCount,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;
    
    for (var i = 0; i < ringCount; i++) {
      final ringProgress = (progress + i / ringCount) % 1.0;
      final radius = maxRadius * ringProgress;
      final opacity = (1.0 - ringProgress).clamp(0.0, 1.0);
      
      final paint = Paint()
        ..color = color.withValues(alpha: opacity * 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      
      canvas.drawCircle(center, radius, paint);
    }
  }
  
  @override
  bool shouldRepaint(_PulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Waveform visualization for audio recording.
class WaveformAnimation extends StatelessWidget {
  final List<double> amplitudes;
  final double height;
  final Color color;
  final Color backgroundColor;
  final int barCount;
  final double barWidth;
  final double barSpacing;
  
  const WaveformAnimation({
    super.key,
    required this.amplitudes,
    this.height = 60,
    required this.color,
    this.backgroundColor = Colors.transparent,
    this.barCount = 40,
    this.barWidth = 3,
    this.barSpacing = 2,
  });
  
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _WaveformPainter(
          amplitudes: amplitudes,
          color: color,
          backgroundColor: backgroundColor,
          barCount: barCount,
          barWidth: barWidth,
          barSpacing: barSpacing,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  final Color backgroundColor;
  final int barCount;
  final double barWidth;
  final double barSpacing;
  
  _WaveformPainter({
    required this.amplitudes,
    required this.color,
    required this.backgroundColor,
    required this.barCount,
    required this.barWidth,
    required this.barSpacing,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round;
    
    final bgPaint = Paint()
      ..color = backgroundColor;
    
    final centerY = size.height / 2;
    final totalBarWidth = barWidth + barSpacing;
    final startX = (size.width - (barCount * totalBarWidth)) / 2;
    
    for (var i = 0; i < barCount; i++) {
      final amplitudeIndex = amplitudes.isEmpty
          ? 0
          : ((i / barCount) * amplitudes.length).floor().clamp(0, amplitudes.length - 1);
      
      final amplitude = amplitudes.isEmpty ? 0.1 : amplitudes[amplitudeIndex];
      final barHeight = math.max(4, amplitude * size.height * 0.8);
      
      final x = startX + (i * totalBarWidth);
      final y1 = centerY - barHeight / 2;
      final y2 = centerY + barHeight / 2;
      
      // Draw background bar
      if (backgroundColor != Colors.transparent) {
        canvas.drawLine(
          Offset(x, centerY - size.height / 2 + 2),
          Offset(x, centerY + size.height / 2 - 2),
          bgPaint..strokeWidth = barWidth,
        );
      }
      
      // Draw amplitude bar
      canvas.drawLine(
        Offset(x, y1),
        Offset(x, y2),
        paint..strokeWidth = barWidth,
      );
    }
  }
  
  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) {
    return oldDelegate.amplitudes != amplitudes;
  }
}

/// Shimmer loading effect for cards and text.
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color highlightColor;
  final Duration duration;
  
  const ShimmerEffect({
    super.key,
    required this.child,
    required this.baseColor,
    required this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
  });
  
  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: [
                (_controller.value - 0.3).clamp(0.0, 1.0),
                _controller.value,
                (_controller.value + 0.3).clamp(0.0, 1.0),
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Staggered fade-in animation for lists.
class StaggeredFadeIn extends StatelessWidget {
  final int index;
  final Duration delay;
  final Duration duration;
  final Widget child;
  
  const StaggeredFadeIn({
    super.key,
    required this.index,
    this.delay = const Duration(milliseconds: 50),
    this.duration = const Duration(milliseconds: 300),
    required this.child,
  });
  
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Scale tap feedback animation.
class ScaleTapAnimation extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final Duration duration;
  
  const ScaleTapAnimation({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.95,
    this.duration = const Duration(milliseconds: 100),
  });
  
  @override
  State<ScaleTapAnimation> createState() => _ScaleTapAnimationState();
}

class _ScaleTapAnimationState extends State<ScaleTapAnimation> {
  bool _isPressed = false;
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? widget.scaleDown : 1.0,
        duration: widget.duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
