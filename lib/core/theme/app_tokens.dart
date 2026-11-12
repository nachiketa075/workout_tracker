import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Centralized mobile-first design tokens for spacing, radii, shadows,
/// and responsive horizontal padding.
abstract final class AppTokens {
  // ---------------------------------------------------------------------------
  // Spacing Scale (4 / 8 / 12 / 16 / 24 rhythm)
  // ---------------------------------------------------------------------------
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 20.0;
  static const double space2xl = 24.0;
  static const double space3xl = 32.0;

  static const double horizontalPadding = 16.0;
  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(16, 12, 16, 28);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets compactCardPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 14);

  /// Responsive page padding optimized for Android phones first while remaining
  /// comfortable on larger tablet or desktop viewports.
  static EdgeInsets responsivePagePadding(
    BuildContext context, {
    double top = 12,
    double bottom = 28,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 900
        ? 40.0
        : width >= 600
            ? 24.0
            : horizontalPadding;
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  // ---------------------------------------------------------------------------
  // Corner Radii (14-20px cards & smooth controls)
  // ---------------------------------------------------------------------------
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double radiusPill = 999.0;

  // ---------------------------------------------------------------------------
  // Touch Targets
  // ---------------------------------------------------------------------------
  static const double buttonHeight = 50.0;
  static const double minTouchTarget = 48.0;

  // ---------------------------------------------------------------------------
  // Soft Diffused Elevation Shadows
  // ---------------------------------------------------------------------------
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: AppColors.shadowColor,
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get subtleShadow => [
        BoxShadow(
          color: AppColors.shadowColor,
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get navBarShadow => [
        BoxShadow(
          color: AppColors.shadowColor,
          blurRadius: 14,
          offset: const Offset(0, -3),
        ),
      ];
}
