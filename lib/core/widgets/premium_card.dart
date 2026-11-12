import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Reusable elevated surface card with subtle gray border, soft shadow,
/// rounded corners (16px), and clean tap ripple feedback.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = AppTokens.cardPadding,
    this.margin,
    this.borderRadius = AppTokens.radiusLg,
    this.elevated = false,
    this.hasShadow = true,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool elevated;
  final bool hasShadow;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ??
        (elevated ? AppColors.surfaceElevated : AppColors.surface);
    final border = borderColor ?? AppColors.border;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: border),
        boxShadow: hasShadow ? AppTokens.subtleShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: radius,
                splashColor: AppColors.primary.withAlpha(18),
                highlightColor: AppColors.primary.withAlpha(10),
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              )
            : Padding(
                padding: padding,
                child: child,
              ),
      ),
    );
  }
}
