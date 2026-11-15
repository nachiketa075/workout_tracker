import 'package:flutter/material.dart';

import '../../../../core/animations/animated_count.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../history/presentation/screens/history_screen.dart'
    show HistoryFormats;
import '../../domain/services/exercise_progress_calculator.dart';
import '../../domain/services/training_analytics.dart';

/// Streak, weekly volume and top strength gains for the Progress tab.
class TrainingAnalyticsSection extends StatelessWidget {
  const TrainingAnalyticsSection({super.key, required this.analytics});

  final TrainingAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          index: 2,
          child: Row(
            children: [
              _StatTile(
                icon: Icons.local_fire_department_rounded,
                label: 'Day streak',
                value: analytics.currentStreak.toDouble(),
                format: (v) => '${v.round()}',
                caption: 'Best ${analytics.longestStreak}',
              ),
              const SizedBox(width: AppTokens.spaceSm),
              _StatTile(
                icon: Icons.event_available_rounded,
                label: 'This week',
                value: analytics.workoutsThisWeek.toDouble(),
                format: (v) => '${v.round()}',
                caption: 'workouts',
              ),
              const SizedBox(width: AppTokens.spaceSm),
              _StatTile(
                icon: Icons.fitness_center_rounded,
                label: 'Last 30 days',
                value: analytics.volumeLast30Days,
                format: HistoryFormats.compactKg,
                caption: '${analytics.workoutsLast30Days} workouts',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceXl),
        const SectionHeader(title: 'Weekly volume'),
        FadeSlideIn(index: 3, child: _WeeklyVolumeCard(weeks: analytics.weeks)),
        const SizedBox(height: AppTokens.spaceXl),
        const SectionHeader(title: 'Top strength gains'),
        FadeSlideIn(
          index: 4,
          child: _TopGainsCard(gains: analytics.topGains),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.format,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final double value;
  final String Function(double) format;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PremiumCard(
        hasShadow: true,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCount(
                value: value,
                format: format,
                style: AppTypography.metricValue.copyWith(fontSize: 20),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar per week; bars grow in one after another and the current week is
/// drawn in the solid accent color.
class _WeeklyVolumeCard extends StatelessWidget {
  const _WeeklyVolumeCard({required this.weeks});

  final List<WeeklyVolume> weeks;

  static const double _barArea = 120;

  String _short(double kg) {
    if (kg <= 0) return '';
    if (kg >= 1000) {
      final k = kg / 1000;
      return '${k >= 10 ? k.round() : k.toStringAsFixed(1)}k';
    }
    return kg.round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final maxVolume = weeks.fold<double>(0, (m, w) => w.volume > m ? w.volume : m);
    final labelStyle = AppTypography.labelSmall.copyWith(
      fontSize: 10,
      color: AppColors.textMuted,
    );

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _barArea + 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < weeks.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: maxVolume > 0 ? weeks[i].volume / maxVolume : 0,
                        ),
                        duration: Duration(milliseconds: 650 + 60 * i),
                        curve: Interval(
                          60 * i / (650 + 60 * i),
                          1,
                          curve: Curves.easeOutCubic,
                        ),
                        builder: (context, f, _) => Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _short(weeks[i].volume),
                                style: labelStyle.copyWith(
                                  fontWeight: i == weeks.length - 1
                                      ? FontWeight.w800
                                      : null,
                                  color: i == weeks.length - 1
                                      ? AppColors.primary
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: (_barArea * f).clamp(
                                weeks[i].volume > 0 ? 4.0 : 2.0,
                                _barArea,
                              ),
                              decoration: BoxDecoration(
                                color: weeks[i].volume <= 0
                                    ? AppColors.surfaceHighlight
                                    : i == weeks.length - 1
                                        ? AppColors.primary
                                        : AppColors.primary.withAlpha(110),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < weeks.length; i++)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      i == weeks.length - 1
                          ? 'This wk'
                          : '${HistoryFormats.months[weeks[i].weekStart.month - 1]} ${weeks[i].weekStart.day}',
                      style: labelStyle,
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

class _TopGainsCard extends StatelessWidget {
  const _TopGainsCard({required this.gains});

  final List<StrengthGain> gains;

  String _kg(double v) => '${v.round()}';

  @override
  Widget build(BuildContext context) {
    if (gains.isEmpty) {
      return PremiumCard(
        hasShadow: true,
        padding: const EdgeInsets.all(16),
        child: Text(
          'Train the same exercise at least twice with weight to see your strength gains here.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
        ),
      );
    }
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          for (var i = 0; i < gains.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.borderSubtle),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gains[i].exerciseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelLarge.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Est. 1RM ${_kg(gains[i].first1RM)} → ${_kg(gains[i].latest1RM)} kg · ${gains[i].sessions} sessions',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  StatusChip(
                    label: ExerciseProgressCalculator.formatPercent(
                      gains[i].changePercent,
                    ),
                    icon: Icons.trending_up_rounded,
                    color: AppColors.success,
                    backgroundColor: AppColors.successContainer,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
