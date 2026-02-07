import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Hiragana Theme Configuration
/// 
/// Design philosophy:
/// - AMOLED black as default for battery efficiency and premium feel
/// - Indigo accent for intellectual, calm aesthetic
/// - Material 3 foundation with custom refinements
/// - 120Hz-ready animations
abstract final class AppTheme {
  // ══════════════════════════════════════════════════════════════════════════
  // DARK THEME (Default - AMOLED Black)
  // ══════════════════════════════════════════════════════════════════════════
  
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    
    // Color Scheme
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.black,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.primaryLighter,
      secondary: AppColors.primaryLighter,
      onSecondary: AppColors.black,
      secondaryContainer: AppColors.surfaceContainerHighDark,
      onSecondaryContainer: AppColors.primaryLighter,
      tertiary: AppColors.info,
      onTertiary: AppColors.black,
      tertiaryContainer: AppColors.surfaceContainerHighDark,
      onTertiaryContainer: AppColors.info,
      error: AppColors.error,
      onError: AppColors.black,
      errorContainer: Color(0xFF93000A),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: AppColors.black,
      onSurface: AppColors.white,
      surfaceContainerLowest: AppColors.black,
      surfaceContainerLow: AppColors.surfaceDark,
      surfaceContainer: AppColors.surfaceContainerDark,
      surfaceContainerHigh: AppColors.surfaceContainerHighDark,
      surfaceContainerHighest: AppColors.surfaceContainerHighestDark,
      onSurfaceVariant: AppColors.mediumGray,
      outline: AppColors.darkGray,
      outlineVariant: AppColors.surfaceContainerHighestDark,
      shadow: AppColors.black,
      scrim: AppColors.black,
      inverseSurface: AppColors.white,
      onInverseSurface: AppColors.black,
      inversePrimary: AppColors.primary,
    ),
    
    // Scaffold
    scaffoldBackgroundColor: AppColors.black,
    
    // App Bar
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.black,
      foregroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        color: AppColors.white,
      ),
    ),
    
    // Bottom Navigation
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceContainerDark,
      selectedItemColor: AppColors.primaryLight,
      unselectedItemColor: AppColors.mediumGray,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: AppTypography.labelSmall,
      unselectedLabelStyle: AppTypography.labelSmall,
    ),
    
    // Navigation Bar (Material 3)
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surfaceContainerDark,
      indicatorColor: AppColors.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.primaryLight, size: 24);
        }
        return const IconThemeData(color: AppColors.mediumGray, size: 24);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppTypography.labelSmall.copyWith(color: AppColors.primaryLight);
        }
        return AppTypography.labelSmall.copyWith(color: AppColors.mediumGray);
      }),
      elevation: 0,
      height: 80,
    ),
    
    // Cards
    cardTheme: CardThemeData(
      color: AppColors.surfaceContainerDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    
    // Elevated Buttons
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.black,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: AppTypography.labelLarge,
      ),
    ),
    
    // Filled Buttons
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.black,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: AppTypography.labelLarge,
      ),
    ),
    
    // Outlined Buttons
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryLight,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        side: const BorderSide(color: AppColors.primaryLight, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: AppTypography.labelLarge,
      ),
    ),
    
    // Text Buttons
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryLight,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppTypography.labelLarge,
      ),
    ),
    
    // Icon Buttons
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.white,
        highlightColor: AppColors.primaryLight.withValues(alpha: 0.1),
      ),
    ),
    
    // Floating Action Button
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryLight,
      foregroundColor: AppColors.black,
      elevation: 4,
      highlightElevation: 8,
      shape: CircleBorder(),
    ),
    
    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceContainerHighDark,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      labelStyle: AppTypography.bodyMedium.copyWith(color: AppColors.mediumGray),
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.darkGray),
      errorStyle: AppTypography.bodySmall.copyWith(color: AppColors.error),
    ),
    
    // Chips
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceContainerHighDark,
      selectedColor: AppColors.primaryContainer,
      disabledColor: AppColors.surfaceContainerDark,
      labelStyle: AppTypography.labelMedium.copyWith(color: AppColors.white),
      secondaryLabelStyle: AppTypography.labelMedium.copyWith(color: AppColors.primaryLight),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    
    // Dialogs
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceContainerHighDark,
      elevation: 16,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titleTextStyle: AppTypography.headlineSmall.copyWith(color: AppColors.white),
      contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.white),
    ),
    
    // Bottom Sheet
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceContainerDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      dragHandleColor: AppColors.darkGray,
      dragHandleSize: Size(32, 4),
      showDragHandle: true,
    ),
    
    // Snack Bar
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceContainerHighestDark,
      contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 4,
    ),
    
    // Divider
    dividerTheme: const DividerThemeData(
      color: AppColors.surfaceContainerHighestDark,
      thickness: 1,
      space: 1,
    ),
    
    // List Tile
    listTileTheme: ListTileThemeData(
      tileColor: Colors.transparent,
      selectedTileColor: AppColors.primaryContainer.withValues(alpha: 0.3),
      iconColor: AppColors.mediumGray,
      textColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      titleTextStyle: AppTypography.bodyLarge.copyWith(color: AppColors.white),
      subtitleTextStyle: AppTypography.bodySmall.copyWith(color: AppColors.mediumGray),
    ),
    
    // Switch
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primaryLight;
        }
        return AppColors.mediumGray;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primaryContainer;
        }
        return AppColors.surfaceContainerHighestDark;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        return Colors.transparent;
      }),
    ),
    
    // Slider
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primaryLight,
      inactiveTrackColor: AppColors.surfaceContainerHighestDark,
      thumbColor: AppColors.primaryLight,
      overlayColor: AppColors.primaryLight.withValues(alpha: 0.2),
      valueIndicatorColor: AppColors.primaryContainer,
      valueIndicatorTextStyle: AppTypography.labelMedium.copyWith(color: AppColors.white),
    ),
    
    // Progress Indicator
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primaryLight,
      linearTrackColor: AppColors.surfaceContainerHighestDark,
      circularTrackColor: AppColors.surfaceContainerHighestDark,
    ),
    
    // Text Theme
    textTheme: TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: AppColors.white),
      displayMedium: AppTypography.displayMedium.copyWith(color: AppColors.white),
      displaySmall: AppTypography.displaySmall.copyWith(color: AppColors.white),
      headlineLarge: AppTypography.headlineLarge.copyWith(color: AppColors.white),
      headlineMedium: AppTypography.headlineMedium.copyWith(color: AppColors.white),
      headlineSmall: AppTypography.headlineSmall.copyWith(color: AppColors.white),
      titleLarge: AppTypography.titleLarge.copyWith(color: AppColors.white),
      titleMedium: AppTypography.titleMedium.copyWith(color: AppColors.white),
      titleSmall: AppTypography.titleSmall.copyWith(color: AppColors.white),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: AppColors.white),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: AppColors.white),
      bodySmall: AppTypography.bodySmall.copyWith(color: AppColors.mediumGray),
      labelLarge: AppTypography.labelLarge.copyWith(color: AppColors.white),
      labelMedium: AppTypography.labelMedium.copyWith(color: AppColors.white),
      labelSmall: AppTypography.labelSmall.copyWith(color: AppColors.mediumGray),
    ),
    
    // Icon Theme
    iconTheme: const IconThemeData(
      color: AppColors.white,
      size: 24,
    ),
    
    // Primary Icon Theme
    primaryIconTheme: const IconThemeData(
      color: AppColors.black,
      size: 24,
    ),
    
    // Page Transitions
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    
    // Splash Factory (for ink effects)
    splashFactory: InkSparkle.splashFactory,
    
    // Visual Density
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
  
  // ══════════════════════════════════════════════════════════════════════════
  // LIGHT THEME
  // ══════════════════════════════════════════════════════════════════════════
  
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.primaryLighter,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.primaryDark,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.primaryLighter,
      onSecondaryContainer: AppColors.primaryDark,
      tertiary: AppColors.info,
      onTertiary: AppColors.white,
      error: AppColors.error,
      onError: AppColors.white,
      surface: AppColors.offWhite,
      onSurface: AppColors.black,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.offWhite,
      surfaceContainer: Color(0xFFF5F5F5),
      surfaceContainerHigh: Color(0xFFEEEEEE),
      surfaceContainerHighest: Color(0xFFE0E0E0),
      onSurfaceVariant: AppColors.darkGray,
      outline: AppColors.mediumGray,
      outlineVariant: AppColors.lightGray,
      shadow: AppColors.black,
      scrim: AppColors.black,
      inverseSurface: AppColors.surfaceContainerHighestDark,
      onInverseSurface: AppColors.white,
      inversePrimary: AppColors.primaryLight,
    ),
    
    scaffoldBackgroundColor: AppColors.offWhite,
    
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.offWhite,
      foregroundColor: AppColors.black,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.offWhite,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        color: AppColors.black,
      ),
    ),
    
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.lightGray.withValues(alpha: 0.5)),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: AppTypography.labelLarge,
      ),
    ),
    
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lightGray),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lightGray),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: AppTypography.bodyMedium.copyWith(color: AppColors.darkGray),
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.mediumGray),
    ),
    
    textTheme: TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: AppColors.black),
      displayMedium: AppTypography.displayMedium.copyWith(color: AppColors.black),
      displaySmall: AppTypography.displaySmall.copyWith(color: AppColors.black),
      headlineLarge: AppTypography.headlineLarge.copyWith(color: AppColors.black),
      headlineMedium: AppTypography.headlineMedium.copyWith(color: AppColors.black),
      headlineSmall: AppTypography.headlineSmall.copyWith(color: AppColors.black),
      titleLarge: AppTypography.titleLarge.copyWith(color: AppColors.black),
      titleMedium: AppTypography.titleMedium.copyWith(color: AppColors.black),
      titleSmall: AppTypography.titleSmall.copyWith(color: AppColors.black),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: AppColors.black),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: AppColors.black),
      bodySmall: AppTypography.bodySmall.copyWith(color: AppColors.darkGray),
      labelLarge: AppTypography.labelLarge.copyWith(color: AppColors.black),
      labelMedium: AppTypography.labelMedium.copyWith(color: AppColors.black),
      labelSmall: AppTypography.labelSmall.copyWith(color: AppColors.darkGray),
    ),
    
    iconTheme: const IconThemeData(
      color: AppColors.black,
      size: 24,
    ),
    
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
