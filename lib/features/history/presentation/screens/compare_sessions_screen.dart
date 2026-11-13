import 'package:flutter/material.dart';

import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/selectable_chip.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/domain/models/achievement.dart';
import '../../../logging/domain/models/workout_set.dart';
import '../../../progress/domain/services/exercise_progress_calculator.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../domain/session_comparison.dart';
import 'history_screen.dart' show HistoryFormats;

/// Compares the latest sessions of one workout routine side by side.
///
/// The user picks a routine (e.g. "Tuesday · Chest + Shoulders") and how many
/// of its most recent sessions to compare; every exercise then shows its best
/// set, volume and change per session.
class CompareSessionsScreen extends StatefulWidget {
  const CompareSessionsScreen({
    super.key,
    this.initialGroupId,
    this.upTo,
    this.initialCount = 3,
  });

  /// Routine to preselect ([WorkoutSession.workoutDayIdentifier]).
  final String? initialGroupId;

  /// Only compare sessions on or before this date (e.g. when opened from a
  /// past session's detail screen).
  final DateTime? upTo;

  /// Number of sessions selected when the screen opens.
  final int initialCount;

  /// Session counts offered as quick choices (plus "All" when more exist).
  static const List<int> countOptions = [2, 3, 4, 5, 6];

  @override
  State<CompareSessionsScreen> createState() => _CompareSessionsScreenState();
}

class _CompareSessionsScreenState extends State<CompareSessionsScreen> {
  late final List<WorkoutRoutineGroup> _groups;
  WorkoutRoutineGroup? _group;
  late int _count;
  _CompareView _view = _CompareView.summary;

  @override
  void initState() {
    super.initState();
    _groups = SessionComparisonService.groupRoutines(
      InMemoryWorkoutSessionRepository.instance.getAllSessions(),
    ).where((g) => _available(g) >= 2).toList();

    if (_groups.isNotEmpty) {
      _group = _groups.firstWhere(
        (g) => g.id == widget.initialGroupId,
        orElse: () => _groups.first,
      );
    }
    _count = widget.initialCount;
    _clampCount();
  }

  /// Sessions of [group] eligible for comparison (respecting [upTo]).
  int _available(WorkoutRoutineGroup group) {
    final upTo = widget.upTo;
    if (upTo == null) return group.sessions.length;
    final limit = DateTime(upTo.year, upTo.month, upTo.day);
    return group.sessions
        .where(
          (s) =>
              !DateTime(s.date.year, s.date.month, s.date.day).isAfter(limit),
        )
        .length;
  }

  void _clampCount() {
    final group = _group;
    if (group == null) return;
    _count = _count.clamp(2, _available(group));
  }

