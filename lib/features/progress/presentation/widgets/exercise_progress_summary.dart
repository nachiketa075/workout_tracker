import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/exercise_progress_data.dart';
import '../../domain/services/exercise_progress_calculator.dart';

/// Compact performance summary displayed beneath the exercise progress graph.
class ExerciseProgressSummary extends StatelessWidget {
  const ExerciseProgressSummary({
    super.key,
    required this.summary,
    required this.hasTrendComparison,
  });

  final ExerciseProgressSummaryData summary;
  final bool hasTrendComparison;

  @override
  Widget build(BuildContext context) {
    final strengthPercent = summary.strengthChangePercent;
    final bestWeight = summary.bestWeightKg;
    final bestSet = summary.bestSet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasTrendComparison)
          _StrengthHighlightRow(strengthChangePercent: strengthPercent),
        if (hasTrendComparison) const SizedBox(height: AppTokens.spaceMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final tiles = <Widget>[
              if (hasTrendComparison) ...[
                _MetricTile(
                  label: 'Volume Change',
                  value: ExerciseProgressCalculator.formatPercent(
                    summary.volumeChangePercent,
                  ),
                  valueColor: _trendColor(summary.volumeChangePercent),
                ),
                _MetricTile(
                  label: 'Weight Change',
                  value: ExerciseProgressCalculator.formatPercent(
                    summary.weightChangePercent,
                  ),
                  valueColor: _trendColor(summary.weightChangePercent),
                ),
                _MetricTile(
                  label: 'Rep Change',
                  value: ExerciseProgressCalculator.formatPercent(
                    summary.repChangePercent,
                  ),
                  valueColor: _trendColor(summary.repChangePercent),
                ),
              ],
              _MetricTile(
                label: 'Best Weight',
                value: bestWeight != null
                    ? '${SetProgressPoint.formatWeight(bestWeight)} kg'
                    : '--',
              ),
              _MetricTile(
                label: 'Best Set',
                value: bestSet != null
                    ? '${SetProgressPoint.formatWeight(bestSet.weightKg)} kg × ${bestSet.reps}'
                    : '--',
              ),
            ];

            final spacing = AppTokens.spaceSm;
            final tileWidth = constraints.maxWidth >= 220
                ? (constraints.maxWidth - spacing) / 2.0
                : constraints.maxWidth;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final tile in tiles)
                  SizedBox(width: tileWidth, child: tile),
              ],
            );
          },
        ),
      ],
    );
  }

  static Color _trendColor(double? percent) {
    if (percent == null || percent.abs() < 0.05) {
      return AppColors.textPrimary;
    }
    return percent > 0 ? AppColors.success : AppColors.error;
  }
}

class _StrengthHighlightRow extends StatelessWidget {
  const _StrengthHighlightRow({
    required this.strengthChangePercent,
  });

  final double? strengthChangePercent;

  @override
  Widget build(BuildContext context) {
    final value = strengthChangePercent;
    final formatted = ExerciseProgressCalculator.formatPercent(value);

    final Color fgColor;
    final Color bgColor;
    final IconData icon;

    if (value == null || value.abs() < 0.05) {
      fgColor = AppColors.textSecondary;
      bgColor = AppColors.surfaceElevated;
      icon = Icons.trending_flat_rounded;
    } else if (value > 0) {
      fgColor = AppColors.success;
      bgColor = AppColors.successContainer;
      icon = Icons.trending_up_rounded;
    } else {
      fgColor = AppColors.error;
      bgColor = AppColors.errorContainer;
      icon = Icons.trending_down_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm + 2,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: fgColor.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$formatted Strength',
                  style: AppTypography.titleSmall.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Estimated 1RM progression (oldest vs latest)',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleMedium.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
