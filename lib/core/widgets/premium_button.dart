import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

enum PremiumButtonVariant {
  primary,
  secondary,
  completed,
}

/// Consistent full-width action button with clean contrast across
/// Light (blue primary) and Black & White grayscale modes.
class PremiumButton extends StatelessWidget {
  const PremiumButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = PremiumButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PremiumButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color fgColor;
    final BorderSide? borderSide;

    switch (variant) {
      case PremiumButtonVariant.primary:
        bgColor = AppColors.primary;
        fgColor = AppColors.onPrimary;
        borderSide = null;
      case PremiumButtonVariant.secondary:
        bgColor = AppColors.surface;
        fgColor = AppColors.textPrimary;
        borderSide = BorderSide(color: AppColors.border);
      case PremiumButtonVariant.completed:
        bgColor = AppColors.successContainer;
        fgColor = AppColors.success;
        borderSide = BorderSide(color: AppColors.success.withAlpha(80));
    }

    final style = ElevatedButton.styleFrom(
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      elevation: 0,
      minimumSize: const Size.fromHeight(AppTokens.buttonHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: 14,
      ),
      side: borderSide,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
    );

    if (icon != null) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: style,
      );
    }

    return ElevatedButton(
      onPressed: onPressed,
      style: style,
      child: Text(label),
    );
  }
}
