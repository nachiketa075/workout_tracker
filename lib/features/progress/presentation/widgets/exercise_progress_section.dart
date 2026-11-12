import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/models/exercise_progress_data.dart';
import '../../domain/services/exercise_progress_calculator.dart';
import 'exercise_progress_chart.dart';
import 'exercise_progress_summary.dart';

/// Complete Exercise Progress card section embedded in ExerciseLoggingScreen
/// below Current Sets, showing the last up-to-4 completed sessions or a clean
/// incomplete-history notice without fabricating synthetic workout data.
class ExerciseProgressSection extends StatelessWidget {
  const ExerciseProgressSection({
    super.key,
    required this.data,
  });

  final ExerciseProgressData data;

  @override
  Widget build(BuildContext context) {
    final sessionCount = data.sessions.length;
    final badgeLabel = sessionCount == 0
        ? 'No history'
        : 'Last $sessionCount ${sessionCount == 1 ? 'session' : 'sessions'}';

    final strengthDelta = data.summary.strengthChangePercent;

    return PremiumCard(
      hasShadow: true,
      padding: AppTokens.cardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXERCISE PROGRESS',
                      style: AppTypography.sectionLabel.copyWith(
                        color: AppColors.primary,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      badgeLabel,
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              if (data.hasEnoughHistoryForTrends && strengthDelta != null)
                StatusChip(
                  label:
                      '${ExerciseProgressCalculator.formatPercent(strengthDelta)} Strength',
                  color: strengthDelta.abs() < 0.05
                      ? AppColors.textSecondary
                      : (strengthDelta > 0
                          ? AppColors.success
                          : AppColors.error),
                  backgroundColor: strengthDelta.abs() < 0.05
                      ? AppColors.surfaceElevated
                      : (strengthDelta > 0
                          ? AppColors.successContainer
                          : AppColors.errorContainer),
                )
              else
                StatusChip(
                  label: sessionCount == 1 ? '1 session' : '0 sessions',
                  color: AppColors.textSecondary,
                  backgroundColor: AppColors.surfaceElevated,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          if (data.isEmpty)
            _IncompleteHistoryNotice(
              title: 'Not enough history yet',
              message:
                  'Complete workout sessions with ${data.exerciseName} to unlock set-by-set progression charts and strength comparisons.',
            )
          else ...[
            ExerciseProgressChart(data: data),
            const SizedBox(height: AppTokens.spaceMd),
            if (!data.hasEnoughHistoryForTrends) ...[
              const _IncompleteHistoryNotice(
                title: 'Not enough history yet for trend changes',
                message:
                    'Complete one more session with this exercise to compare strength, volume, weight, and rep changes.',
              ),
              const SizedBox(height: AppTokens.spaceMd),
            ],
            ExerciseProgressSummary(
              summary: data.summary,
              hasTrendComparison: data.hasEnoughHistoryForTrends,
            ),
          ],
        ],
      ),
    );
  }
}

class _IncompleteHistoryNotice extends StatelessWidget {
  const _IncompleteHistoryNotice({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppTokens.compactCardPadding,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Icon(
              Icons.show_chart_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
