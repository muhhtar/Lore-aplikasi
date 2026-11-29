import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// Tema terang & gelap aplikasi Lore.
///
/// Judul memakai font serif (Lora), isi memakai sans-serif (Inter).
/// Radius besar (16–24) sesuai wireframe.
abstract final class AppTheme {
  /// Radius sudut standar komponen.
  static const radiusSmall = 12.0;
  static const radiusMedium = 16.0;
  static const radiusLarge = 24.0;

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: AppColors.backgroundLight,
        surface: AppColors.cardLight,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        textPrimary: AppColors.textLight,
        textSecondary: AppColors.textSecondaryLight,
        cardElevation: 0,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: AppColors.backgroundDark,
        surface: AppColors.surfaceDark,
        primary: AppColors.primaryDark,
        onPrimary: AppColors.backgroundDark,
        textPrimary: AppColors.textDark,
        textSecondary: AppColors.textSecondaryDark,
        cardElevation: 0,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color primary,
    required Color onPrimary,
    required Color textPrimary,
    required Color textSecondary,
    required double cardElevation,
  }) {
    final isLight = brightness == Brightness.light;

    // Base: sans-serif (Inter) untuk isi.
    final sansTheme = isLight
        ? GoogleFonts.interTextTheme(ThemeData.light().textTheme)
        : GoogleFonts.interTextTheme(ThemeData.dark().textTheme);

    // Judul: serif (Lora).
    final textTheme = sansTheme.copyWith(
      displayLarge: GoogleFonts.lora(textStyle: sansTheme.displayLarge),
      displayMedium: GoogleFonts.lora(textStyle: sansTheme.displayMedium),
      displaySmall: GoogleFonts.lora(textStyle: sansTheme.displaySmall),
      headlineLarge: GoogleFonts.lora(textStyle: sansTheme.headlineLarge),
      headlineMedium: GoogleFonts.lora(textStyle: sansTheme.headlineMedium),
      headlineSmall: GoogleFonts.lora(textStyle: sansTheme.headlineSmall),
      titleLarge: GoogleFonts.lora(textStyle: sansTheme.titleLarge),
      titleMedium: GoogleFonts.lora(textStyle: sansTheme.titleMedium),
    ).apply(bodyColor: textPrimary, displayColor: textPrimary);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: isLight ? AppColors.sage : AppColors.sageDark,
      onPrimaryContainer: isLight ? AppColors.onSage : AppColors.onSageDark,
      secondary: isLight ? AppColors.sage : AppColors.sageDark,
      onSecondary: isLight ? AppColors.onSage : AppColors.onSageDark,
      tertiary: isLight ? AppColors.capsule : AppColors.capsule,
      onTertiary: Colors.white,
      error: AppColors.error,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      surfaceContainerLowest: isLight ? Colors.white : surface,
      surfaceContainerLow: surface,
      surfaceContainer: isLight ? surface : AppColors.surfaceElevatedDark,
      surfaceContainerHigh: isLight ? surface : AppColors.surfaceElevatedDark,
      surfaceContainerHighest:
          isLight ? surface : AppColors.surfaceElevatedDark,
      outline: textSecondary.withValues(alpha: 0.4),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: cardElevation,
        margin: EdgeInsets.zero,
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const RoundedRectangleBorder(
            // Radius penuh (pill).
            borderRadius: BorderRadius.all(Radius.circular(26)),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: BorderSide(color: primary, width: 1.4),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(26)),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: primary, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        side: BorderSide.none,
        selectedColor: isLight ? AppColors.sage : AppColors.sageDark,
        backgroundColor: colorScheme.surfaceContainerLow,
        labelStyle: textTheme.labelMedium,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: colorScheme.surface,
        indicatorColor: primary.withValues(alpha: isLight ? 0.14 : 0.22),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: background),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge),
          ),
        ),
      ),
    );
  }
}
