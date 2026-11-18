import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/models/workout_set.dart';
import 'set_details.dart';

/// Compact elevated card displaying a single logged set:
/// SET N badge -> weight × total reps -> Easy/Medium/Hard breakdown + actions.
class LoggedSetCard extends StatelessWidget {
  const LoggedSetCard({
    super.key,
    required this.setIndex,
    required this.workoutSet,
    required this.onEdit,
    required this.onDelete,
  });

  final int setIndex;
  final WorkoutSet workoutSet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _formatWeight(double weight) {
    if (weight % 1 == 0) {
      return weight.toInt().toString();
    }
    return weight.toString();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onEdit,
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: 10),
      padding: AppTokens.compactCardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              StatusChip(
                label: 'SET $setIndex',
                fontSize: 10.5,
                letterSpacing: 0.4,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
              ),
              if (workoutSet.isDropSet) ...[
                const SizedBox(width: 6),
                const DropSetBadge(),
              ],
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${_formatWeight(workoutSet.weightKg)} kg',
                      style: AppTypography.titleMedium.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Text(
                        '×',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      '${workoutSet.reps} reps',
                      style: AppTypography.titleMedium.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (equipmentNote(workoutSet) case final note?) ...[
            const SizedBox(height: 6),
            Text(
              note,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _EffortCountBadge(
                label: 'Easy ${workoutSet.easyReps}',
                color: AppColors.success,
              ),
              _EffortCountBadge(
                label: 'Medium ${workoutSet.mediumReps}',
                color: AppColors.primary,
              ),
              _EffortCountBadge(
                label: 'Hard ${workoutSet.hardReps}',
                color: AppColors.warning,
              ),
            ],
          ),
          // A drop set's drops belong to this one set.
          if (workoutSet.drops.isNotEmpty) ...[
            const SizedBox(height: 6),
            DropStagesSummary(set: workoutSet),
            const SizedBox(height: 6),
            Text(
              'Drop set volume: ${formatKg(workoutSet.volume)} kg',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Tooltip(
                message: 'Edit Set',
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      'Edit',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Delete Set',
                child: InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      'Delete',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EffortCountBadge extends StatelessWidget {
  const _EffortCountBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
