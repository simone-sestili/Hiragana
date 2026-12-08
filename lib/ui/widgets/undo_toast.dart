import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/constants/app_colors.dart';

/// An undo toast with circular animated countdown indicator.
///
/// Shows a dark toast with purple accent color, featuring:
/// - Circular progress indicator with countdown
/// - Message text
/// - UNDO button
/// - Slide-in animation
class UndoToast extends StatefulWidget {
  final String message;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;
  final Duration duration;
  final Color? accentColor;

  const UndoToast({
    super.key,
    required this.message,
    required this.onUndo,
    required this.onDismiss,
    this.duration = const Duration(seconds: 5),
    this.accentColor,
  });

  /// Show the undo toast as an overlay
  static void show(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
    required VoidCallback onDismiss,
    Color? accentColor,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: 80,
        left: 16,
        right: 16,
        child: UndoToast(
          message: message,
          onUndo: () {
            onUndo();
            entry.remove();
          },
          onDismiss: () {
            onDismiss();
            entry.remove();
          },
          accentColor: accentColor,
        ),
      ),
    );

    overlay.insert(entry);
  }

  @override
  State<UndoToast> createState() => _UndoToastState();
}

class _UndoToastState extends State<UndoToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    _controller.forward().then((_) {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = widget.accentColor ?? AppColors.primaryLight;

    return Material(
      color: Colors.transparent,
      child:
          Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceContainerHighDark
                      : const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Circular progress countdown
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return CircularProgressIndicator(
                                value: 1 - _controller.value,
                                strokeWidth: 3,
                                backgroundColor: accentColor.withValues(
                                  alpha: 0.1,
                                ),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  accentColor,
                                ),
                              );
                            },
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final seconds =
                                (widget.duration.inSeconds *
                                        (1 - _controller.value))
                                    .ceil();
                            return Text(
                              '$seconds',
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TextStyle(
                          color: isDark ? AppColors.white : AppColors.offWhite,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onUndo,
                      style: TextButton.styleFrom(
                        foregroundColor: accentColor,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text(
                        'UNDO',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 1, end: 0, curve: Curves.easeOutCubic),
    );
  }
}