  List<_CountOption> _countOptions(int available) {
    final options = [
      for (final n in CompareSessionsScreen.countOptions)
        if (n <= available) _CountOption(n, '$n'),
    ];
    if (available > CompareSessionsScreen.countOptions.last) {
      options.add(_CountOption(available, 'All ($available)'));
    }
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: BackButton(color: AppColors.textPrimary),
      ),
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'COMPARE',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Compare Sessions',
                style: AppTypography.headlineLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (group == null)
                const EmptyStateView(
                  icon: Icons.compare_arrows_rounded,
                  title: 'Not enough workouts yet',
                  message: 'Complete the same workout at least twice to compare sessions.',
                )
              else
                ..._buildContent(group),
              const SizedBox(height: AppTokens.space2xl),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent(WorkoutRoutineGroup group) {
    final available = _available(group);
    final comparison = SessionComparisonService.compare(
      group: group,
      count: _count,
      upTo: widget.upTo,
    );

    return [
      const SectionHeader(title: 'Workout'),
      PremiumCard(
        hasShadow: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const ValueKey('compare-workout-dropdown'),
            value: group.id,
            isExpanded: true,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            dropdownColor: AppColors.surface,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            items: [
              for (final g in _groups)
                DropdownMenuItem(
                  value: g.id,
                  child: Text(
                    '${g.label}  (${_available(g)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              setState(() {
                _group = _groups.firstWhere((g) => g.id == id);
                _clampCount();
              });
            },
          ),
        ),
      ),
      const SizedBox(height: AppTokens.spaceXl),
      SectionHeader(
        title: 'Sessions to compare',
        trailingText: '$available available',
      ),
      Wrap(
        spacing: AppTokens.spaceSm,
        runSpacing: AppTokens.spaceSm,
        children: [
          for (final option in _countOptions(available))
            SelectableChip(
              label: option.label,
              selected: option.count == _count,
              onTap: () => setState(() => _count = option.count),
            ),
        ],
      ),
      const SizedBox(height: AppTokens.spaceXl),
      const SectionHeader(title: 'View'),
      Wrap(
        spacing: AppTokens.spaceSm,
        runSpacing: AppTokens.spaceSm,
        children: [
          for (final view in _CompareView.values)
            SelectableChip(
              label: view.label,
              icon: view.icon,
              selected: view == _view,
              onTap: () => setState(() => _view = view),
            ),
        ],
      ),
      const SizedBox(height: AppTokens.spaceXl),
      // Cross-fade the whole comparison whenever the routine, the number of
      // sessions or the view changes; cards then rise in one after another.
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: Column(
          key: ValueKey('${group.id}-$_count-${_view.name}'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FadeSlideIn(child: _OverviewCard(comparison: comparison)),
            const SizedBox(height: AppTokens.spaceXl),
            SectionHeader(
              title: _view == _CompareView.summary
                  ? 'Exercises'
                  : 'Exercises · set by set',
            ),
            for (var i = 0; i < comparison.exercises.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.spaceMd),
              FadeSlideIn(
                index: i + 1,
                child: _view == _CompareView.summary
                    ? _ExerciseComparisonCard(
                        comparison: comparison,
                        exercise: comparison.exercises[i],
                      )
                    : _SetBySetCard(
                        comparison: comparison,
                        exercise: comparison.exercises[i],
                      ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _CountOption {
  const _CountOption(this.count, this.label);
  final int count;
  final String label;
}

/// How each exercise is compared: one row per session, or set by set.
enum _CompareView {
  summary('Summary', Icons.view_agenda_outlined),
  sets('Set by set', Icons.grid_on_rounded);

  const _CompareView(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Session-level totals with a bar per session.
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.comparison});

  final SessionComparison comparison;

  @override
  Widget build(BuildContext context) {
    final volumes = comparison.sessionVolumes;
    final maxVolume = volumes.fold<double>(0, (m, v) => v > m ? v : m);
    final change = comparison.volumeChangePercent;

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total volume',
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _ChangeChip(percent: change, suffix: ' overall'),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          for (var i = 0; i < comparison.sessions.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      HistoryFormats.shortDate(comparison.sessions[i].date),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      // Bars grow from empty, each slightly after the last.
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: maxVolume > 0 ? volumes[i] / maxVolume : 0,
                        ),
                        duration: Duration(milliseconds: 700 + 90 * i),
                        curve: Interval(
                          (90 * i) / (700 + 90 * i),
                          1,
                          curve: Curves.easeOutCubic,
                        ),
                        builder: (context, value, _) =>
                            LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: AppColors.surfaceHighlight,
                          color: i == comparison.sessions.length - 1
                              ? AppColors.primary
                              : AppColors.primary.withAlpha(110),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 72,
                    child: Text(
                      HistoryFormats.compactKg(volumes[i]),
                      textAlign: TextAlign.end,
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One exercise: a row per session with best set, volume/reps and change.
class _ExerciseComparisonCard extends StatelessWidget {
  const _ExerciseComparisonCard({
    required this.comparison,
    required this.exercise,
  });

  final SessionComparison comparison;
  final ExerciseComparison exercise;

  @override
  Widget build(BuildContext context) {
    final metricLabel = exercise.isBodyweight ? 'Reps' : 'Volume';
    final headerStyle = AppTypography.labelSmall.copyWith(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w600,
    );

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.exerciseName,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _ChangeChip(percent: exercise.changePercent),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                SizedBox(width: 56, child: Text('Date', style: headerStyle)),
                Expanded(child: Text('Best set', style: headerStyle)),
                SizedBox(
                  width: 72,
                  child: Text(
                    metricLabel,
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
                SizedBox(
                  width: 58,
                  child: Text(
                    'Change',
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < comparison.sessions.length; i++) _row(context, i),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int index) {
    final stats = exercise.perSession[index];
    final date = comparison.sessions[index].date;
    final dateText = '${HistoryFormats.months[date.month - 1]} ${date.day}';
    final isLatest = index == comparison.sessions.length - 1;
    final valueStyle = AppTypography.labelMedium.copyWith(
      fontWeight: isLatest ? FontWeight.w700 : FontWeight.w500,
      color: AppColors.textPrimary,
    );

    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      decoration: BoxDecoration(
        color: isLatest ? AppColors.primaryContainer : null,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              dateText,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              stats == null
                  ? 'Not done'
                  : '${Achievement.formatWeight(stats.bestSet.weightKg)} kg × ${stats.bestSet.reps}'
                        '  · ${stats.setCount} sets',
              style: stats == null
                  ? AppTypography.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic,
                    )
                  : valueStyle,
            ),
          ),
          SizedBox(
            width: 72,
            child: Text(
              stats == null
                  ? '—'
                  : exercise.isBodyweight
                  ? '${stats.totalReps}'
                  : HistoryFormats.compactKg(stats.volume),
              textAlign: TextAlign.end,
              style: valueStyle,
            ),
          ),
          SizedBox(
            width: 58,
            child: Align(
              alignment: Alignment.centerRight,
              child: _DeltaText(percent: exercise.changeFromPrevious(index)),
            ),
          ),
        ],
      ),
    );
  }
}

Color _changeColor(double? percent) {
  if (percent == null || percent.abs() < 0.05) return AppColors.textMuted;
  return percent > 0 ? AppColors.success : AppColors.error;
}

class _DeltaText extends StatelessWidget {
  const _DeltaText({required this.percent});

  final double? percent;

  @override
  Widget build(BuildContext context) {
    final text = ExerciseProgressCalculator.formatPercent(percent);
    return Text(
      percent == null ? '—' : text,
      style: AppTypography.labelSmall.copyWith(
        color: _changeColor(percent),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.percent, this.suffix = ''});

  final double? percent;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final p = percent;
    if (p == null) return const SizedBox.shrink();
    final color = _changeColor(p);
    final icon = p.abs() < 0.05
        ? Icons.trending_flat_rounded
        : p > 0
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;
    return StatusChip(
      label: '${ExerciseProgressCalculator.formatPercent(p)}$suffix',
      icon: icon,
      color: color,
      backgroundColor: p > 0.05
          ? AppColors.successContainer
          : p < -0.05
          ? AppColors.errorContainer
          : AppColors.surfaceHighlight,
    );
  }
}

/// One exercise as a grid: a row per set number and a column per session,
/// so the same set can be compared across sessions (e.g. every "Set 2").
class _SetBySetCard extends StatelessWidget {
  const _SetBySetCard({required this.comparison, required this.exercise});

  final SessionComparison comparison;
  final ExerciseComparison exercise;

  static const double _labelWidth = 44;
  static const double _minCellWidth = 82;

  @override
  Widget build(BuildContext context) {
    final sessions = comparison.sessions;
    final latest = sessions.length - 1;
    final headerStyle = AppTypography.labelSmall.copyWith(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w600,
    );

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.exerciseName,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _ChangeChip(percent: exercise.changePercent),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          LayoutBuilder(
            builder: (context, constraints) {
              // Fill the card when sessions fit; otherwise scroll sideways.
              final fitWidth =
                  (constraints.maxWidth - _labelWidth) / sessions.length;
              final cellWidth =
                  fitWidth >= _minCellWidth ? fitWidth : _minCellWidth;

              Widget cell(int sessionIndex, Widget child) => Container(
                    width: cellWidth,
                    padding: const EdgeInsets.symmetric(
                      vertical: 7,
                      horizontal: 4,
                    ),
                    color: sessionIndex == latest
                        ? AppColors.primaryContainer
                        : null,
                    alignment: Alignment.center,
                    child: child,
                  );

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: session dates.
                    Row(
                      children: [
                        SizedBox(
                          width: _labelWidth,
                          child: Text('Set', style: headerStyle),
                        ),
                        for (var s = 0; s < sessions.length; s++)
                          cell(
                            s,
                            Text(
                              '${HistoryFormats.months[sessions[s].date.month - 1]} ${sessions[s].date.day}',
                              style: headerStyle.copyWith(
                                color: s == latest
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                                fontWeight:
                                    s == latest ? FontWeight.w800 : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    // One row per set number.
                    for (var set = 0; set < exercise.maxSetCount; set++)
                      Row(
                        children: [
                          SizedBox(
                            width: _labelWidth,
                            child: Text(
                              'S${set + 1}',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          for (var s = 0; s < sessions.length; s++)
                            cell(s, _SetCell(
                              set: exercise.setAt(s, set),
                              change: exercise.setChangePercent(s, set),
                              emphasize: s == latest,
                            )),
                        ],
                      ),
                    // Totals per session.
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.borderSubtle),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: _labelWidth,
                            child: Text(
                              exercise.isBodyweight ? 'Reps' : 'Total',
                              style: headerStyle,
                            ),
                          ),
                          for (var s = 0; s < sessions.length; s++)
                            cell(
                              s,
                              Text(
                                exercise.perSession[s] == null
                                    ? '—'
                                    : exercise.isBodyweight
                                        ? '${exercise.perSession[s]!.totalReps}'
                                        : HistoryFormats.compactKg(
                                            exercise.perSession[s]!.volume,
                                          ),
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A single set in the set-by-set grid: weight, reps and a change arrow
/// versus the same set number last time.
class _SetCell extends StatelessWidget {
  const _SetCell({
    required this.set,
    required this.change,
    required this.emphasize,
  });

  final WorkoutSet? set;
  final double? change;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final s = set;
    if (s == null) {
      return Text(
        '—',
        style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
      );
    }
    final c = change;
    final arrow = c == null || c.abs() < 0.05
        ? null
        : c > 0
            ? Icons.arrow_drop_up_rounded
            : Icons.arrow_drop_down_rounded;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${Achievement.formatWeight(s.weightKg)} kg',
          style: AppTypography.labelMedium.copyWith(
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '× ${s.reps}',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (arrow != null)
              Icon(arrow, size: 18, color: _changeColor(c)),
          ],
        ),
      ],
    );
  }
}
