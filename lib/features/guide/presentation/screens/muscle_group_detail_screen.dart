import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../workouts/presentation/widgets/intensity_chip.dart';
import '../../data/muscle_atlas.dart';
import '../../domain/guide_catalog.dart';
import '../../domain/muscle_group.dart';
import '../widgets/guide_widgets.dart';
import '../widgets/muscle_map.dart';
import 'exercise_guide_detail_screen.dart';

/// Anatomy, function and plan exercises for one muscle group. Tapping a
/// muscle in the legend highlights it on the diagram.
class MuscleGroupDetailScreen extends StatefulWidget {
  const MuscleGroupDetailScreen({super.key, required this.groupId});

  final MuscleGroupId groupId;

  @override
  State<MuscleGroupDetailScreen> createState() =>
      _MuscleGroupDetailScreenState();
}

class _MuscleGroupDetailScreenState extends State<MuscleGroupDetailScreen> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final group = MuscleAtlas.group(widget.groupId);
    final selected = _selected == null ? null : group.muscles[_selected!];

    // Number the muscles that get their own label on the diagram.
    final numbers = <int, int>{};
    final markers = <MuscleMapMarker>[];
    for (var i = 0; i < group.muscles.length; i++) {
      final muscle = group.muscles[i];
      if (!muscle.showMarker || muscle.regions.isEmpty) continue;
      numbers[i] = markers.length + 1;
      markers.add(
        MuscleMapMarker(number: numbers[i]!, region: muscle.regions.first),
      );
    }

    final primary = selected?.regions ?? group.regions;
    final secondary =
        selected == null ? const <Never>{} : group.regions.difference(primary);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        safeAreaBottom: true,
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GuideBackButton(),
              const SizedBox(height: AppTokens.spaceLg),
              ScreenTopHeader(
                eyebrow: 'MUSCLE GROUP',
                title: '${group.name} — ${group.location}',
              ),
              const SizedBox(height: AppTokens.spaceLg),
              GuideSection(
                title: 'ANATOMY',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MuscleMap(
                      primary: primary,
                      secondary: secondary,
                      markers: markers,
                      semanticLabel:
                          '${group.name} muscle diagram. Highlighted: '
                          '${selected?.simpleName ?? 'all ${group.name.toLowerCase()} muscles'}.',
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    Text(
                      'Tap a muscle to highlight it.',
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    for (var i = 0; i < group.muscles.length; i++)
                      _MuscleLegendRow(
                        muscle: group.muscles[i],
                        number: numbers[i],
                        selected: _selected == i,
                        onTap: () => setState(
                          () => _selected = _selected == i ? null : i,
                        ),
                      ),
                  ],
                ),
              ),
              GuideSection(
                title: 'FUNCTION',
                child: Text(
                  group.function,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GuideSection(
                title: 'IN YOUR PLAN',
                child: _PlanExercises(groupId: group.id),
              ),
              GuideSection(
                title: 'TECHNIQUE TIPS',
                child: GuideBulletList(items: group.techniqueTips),
              ),
              GuideSection(
                title: 'COMMON MISTAKES',
                child: GuideBulletList(items: group.commonMistakes),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MuscleLegendRow extends StatelessWidget {
  const _MuscleLegendRow({
    required this.muscle,
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final AnatomyMuscle muscle;
  final int? number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTokens.radiusMd);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: selected ? AppColors.primaryContainer : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceSm,
              vertical: AppTokens.spaceSm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: number != null
                        ? AppColors.textPrimary
                        : AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    number?.toString() ?? '–',
                    style: AppTypography.labelSmall.copyWith(
                      color: number != null
                          ? AppColors.surface
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        muscle.simpleName,
                        style: AppTypography.titleSmall.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(muscle.anatomicalName, style: AppTypography.bodySmall),
                      if (muscle.note != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          muscle.note!,
                          style: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanExercises extends StatelessWidget {
  const _PlanExercises({required this.groupId});

  final MuscleGroupId groupId;

  @override
  Widget build(BuildContext context) {
    final entries = GuideCatalog.exercisesFor(groupId);
    if (entries.isEmpty) {
      return Text(
        'No exercise in your plan targets this group directly. These muscles '
        'still work as stabilisers in compound lifts like squats and leg '
        'presses.',
        style: AppTypography.bodyMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (exercise, involvement) in entries)
          InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    ExerciseGuideDetailScreen(exerciseName: exercise.name),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(exercise.name, style: AppTypography.labelLarge),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  if (exercise.exercise.intensity != null) ...[
                    IntensityChip(intensity: exercise.exercise.intensity!),
                    const SizedBox(width: 6),
                  ],
                  StatusChip(
                    label: involvement == Involvement.primary
                        ? 'PRIMARY'
                        : 'SECONDARY',
                    fontSize: 9.5,
                    letterSpacing: 0.5,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    color: involvement == Involvement.primary
                        ? AppColors.onPrimary
                        : AppColors.textSecondary,
                    backgroundColor: involvement == Involvement.primary
                        ? AppColors.primary
                        : AppColors.surfaceElevated,
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
