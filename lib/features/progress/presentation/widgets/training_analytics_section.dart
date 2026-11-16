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
import 'progress_metric_tile.dart';

/// Streak, workouts this week and 30-day volume as three headline tiles.
class TrainingOverview extends StatelessWidget {
  const TrainingOverview({super.key, required this.analytics});

  final TrainingAnalytics analytics;

  /// `195k kg` → `195k`; the unit is shown separately and smaller.
  static String _kgNumber(double kg) =>
      HistoryFormats.compactKg(kg).replaceFirst(RegExp(r' kg$'), '');

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _tiles(
        context,
        tileWidth: (constraints.maxWidth - 2 * AppTokens.spaceSm) / 3,
      ),
    );
  }

  Widget _tiles(BuildContext context, {required double tileWidth}) {
    final showIcons = ['Day streak', 'This week', '30 days'].every(
      (label) => ProgressMetricTile.fitsIcon(
        context,
        tileWidth: tileWidth,
        label: label,
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ProgressMetricTile(
              showIcon: showIcons,
              icon: Icons.local_fire_department_rounded,
              label: 'Day streak',
              value: AnimatedCount(
                value: analytics.currentStreak.toDouble(),
                format: (v) => '${v.round()}',
              ),
              caption: 'Best ${analytics.longestStreak}',
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: ProgressMetricTile(
              showIcon: showIcons,
              icon: Icons.event_available_rounded,
              label: 'This week',
              value: AnimatedCount(
                value: analytics.workoutsThisWeek.toDouble(),
                format: (v) => '${v.round()}',
              ),
              caption: 'workouts',
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: ProgressMetricTile(
              showIcon: showIcons,
              icon: Icons.fitness_center_rounded,
              label: '30 days',
              value: AnimatedCount(
                value: analytics.volumeLast30Days,
                format: _kgNumber,
              ),
              unit: 'kg',
              caption: '${analytics.workoutsLast30Days} workouts',
            ),
          ),
        ],
      ),
    );
  }
}

/// Weekly volume chart and top strength gains for the Progress tab.
class TrainingAnalyticsSection extends StatelessWidget {
  const TrainingAnalyticsSection({super.key, required this.analytics});

  final TrainingAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Weekly volume'),
        FadeSlideIn(index: 3, child: _WeeklyVolumeCard(weeks: analytics.weeks)),
        const SizedBox(height: AppTokens.space2xl),
        const SectionHeader(title: 'Top strength gains'),
        FadeSlideIn(index: 4, child: _TopGainsCard(gains: analytics.topGains)),
      ],
    );
  }
}

/// Short explanatory line at the top of a chart card.
class _CardCaption extends StatelessWidget {
  const _CardCaption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTypography.bodySmall.copyWith(
        color: AppColors.textMuted,
        fontSize: 12,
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
    final maxVolume = weeks.fold<double>(
      0,
      (m, w) => w.volume > m ? w.volume : m,
    );
    final labelStyle = AppTypography.labelSmall.copyWith(
      fontSize: 10.5,
      color: AppColors.textMuted,
    );
    final current = weeks.length - 1;

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: _CardCaption(
                  'Total kg lifted (weight × reps) each week, Monday to Sunday.',
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              _Legend(color: AppColors.primary, label: 'This week'),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLg),
          SizedBox(
            height: _barArea + 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < weeks.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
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
                                  fontWeight: i == current
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: i == current
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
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
                                    : i == current
                                    ? AppColors.primary
                                    : AppColors.primary.withAlpha(110),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                  bottom: Radius.circular(2),
                                ),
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
          // Baseline the bars stand on.
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < weeks.length; i++)
                Expanded(
                  child: i == current
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'This wk',
                            style: labelStyle.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Text(
                              HistoryFormats.months[weeks[i].weekStart.month -
                                  1],
                              style: labelStyle.copyWith(fontSize: 10),
                            ),
                            Text(
                              '${weeks[i].weekStart.day}',
                              style: labelStyle.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTypography.labelSmall),
      ],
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
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.insights_rounded, size: 20, color: AppColors.textMuted),
            const SizedBox(width: AppTokens.spaceMd),
            Expanded(
              child: Text(
                'Train the same exercise at least twice with weight to see your strength gains here.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final muted = AppTypography.bodySmall.copyWith(color: AppColors.textMuted);
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardCaption(
            'Best estimated one-rep max (Est. 1RM): first vs latest session '
            'in the last 8 weeks. Exercises that improved, biggest gain first.',
          ),
          const SizedBox(height: AppTokens.spaceSm),
          for (var i = 0; i < gains.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.borderSubtle),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gains[i].exerciseName,
                          style: AppTypography.labelLarge.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text.rich(
                          TextSpan(
                            style: muted,
                            children: [
                              const TextSpan(text: 'Est. 1RM '),
                              TextSpan(
                                text: _kg(gains[i].first1RM),
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              TextSpan(
                                text: '${_kg(gains[i].latest1RM)} kg',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusChip(
                        label: ExerciseProgressCalculator.formatPercent(
                          gains[i].changePercent,
                        ),
                        icon: Icons.trending_up_rounded,
                        color: AppColors.success,
                        backgroundColor: AppColors.successContainer,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${gains[i].sessions} sessions',
                        style: muted.copyWith(fontSize: 11),
                      ),
                    ],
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
