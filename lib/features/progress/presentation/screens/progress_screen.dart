import 'package:flutter/material.dart';

import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/presentation/screens/achievements_screen.dart';
import '../../../bodyweight/domain/bodyweight_stats.dart';
import '../../../bodyweight/presentation/screens/bodyweight_history_screen.dart';
import '../../../today/data/in_memory_bodyweight_repository.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/data/workout_schedule.dart';
import '../../domain/services/training_analytics.dart';
import '../widgets/progress_metric_tile.dart';
import '../widgets/training_analytics_section.dart';

/// Progress tab: training overview, personal records and bodyweight, weekly
/// volume and top strength gains.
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

  void _openRecords() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => AchievementsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final analytics = TrainingAnalytics.from(
      InMemoryWorkoutSessionRepository.instance.getAllSessions(),
      restWeekdays: WorkoutSchedule.restWeekdays,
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
              const ScreenTopHeader(
                eyebrow: 'PROGRESS',
                subtitle: 'Training trends and records',
                title: 'Progress',
              ),
              const SizedBox(height: AppTokens.spaceXl),

              // Headline numbers first.
              if (!analytics.isEmpty) ...[
                FadeSlideIn(child: TrainingOverview(analytics: analytics)),
                const SizedBox(height: AppTokens.spaceSm),
              ],
              FadeSlideIn(
                index: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) => _recordsRow(
                    context,
                    prCount: prCount,
                    tileWidth: (constraints.maxWidth - AppTokens.spaceSm) / 2,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space2xl),

              if (analytics.isEmpty)
                const FadeSlideIn(index: 2, child: _NoProgressYet())
              else
                TrainingAnalyticsSection(analytics: analytics),
            ],
          ),
        ),
      ),
    );
  }

  /// Personal records and bodyweight side by side.
  Widget _recordsRow(
    BuildContext context, {
    required int prCount,
    required double tileWidth,
  }) {
    final showIcons = ['Personal Records', 'Bodyweight'].every(
      (label) => ProgressMetricTile.fitsIcon(
        context,
        tileWidth: tileWidth,
        label: label,
        hasChevron: true,
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ProgressMetricTile(
              showIcon: showIcons,
              icon: Icons.emoji_events_outlined,
              label: 'Personal Records',
              value: Text('$prCount'),
              caption: 'View milestones by exercise',
              onTap: _openRecords,
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: _BodyweightTile(onTap: _openBodyweight, showIcon: showIcons),
          ),
        ],
      ),
    );
  }
}

/// Latest bodyweight with its 30-day change; opens the bodyweight history.
class _BodyweightTile extends StatelessWidget {
  const _BodyweightTile({required this.onTap, required this.showIcon});

  final VoidCallback onTap;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final all = InMemoryBodyweightRepository.instance.getAllEntries();
    final month = BodyweightStats.forRange(all, BodyweightRange.month);
    final caption = all.isEmpty
        ? 'Log your weight on the Today tab to track it here.'
        : month.change == null
        ? 'Latest check-in'
        : '${BodyweightStats.formatChange(month.change)} in the last 30 days';

    final Widget value;
    if (all.isEmpty) {
      value = Text('—', style: TextStyle(color: AppColors.textMuted));
    } else {
      // One text ("71.5 kg") with the unit drawn smaller.
      final kg = BodyweightStats.formatKg(all.last.weightKg);
      final number = kg.replaceFirst(RegExp(r' kg$'), '');
      value = Text.rich(
        TextSpan(
          text: number,
          children: [
            TextSpan(
              text: kg.substring(number.length),
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ProgressMetricTile(
      showIcon: showIcon,
      icon: Icons.monitor_weight_outlined,
      label: 'Bodyweight',
      value: value,
      caption: caption,
      onTap: onTap,
    );
  }
}

/// Shown until the first workout is completed.
class _NoProgressYet extends StatelessWidget {
  const _NoProgressYet();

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
              Icons.trending_up_rounded,
              size: 26,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            'No progress yet',
            textAlign: TextAlign.center,
            style: AppTypography.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Progress analytics will appear here.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            'Complete a workout on the Today tab to see your streak, weekly '
            'volume and strength gains.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
