import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Compact status pill/tag badge used for counts, optional indicators, and status labels.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.borderColor,
    this.showBorder = false,
    this.icon,
    this.fontSize = 11.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.borderRadius = AppTokens.radiusSm,
    this.letterSpacing = 0.1,
  });

  final String label;
  final Color? color;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showBorder;
  final IconData? icon;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.primary;
    final bg = backgroundColor ?? AppColors.primaryContainer;
    final border = borderColor ?? AppColors.border;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder ? Border.all(color: border) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              letterSpacing: letterSpacing,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
