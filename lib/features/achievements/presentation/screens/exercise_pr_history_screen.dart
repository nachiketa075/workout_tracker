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
import '../widgets/pr_type_badge.dart';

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
                subtitle: 'Every personal record, newest first',
                title: exerciseName,
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (records.isEmpty)
                const EmptyStateView(
                  icon: Icons.emoji_events_outlined,
                  title: 'No PR history yet',
                  message:
                      'Beat this exercise’s previous best weight, reps or set '
                      'volume in a completed workout to start its PR history.',
                )
              else
                for (var i = 0; i < records.length; i++)
                  _ExercisePrTimelineCard(
                    achievement: records[i],
                    isLatest: i == 0,
                    isLast: i == records.length - 1,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One milestone on the timeline: a dot and rail on the left, then the
/// date, the record and the previous best. The newest record is highlighted.
class _ExercisePrTimelineCard extends StatelessWidget {
  const _ExercisePrTimelineCard({
    required this.achievement,
    required this.isLatest,
    required this.isLast,
  });

  final Achievement achievement;
  final bool isLatest;
  final bool isLast;

  static const double _railWidth = 22;
  static const double _dotSize = 12;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _railWidth,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  width: _dotSize,
                  height: _dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLatest ? AppColors.success : AppColors.surface,
                    border: Border.all(
                      color: isLatest ? AppColors.success : AppColors.border,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: AppColors.border),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: PremiumCard(
              hasShadow: true,
              margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
              padding: AppTokens.compactCardPadding,
              borderRadius: AppTokens.radiusLg,
              borderColor: isLatest ? AppColors.success.withAlpha(110) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          achievement.formattedDate,
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceSm),
                      StatusChip(
                        label: isLatest ? 'NEW PR' : 'Previous PR',
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        color: isLatest
                            ? AppColors.onPrimary
                            : AppColors.textSecondary,
                        backgroundColor: isLatest
                            ? AppColors.success
                            : AppColors.surfaceElevated,
                        showBorder: !isLatest,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    achievement.performanceSummary,
                    style: AppTypography.metricValue.copyWith(fontSize: 21),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    runSpacing: AppTokens.spaceXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PrTypeBadge(type: achievement.type),
                      Text(
                        'Previous: ${achievement.previousBest}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
