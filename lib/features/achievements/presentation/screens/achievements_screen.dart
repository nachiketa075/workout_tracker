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
import 'exercise_pr_history_screen.dart';

/// Displays chronological Personal Record achievements achieved across
/// completed workouts. Tapping a record opens that exercise's full PR timeline.
class AchievementsScreen extends StatelessWidget {
  AchievementsScreen({
    super.key,
    AchievementRepository? repository,
  }) : repository = repository ?? InMemoryAchievementRepository.instance;

  final AchievementRepository repository;

  @override
  Widget build(BuildContext context) {
    final achievements = repository.getAllAchievements();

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
                  if (achievements.isNotEmpty)
                    StatusChip(
                      label:
                          '${achievements.length} ${achievements.length == 1 ? 'PR' : 'PRs'}',
                      icon: Icons.emoji_events_outlined,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryContainer,
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              const ScreenTopHeader(
                eyebrow: 'ACHIEVEMENTS',
                title: 'Personal Records',
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (achievements.isEmpty)
                const EmptyStateView(
                  icon: Icons.emoji_events_outlined,
                  title: 'No personal records yet',
                  message:
                      'Complete a workout exceeding your previous best weight, reps, or set volume to unlock a Personal Record.',
                )
              else
                for (final achievement in achievements)
                  _AchievementCard(
                    achievement: achievement,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ExercisePrHistoryScreen(
                            exerciseName: achievement.exerciseName,
                            repository: repository,
                          ),
                        ),
                      );
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.achievement,
    required this.onTap,
  });

  final Achievement achievement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      padding: AppTokens.cardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'PERSONAL RECORD',
                  style: AppTypography.sectionLabel.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              StatusChip(
                label: achievement.type.label,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryContainer,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            achievement.exerciseName,
            style: AppTypography.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            achievement.performanceSummary,
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Container(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppTokens.spaceSm),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppTokens.spaceMd,
                  runSpacing: AppTokens.spaceXs,
                  children: [
                    Text(
                      achievement.formattedDate,
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Previous: ${achievement.previousBest}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
