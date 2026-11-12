import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Shared mobile top header for primary screens with clean hierarchy.
class ScreenTopHeader extends StatelessWidget {
  const ScreenTopHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: AppTypography.sectionLabel.copyWith(
                  color: AppColors.primary,
                  letterSpacing: 1.0,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppTokens.spaceXs + 2),
                Text(
                  subtitle!,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                title,
                style: AppTypography.displayMedium,
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppTokens.spaceMd),
          trailing!,
        ],
      ],
    );
  }
}
