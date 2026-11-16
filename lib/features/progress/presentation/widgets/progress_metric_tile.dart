import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';

/// Number-first tile used across the Progress tab: a small label with its
/// icon, a large value, and a muted caption explaining it.
class ProgressMetricTile extends StatelessWidget {
  const ProgressMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    this.caption,
    this.onTap,
    this.showIcon = true,
  });

  final IconData icon;
  final String label;

  /// The headline number (plain or animated text).
  final Widget value;

  /// Smaller unit shown after [value] (e.g. `kg`).
  final String? unit;
  final String? caption;

  /// Opens a detail screen; shows a chevron when set.
  final VoidCallback? onTap;

  /// Hide the small label icon when the tile is too narrow for the full
  /// label (decided by the parent row, see [fitsIcon]).
  final bool showIcon;

  /// Whether a tile [tileWidth] wide has room for the icon next to its
  /// longest [label], so labels are never cut short on narrow phones.
  static bool fitsIcon(
    BuildContext context, {
    required double tileWidth,
    required String label,
    bool hasChevron = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: labelStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    const padding = 12 + 10;
    const icon = 15 + 5;
    final chevron = hasChevron ? 16 : 0;
    return painter.width + padding + icon + chevron + 2 <= tileWidth;
  }

  static TextStyle get labelStyle =>
      AppTypography.labelSmall.copyWith(color: AppColors.textSecondary);

  /// Style for the headline number, shared so all tiles line up.
  static TextStyle get valueStyle =>
      AppTypography.metricValue.copyWith(fontSize: 24, height: 1.1);

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      hasShadow: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showIcon) ...[
                Icon(icon, size: 15, color: AppColors.primary),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle,
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                DefaultTextStyle.merge(style: valueStyle, child: value),
                if (unit != null) ...[
                  const SizedBox(width: 3),
                  Text(
                    unit!,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 11.5,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
