/// Core application constants for Hiragana
/// 
/// These constants define the foundational values used throughout
/// the application, ensuring consistency and easy maintenance.
library;

import 'package:flutter/animation.dart';

/// Application-wide constants
abstract final class AppConstants {
  /// Application name
  static const String appName = 'Hiragana';
  
  /// Application tagline
  static const String tagline = 'Where raw thoughts become clear';
  
  /// Version string
  static const String version = '1.0.0';
  
  /// Maximum recording duration in minutes
  static const int maxRecordingMinutes = 60;
  
  /// Default audio sample rate
  static const int audioSampleRate = 44100;
  
  /// Default audio bit depth
  static const int audioBitDepth = 16;
}

/// Animation duration constants following Material 3 guidelines
abstract final class AnimationDurations {
  /// Extra short duration for micro-interactions
  static const Duration extraShort = Duration(milliseconds: 100);
  
  /// Short duration for quick feedback
  static const Duration short = Duration(milliseconds: 150);
  
  /// Medium duration for standard transitions
  static const Duration medium = Duration(milliseconds: 250);
  
  /// Long duration for complex animations
  static const Duration long = Duration(milliseconds: 350);
  
  /// Extra long for dramatic effects
  static const Duration extraLong = Duration(milliseconds: 500);
}

/// Animation curves for consistent motion design
abstract final class AnimationCurves {
  /// Standard ease out for most interactions
  static final Curve standard = Curves.easeOutCubic;
  
  /// Emphasized curve for important transitions
  static final Curve emphasized = Curves.easeOutExpo;
  
  /// Spring-like curve for playful interactions
  static final Curve spring = Curves.elasticOut;
  
  /// Decelerate for incoming elements
  static final Curve decelerate = Curves.decelerate;
}

/// Storage keys for local persistence
abstract final class StorageKeys {
  static const String settings = 'app_settings';
  static const String themeMode = 'theme_mode';
  static const String selectedProvider = 'selected_provider';
  static const String simplificationStrength = 'simplification_strength';
  static const String languageCode = 'language_code';
  static const String onboardingComplete = 'onboarding_complete';
  static const String azureApiKey = 'azure_api_key';
  static const String azureEndpoint = 'azure_endpoint';
  static const String geminiApiKey = 'gemini_api_key';
}

/// Token cost rates per 1000 tokens (in USD)
abstract final class TokenCostRates {
  /// Azure OpenAI GPT-4 input cost
  static const double azureGpt4Input = 0.03;
  
  /// Azure OpenAI GPT-4 output cost
  static const double azureGpt4Output = 0.06;
  
  /// Azure OpenAI GPT-4o input cost
  static const double azureGpt4oInput = 0.005;
  
  /// Azure OpenAI GPT-4o output cost
  static const double azureGpt4oOutput = 0.015;
  
  /// Google Gemini Pro input cost
  static const double geminiProInput = 0.00025;
  
  /// Google Gemini Pro output cost
  static const double geminiProOutput = 0.0005;
}
