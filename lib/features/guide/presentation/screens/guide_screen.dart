import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../workouts/domain/models/daily_workout.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/exercise_intensity.dart';
import '../../../workouts/presentation/widgets/intensity_chip.dart';
import '../../data/muscle_atlas.dart';
import '../../domain/guide_catalog.dart';
import '../../domain/muscle_group.dart';
import 'exercise_guide_detail_screen.dart';
import 'intensity_guide_screen.dart';
import 'muscle_group_detail_screen.dart';

/// The Guide tab: training intensity, the muscle anatomy library and a guide
/// for every exercise in the plan.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// When an optional extra can be added, e.g. 'Every day', or 'Every day
  /// except Saturday, where it’s part of the workout'.
  static String optionalDaysNote(GuideExercise exercise) {
    final optional = exercise.optionalDayNames;
    final compulsory = exercise.compulsoryDayNames;
    final dayCount = GuideCatalog.days.length;
    if (optional.length == dayCount) return 'Every day';
    if ({...optional, ...compulsory}.length == dayCount) {
      return 'Every day except ${_joinDays(compulsory)}, where it’s part of '
          'the workout';
    }
    return 'Optional on ${_joinDays(optional)}';
  }

  /// 'Monday', 'Monday and Friday', 'Monday, Wednesday and Friday'.
  static String _joinDays(List<String> days) => days.length <= 1
      ? days.join()
      : '${days.sublist(0, days.length - 1).join(', ')} and ${days.last}';

  /// Eyebrow of the optional extras card, from how often they are offered.
  static String _optionalExtrasEyebrow(List<GuideExercise> extras) {
    final dayCount = GuideCatalog.days.length;
    final counts = [for (final e in extras) e.optionalDayNames.length];
    if (counts.every((n) => n == dayCount)) return 'EVERY DAY';
    if (counts.every((n) => n * 2 > dayCount)) return 'MOST DAYS';
    return 'SOME DAYS';
  }

  @override
  Widget build(BuildContext context) {
    final optionalExtras = [
      for (final exercise in GuideCatalog.exercises)
        if (exercise.optionalDayNames.isNotEmpty) exercise,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTopHeader(
                eyebrow: 'GUIDE',
                title: 'Training Guide',
                subtitle: 'Muscles, technique and intensity',
              ),
              const SizedBox(height: AppTokens.spaceXl),

              // Training intensity
              const SectionHeader(
                title: 'TRAINING INTENSITY',
                useMicroLabel: true,
              ),
              PremiumCard(
                hasShadow: true,
                padding: AppTokens.compactCardPadding,
                onTap: () => _open(context, const IntensityGuideScreen()),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final level in ExerciseIntensity.values)
                                IntensityChip(intensity: level),
                            ],
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          Text(
                            'What Heavy, Moderate and Light mean, rep ranges, '
                            'rest times and how to train each.',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space2xl),

              // Muscle anatomy library
              SectionHeader(
                title: 'MUSCLE ANATOMY',
                useMicroLabel: true,
                trailingText: '${MuscleAtlas.groups.length} groups',
              ),
              _MuscleGroupGrid(
                onOpen: (id) =>
                    _open(context, MuscleGroupDetailScreen(groupId: id)),
              ),
              const SizedBox(height: AppTokens.space2xl),

              // Exercise guide
              SectionHeader(
                title: 'EXERCISE GUIDE',
                useMicroLabel: true,
                trailingText: '${GuideCatalog.exercises.length} exercises',
              ),
              for (final day in GuideCatalog.trainingDays)
                _ExerciseListCard(
                  eyebrow: day.dayName.toUpperCase(),
                  title: day.title,
                  rows: [
                    for (final exercise in day.exercises)
                      if (!exercise.isOptional)
                        GuideCatalog.exerciseNamed(exercise.name)!,
                  ],
                  day: day,
                  onOpen: (name) =>
                      _open(context, ExerciseGuideDetailScreen(exerciseName: name)),
                ),
              if (optionalExtras.isNotEmpty)
                _ExerciseListCard(
                  key: const ValueKey('guide_optional_extras'),
                  eyebrow: _optionalExtrasEyebrow(optionalExtras),
                  title: 'Optional extras',
                  rows: optionalExtras,
                  rowNote: optionalDaysNote,
                  onOpen: (name) =>
                      _open(context, ExerciseGuideDetailScreen(exerciseName: name)),
                ),
              for (final day in GuideCatalog.restDays)
                PremiumCard(
                  hasShadow: true,
                  margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
                  padding: AppTokens.compactCardPadding,
                  child: Row(
                    children: [
                      Icon(
                        Icons.bedtime_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              day.dayName.toUpperCase(),
                              style: AppTypography.sectionLabel,
                            ),
                            const SizedBox(height: 2),
                            Text(day.title, style: AppTypography.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              'Recovery and sleep. Light walking and mobility '
                              'are optional.',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MuscleGroupGrid extends StatelessWidget {
  const _MuscleGroupGrid({required this.onOpen});

  final ValueChanged<MuscleGroupId> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        const spacing = AppTokens.spaceSm;
        final groups = MuscleAtlas.groups;
        final rows = <Widget>[];
        for (var i = 0; i < groups.length; i += columns) {
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: spacing),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0) const SizedBox(width: spacing),
                      Expanded(
                        child: i + c < groups.length
                            ? _MuscleGroupTile(
                                group: groups[i + c],
                                onTap: () => onOpen(groups[i + c].id),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}

class _MuscleGroupTile extends StatelessWidget {
  const _MuscleGroupTile({required this.group, required this.onTap});

  final MuscleGroupInfo group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = GuideCatalog.exercisesFor(group.id).length;
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.name, style: AppTypography.titleSmall),
          const SizedBox(height: 2),
          Text(group.location, style: AppTypography.bodySmall),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            count == 0
                ? 'Stabilisers'
                : '$count ${count == 1 ? 'exercise' : 'exercises'}',
            style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _ExerciseListCard extends StatelessWidget {
  const _ExerciseListCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.rows,
    required this.onOpen,
    this.day,
    this.rowNote,
  });

  final String eyebrow;
  final String title;
  final List<GuideExercise> rows;
  final ValueChanged<String> onOpen;

  /// When set, sets / reps / intensity are shown as prescribed on this day;
  /// otherwise the optional prescription is shown.
  final DailyWorkout? day;

  /// Optional extra line under each row (e.g. the days it is offered).
  final String Function(GuideExercise exercise)? rowNote;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      padding: AppTokens.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(eyebrow, style: AppTypography.sectionLabel),
          const SizedBox(height: 2),
          Text(title, style: AppTypography.titleSmall),
          const SizedBox(height: AppTokens.spaceSm),
          for (final exercise in rows)
            _ExerciseRow(
              exercise: exercise,
              scheduled: day == null
                  ? exercise.prescriptions
                      .firstWhere((p) => p.exercise.isOptional)
                      .exercise
                  : day!.exercises.firstWhere((e) => e.name == exercise.name),
              note: rowNote?.call(exercise),
              onTap: () => onOpen(exercise.name),
            ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.exercise,
    required this.scheduled,
    required this.onTap,
    this.note,
  });

  final GuideExercise exercise;
  final Exercise scheduled;
  final VoidCallback onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final groups =
        exercise.primaryGroups.map((id) => MuscleAtlas.group(id).name);
    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name, style: AppTypography.labelLarge),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (scheduled.hasPrescription)
                        '${scheduled.sets} × ${scheduled.reps}',
                      groups.join(' · '),
                    ].join('  ·  '),
                    style: AppTypography.bodySmall,
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      note!,
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            if (scheduled.intensity != null)
              IntensityChip(intensity: scheduled.intensity!),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
