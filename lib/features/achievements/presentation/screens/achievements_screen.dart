import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../data/achievement_repository.dart';
import '../../data/in_memory_achievement_repository.dart';
import '../../domain/models/achievement.dart';
import '../widgets/pr_type_badge.dart';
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

    // Records arrive newest first; group consecutive records by their date
    // so each day's milestones sit under one heading (order unchanged).
    final days = <List<Achievement>>[];
    for (final achievement in achievements) {
      if (days.isEmpty ||
          days.last.first.formattedDate != achievement.formattedDate) {
        days.add([achievement]);
      } else {
        days.last.add(achievement);
      }
    }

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
                subtitle: 'Milestones earned in your completed workouts',
                title: 'Personal Records',
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (achievements.isEmpty)
                const _NoRecordsYet()
              else
                for (var d = 0; d < days.length; d++) ...[
                  SectionHeader(
                    title: days[d].first.formattedDate,
                    useMicroLabel: true,
                    padding: EdgeInsets.only(
                      top: d == 0 ? 0 : AppTokens.spaceMd,
                      bottom: AppTokens.spaceSm,
                    ),
                  ),
                  for (final achievement in days[d])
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
            ],
          ),
        ),
      ),
    );
  }
}

/// One record: exercise, type, the achieved set and the previous best.
/// The date is shown by the day heading above the card.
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
      margin: const EdgeInsets.only(bottom: AppTokens.spaceSm),
      padding: AppTokens.compactCardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'PERSONAL RECORD',
                  style: AppTypography.sectionLabel.copyWith(fontSize: 10),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              PrTypeBadge(type: achievement.type),
            ],
          ),
          const SizedBox(height: 6),
          Text(achievement.exerciseName, style: AppTypography.titleMedium),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  achievement.performanceSummary,
                  style: AppTypography.metricValue.copyWith(fontSize: 21),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Previous: ${achievement.previousBest}',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Shown until the first personal record is earned.
class _NoRecordsYet extends StatelessWidget {
  const _NoRecordsYet();

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceXl,
        vertical: AppTokens.space2xl,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            ),
            child: Icon(
              Icons.emoji_events_outlined,
              size: 26,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            'No personal records yet',
            textAlign: TextAlign.center,
            style: AppTypography.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Complete a workout exceeding your previous best weight, reps, or '
            'set volume to unlock a Personal Record.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              for (final type in AchievementType.values)
                PrTypeBadge(type: type),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            'Records are checked automatically when you tap Complete Workout '
            'on the Today tab.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
