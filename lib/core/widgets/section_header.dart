import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Consistent section header displaying a title and optional trailing text or widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailingText,
    this.trailingWidget,
    this.useMicroLabel = false,
    this.padding = const EdgeInsets.only(bottom: AppTokens.spaceMd),
  });

  final String title;
  final String? trailingText;
  final Widget? trailingWidget;
  final bool useMicroLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: useMicroLabel
                  ? AppTypography.sectionLabel
                  : AppTypography.sectionTitle,
            ),
          ),
          if (trailingWidget != null) ...[
            const SizedBox(width: AppTokens.spaceSm),
            Flexible(child: trailingWidget!),
          ] else if (trailingText != null) ...[
            const SizedBox(width: AppTokens.spaceSm),
            Flexible(
              child: Text(
                trailingText!,
                textAlign: TextAlign.end,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
