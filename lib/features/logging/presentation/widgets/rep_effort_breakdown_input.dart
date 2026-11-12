import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/workout_set.dart';

/// Shared decoration builder for compact numeric logging inputs across screens
/// and bottom sheets.
InputDecoration buildLoggingNumericDecoration({String? suffix}) {
  return InputDecoration(
    hintText: '0',
    hintStyle: AppTypography.metricValue.copyWith(
      color: AppColors.textMuted,
    ),
    suffixText: suffix,
    suffixStyle: AppTypography.labelMedium.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w700,
    ),
    filled: true,
    fillColor: AppColors.surfaceElevated,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 12,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: AppColors.borderSubtle),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: AppColors.borderSubtle),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(
        color: AppColors.primary,
        width: 1.5,
      ),
    ),
  );
}

/// Three-bucket per-rep effort breakdown input widget (`Easy`, `Medium`, `Hard`)
/// with live validation status showing whether counts match `totalReps`.
class RepEffortBreakdownInput extends StatelessWidget {
  const RepEffortBreakdownInput({
    super.key,
    required this.easyController,
    required this.mediumController,
    required this.hardController,
    required this.totalReps,
    this.onChanged,
    this.validationError,
    this.easyFieldKey,
    this.mediumFieldKey,
    this.hardFieldKey,
  });

  final TextEditingController easyController;
  final TextEditingController mediumController;
  final TextEditingController hardController;
  final int totalReps;
  final VoidCallback? onChanged;
  final String? validationError;
  final Key? easyFieldKey;
  final Key? mediumFieldKey;
  final Key? hardFieldKey;

  int _parseInt(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final easy = _parseInt(easyController);
    final medium = _parseInt(mediumController);
    final hard = _parseInt(hardController);
    final sum = easy + medium + hard;
    final hasRepsTarget = totalReps > 0;
    final isMatch = hasRepsTarget && sum == totalReps;

    final Color statusColor;
    final Color statusBg;
    final String statusText;

    if (!hasRepsTarget) {
      statusColor = AppColors.textSecondary;
      statusBg = AppColors.surfaceElevated;
      statusText = 'Total: $sum / 0 reps';
    } else if (isMatch) {
      statusColor = AppColors.success;
      statusBg = AppColors.successContainer;
      statusText = 'Total: $sum / $totalReps reps ✓';
    } else {
      statusColor = AppColors.error;
      statusBg = AppColors.errorContainer;
      statusText = 'Total: $sum / $totalReps reps';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Rep Effort',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: _RepBucketField(
                fieldKey: easyFieldKey,
                label: 'Easy',
                dotColor: AppColors.success,
                controller: easyController,
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: _RepBucketField(
                fieldKey: mediumFieldKey,
                label: 'Medium',
                dotColor: AppColors.primary,
                controller: mediumController,
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: _RepBucketField(
                fieldKey: hardFieldKey,
                label: 'Hard',
                dotColor: AppColors.warning,
                controller: hardController,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
        if (validationError != null) ...[
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            validationError!,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (hasRepsTarget && !isMatch) ...[
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            WorkoutSet.validateEffortBreakdown(
                  totalReps: totalReps,
                  easyReps: easy,
                  mediumReps: medium,
                  hardReps: hard,
                ) ??
                '',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _RepBucketField extends StatelessWidget {
  const _RepBucketField({
    this.fieldKey,
    required this.label,
    required this.dotColor,
    required this.controller,
    this.onChanged,
  });

  final Key? fieldKey;
  final String label;
  final Color dotColor;
  final TextEditingController controller;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TextField(
          key: fieldKey,
          controller: controller,
          onChanged: (_) => onChanged?.call(),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: AppTypography.metricValue,
          decoration: buildLoggingNumericDecoration(),
        ),
      ],
    );
  }
}
