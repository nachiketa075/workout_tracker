import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../data/achievement_repository.dart';
import '../../data/in_memory_achievement_repository.dart';
import '../../domain/models/achievement.dart';

/// Detail screen showing the full immutable chronological PR timeline for a
/// single exercise, keeping earlier PRs visible alongside the latest PR.
class ExercisePrHistoryScreen extends StatelessWidget {
  ExercisePrHistoryScreen({
    super.key,
    required this.exerciseName,
    AchievementRepository? repository,
  }) : repository = repository ?? InMemoryAchievementRepository.instance;

  final String exerciseName;
  final AchievementRepository repository;

  @override
  Widget build(BuildContext context) {
    final records = repository.getAchievementsForExercise(exerciseName);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        safeAreaBottom: true,
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTokens.subtleShadow,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      child: InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (records.isNotEmpty)
                    StatusChip(
                      label:
                          '${records.length} ${records.length == 1 ? 'record' : 'records'}',
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryContainer,
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              ScreenTopHeader(
                eyebrow: 'PR HISTORY',
                title: exerciseName,
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (records.isEmpty)
                const EmptyStateView(
                  icon: Icons.emoji_events_outlined,
                  title: 'No PR history yet',
                  message:
                      'Complete sessions beating a prior baseline to build PR history for this exercise.',
                )
              else
                for (var i = 0; i < records.length; i++)
                  _ExercisePrTimelineCard(
                    achievement: records[i],
                    isLatest: i == 0,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExercisePrTimelineCard extends StatelessWidget {
  const _ExercisePrTimelineCard({
    required this.achievement,
    required this.isLatest,
  });

  final Achievement achievement;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      padding: AppTokens.cardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(
                label: isLatest ? 'NEW PR' : 'Previous PR',
                color: isLatest ? AppColors.success : AppColors.textSecondary,
                backgroundColor: isLatest
                    ? AppColors.successContainer
                    : AppColors.surfaceElevated,
                showBorder: !isLatest,
              ),
              StatusChip(
                label: achievement.type.label,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryContainer,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm + 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  achievement.performanceSummary,
                  style: AppTypography.titleLarge.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Text(
                achievement.formattedDate,
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            'Previous: ${achievement.previousBest}',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
