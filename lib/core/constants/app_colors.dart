import 'package:flutter/material.dart';

/// Hiragana color palette
/// 
/// Design rationale:
/// - Primary: Indigo-based palette (#4B4090) for calm, intellectual feel
/// - AMOLED black (#000000) as default dark theme for battery efficiency
/// - Semantic colors for clear status communication
abstract final class AppColors {
  // ══════════════════════════════════════════════════════════════════════════
  // PRIMARY PALETTE - Indigo family
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Primary brand color - Deep indigo
  static const Color primary = Color(0xFF4B4090);
  
  /// Primary light variant for dark mode accents
  static const Color primaryLight = Color(0xFF7B6FC0);
  
  /// Primary lighter variant for subtle highlights
  static const Color primaryLighter = Color(0xFFA9A0D8);
  
  /// Primary dark variant for light mode
  static const Color primaryDark = Color(0xFF2E2660);
  
  /// Primary surface tint
  static const Color primaryContainer = Color(0xFF1A1540);
  
  // ══════════════════════════════════════════════════════════════════════════
  // NEUTRAL PALETTE
  // ══════════════════════════════════════════════════════════════════════════
  
  /// True AMOLED black
  static const Color black = Color(0xFF000000);
  
  /// Surface dark - slightly elevated from black
  static const Color surfaceDark = Color(0xFF0A0A0A);
  
  /// Surface container dark
  static const Color surfaceContainerDark = Color(0xFF121212);
  
  /// Surface container high dark
  static const Color surfaceContainerHighDark = Color(0xFF1E1E1E);
  
  /// Surface container highest dark
  static const Color surfaceContainerHighestDark = Color(0xFF2A2A2A);
  
  /// Pure white
  static const Color white = Color(0xFFFFFFFF);
  
  /// Off-white for light mode surfaces
  static const Color offWhite = Color(0xFFFAFAFA);
  
  /// Light gray for borders and dividers
  static const Color lightGray = Color(0xFFE0E0E0);
  
  /// Medium gray for secondary text
  static const Color mediumGray = Color(0xFF9E9E9E);
  
  /// Dark gray for muted elements
  static const Color darkGray = Color(0xFF616161);
  
  // ══════════════════════════════════════════════════════════════════════════
  // SEMANTIC COLORS
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Success - Calm green
  static const Color success = Color(0xFF4CAF50);
  
  /// Warning - Muted amber
  static const Color warning = Color(0xFFFFB74D);
  
  /// Error - Soft red
  static const Color error = Color(0xFFE57373);
  
  /// Info - Light blue
  static const Color info = Color(0xFF64B5F6);
  
  // ══════════════════════════════════════════════════════════════════════════
  // RECORDING STATES
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Recording active color
  static const Color recordingActive = Color(0xFFE53935);
  
  /// Recording idle pulse color
  static const Color recordingIdle = Color(0xFF7B6FC0);
  
  /// Transcription in progress
  static const Color transcribing = Color(0xFF42A5F5);
  
  // ══════════════════════════════════════════════════════════════════════════
  // BLOCK STATES
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Raw text block indicator
  static const Color blockRaw = Color(0xFF78909C);
  
  /// Simplified text block indicator
  static const Color blockSimplified = Color(0xFF81C784);
  
  /// Block processing indicator
  static const Color blockProcessing = Color(0xFFFFD54F);
  
  // ══════════════════════════════════════════════════════════════════════════
  // GRADIENTS
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Primary gradient for buttons and accents
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  /// Subtle gradient for cards in dark mode
  static const LinearGradient cardGradientDark = LinearGradient(
    colors: [surfaceContainerDark, surfaceContainerHighDark],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  /// Recording pulse gradient
  static const RadialGradient recordingPulseGradient = RadialGradient(
    colors: [
      Color(0x40E53935),
      Color(0x00E53935),
    ],
  );
}
