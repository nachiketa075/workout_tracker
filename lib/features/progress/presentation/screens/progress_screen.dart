import 'package:flutter/material.dart';

import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/presentation/screens/achievements_screen.dart';
import '../../../bodyweight/domain/bodyweight_stats.dart';
import '../../../bodyweight/presentation/screens/bodyweight_history_screen.dart';
import '../../../today/data/in_memory_bodyweight_repository.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../domain/services/training_analytics.dart';
import '../widgets/training_analytics_section.dart';

/// Progress screen featuring future analytics placeholder and entry to
/// chronological Personal Record Achievements.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Future<void> _openBodyweight() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const BodyweightHistoryScreen()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final analytics = TrainingAnalytics.from(
      InMemoryWorkoutSessionRepository.instance.getAllSessions(),
    );
    final prCount = InMemoryAchievementRepository.instance
        .getAllAchievements()
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTopHeader(eyebrow: 'PROGRESS', title: 'Progress'),
              const SizedBox(height: AppTokens.spaceXl),
              FadeSlideIn(
                child: PremiumCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => AchievementsScreen()),
                    );
                  },
                  hasShadow: true,
                  padding: AppTokens.cardPadding,
                  borderRadius: AppTokens.radiusLg,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusMd,
                          ),
                        ),
                        child: Icon(
                          Icons.emoji_events_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Records',
                              style: AppTypography.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'View chronological PR milestones by exercise.',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceSm),
                      StatusChip(
                        label: '$prCount',
                        color: AppColors.primary,
                        backgroundColor: AppColors.primaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              FadeSlideIn(
                index: 1,
                child: _BodyweightCard(onTap: _openBodyweight),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              if (analytics.isEmpty)
                const EmptyStateView(
                  icon: Icons.trending_up_rounded,
                  title: 'Analytics preview',
                  message: 'Progress analytics will appear here.',
                )
              else ...[
                const SizedBox(height: AppTokens.spaceSm),
                TrainingAnalyticsSection(analytics: analytics),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Latest bodyweight with its 30-day change; opens the bodyweight history.
class _BodyweightCard extends StatelessWidget {
  const _BodyweightCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final all = InMemoryBodyweightRepository.instance.getAllEntries();
    final month = BodyweightStats.forRange(all, BodyweightRange.month);
    final subtitle = all.isEmpty
        ? 'Log your weight on the Today tab to track it here.'
        : month.change == null
        ? 'Latest check-in'
        : '${BodyweightStats.formatChange(month.change)} in the last 30 days';

    return PremiumCard(
      onTap: onTap,
      hasShadow: true,
      padding: AppTokens.cardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
            child: Icon(
              Icons.monitor_weight_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bodyweight', style: AppTypography.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          if (all.isNotEmpty)
            StatusChip(
              label: BodyweightStats.formatKg(all.last.weightKg),
              color: AppColors.primary,
              backgroundColor: AppColors.primaryContainer,
            ),
        ],
      ),
    );
  }
}
