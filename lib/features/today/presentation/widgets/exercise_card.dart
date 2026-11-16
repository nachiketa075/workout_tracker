import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/exercise_history_comparison.dart';
import '../../../workouts/domain/models/progression_suggestion.dart';
import '../../../workouts/presentation/widgets/intensity_chip.dart';

/// Clean light elevated exercise card with clear hierarchy:
/// 01 index pill (+ OPTIONAL / intensity tags) -> Exercise title, sets × reps &
/// muscle targets -> Set status footer,
/// plus compact hairline-separated comparison info when provided.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.index,
    required this.exercise,
    this.comparison,
    this.onTap,
    this.loggedSetCount = 0,
  });

  final int index;
  final Exercise exercise;
  final ExerciseHistoryComparison? comparison;
  final VoidCallback? onTap;
  final int loggedSetCount;

  /// e.g. '3 Sets × 6–10 Reps'; optional exercises are marked as a suggestion.
  static String _prescriptionLabel(Exercise exercise) {
    final sets = exercise.sets!;
    final label = '$sets ${sets == 1 ? 'Set' : 'Sets'} × ${exercise.reps} Reps';
    return exercise.isOptional ? 'Suggested: $label' : label;
  }

  Color _getSuggestionColor(ProgressionTrend trend) {
    switch (trend) {
      case ProgressionTrend.increase:
        return AppColors.success;
      case ProgressionTrend.maintain:
        return AppColors.primary;
      case ProgressionTrend.reduce:
        return AppColors.warning;
      case ProgressionTrend.none:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLoggedSets = loggedSetCount > 0;
    final setLabel = hasLoggedSets
        ? '$loggedSetCount ${loggedSetCount == 1 ? 'set' : 'sets'} logged'
        : 'No sets logged';

    return PremiumCard(
      onTap: onTap,
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: 10),
      padding: AppTokens.compactCardPadding,
      borderColor: hasLoggedSets
          ? AppColors.primary.withAlpha(75)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: Number badge (+ optional tag)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hasLoggedSets
                      ? AppColors.primaryContainer
                      : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Text(
                  index.toString().padLeft(2, '0'),
                  style: AppTypography.labelSmall.copyWith(
                    color:
                        hasLoggedSets ? AppColors.primary : AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (exercise.isOptional) ...[
                const SizedBox(width: AppTokens.spaceSm),
                StatusChip(
                  label: 'OPTIONAL',
                  fontSize: 9.5,
                  letterSpacing: 0.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  color: AppColors.textSecondary,
                  backgroundColor: AppColors.surfaceElevated,
                ),
              ],
              if (exercise.intensity != null) ...[
                const SizedBox(width: AppTokens.spaceSm),
                IntensityChip(intensity: exercise.intensity!),
              ],
            ],
          ),
          const SizedBox(height: 10),

          // Exercise Title + Target Muscle + Forward Arrow
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: AppTypography.titleMedium,
                    ),
                    if (exercise.hasPrescription) ...[
                      const SizedBox(height: 2),
                      Text(
                        _prescriptionLabel(exercise),
                        style: AppTypography.labelMedium.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                    if (exercise.intensityNote != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        exercise.intensityNote!,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.warning,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    if (exercise.primaryMuscles.isEmpty)
                      Text(
                        exercise.targetMuscle,
                        style: AppTypography.bodySmall,
                      )
                    else ...[
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'PRIMARY: ',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            TextSpan(
                              text: exercise.primaryMuscles.join(', '),
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (exercise.secondaryMuscles.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'SECONDARY: ',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 10.5,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              TextSpan(
                                text: exercise.secondaryMuscles.join(', '),
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: hasLoggedSets ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Set Logging Status Line
          Row(
            children: [
              if (hasLoggedSets) ...[
                Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: AppColors.success,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                setLabel,
                style: AppTypography.labelMedium.copyWith(
                  color:
                      hasLoggedSets ? AppColors.success : AppColors.textMuted,
                  fontWeight:
                      hasLoggedSets ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),

          // Subtle Comparison Strip when present
          if (comparison != null) ...[
            const SizedBox(height: 10),
            Container(
              height: 1,
              color: AppColors.borderSubtle,
            ),
            const SizedBox(height: 8),
            if (!comparison!.hasLastSession)
              Text(
                'No previous data',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Last: ',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          comparison!.lastSessionSummary,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '2 sessions ago: ',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                          fontSize: 11.5,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          comparison!.hasSecondLastSession
                              ? comparison!.secondLastSessionSummary
                              : 'No second previous session',
                          style: AppTypography.bodySmall.copyWith(
                            color: comparison!.hasSecondLastSession
                                ? AppColors.textSecondary
                                : AppColors.textMuted,
                            fontSize: 11.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comparison!.suggestion.formatted,
                    style: AppTypography.labelSmall.copyWith(
                      color: _getSuggestionColor(comparison!.suggestion.trend),
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
