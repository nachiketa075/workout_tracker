import 'package:flutter/material.dart';

import '../animations/slide_fade_page_transitions.dart';
import 'app_colors.dart';
import 'app_tokens.dart';
import 'app_typography.dart';
import 'theme_notifier.dart';

/// Central theme configuration for the Workout Tracker application.
///
/// Defaults to a clean, elevated light theme with blue accents; switches to a
/// monochrome grayscale theme when [ThemeNotifier.isBlackAndWhite] is enabled.
abstract final class AppTheme {
  static ThemeData get currentTheme => _buildTheme();

  /// Preserved getter name for existing widget tests and callers.
  static ThemeData get darkTheme => _buildTheme();

  static ThemeData _buildTheme() {
    final isBw = ThemeNotifier.instance.isBlackAndWhite;

    final colorScheme = isBw
        ? ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            primaryContainer: AppColors.primaryContainer,
            onPrimaryContainer: AppColors.primaryLight,
            secondary: AppColors.secondary,
            onSecondary: const Color(0xFF0A0A0A),
            secondaryContainer: AppColors.secondaryContainer,
            onSecondaryContainer: AppColors.secondary,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
            outline: AppColors.border,
            outlineVariant: AppColors.borderSubtle,
            error: AppColors.error,
            onError: const Color(0xFF0A0A0A),
          )
        : ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            primaryContainer: AppColors.primaryContainer,
            onPrimaryContainer: AppColors.primary,
            secondary: AppColors.secondary,
            onSecondary: Colors.white,
            secondaryContainer: AppColors.secondaryContainer,
            onSecondaryContainer: AppColors.secondary,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
            outline: AppColors.border,
            outlineVariant: AppColors.borderSubtle,
            error: AppColors.error,
            onError: Colors.white,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: isBw ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: colorScheme,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const SlideFadePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppTokens.horizontalPadding,
        titleTextStyle: AppTypography.headlineMedium,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primaryContainer,
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: AppColors.primary, size: 22);
          }
          return IconThemeData(color: AppColors.textMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppTypography.labelSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.1,
            );
          }
          return AppTypography.labelSmall.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
            fontSize: 11,
            letterSpacing: 0.1,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(AppTokens.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isBw
            ? AppColors.surfaceHighlight
            : AppColors.textPrimary,
        contentTextStyle: AppTypography.bodyMedium.copyWith(
          color: isBw ? AppColors.textPrimary : Colors.white,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXl),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
