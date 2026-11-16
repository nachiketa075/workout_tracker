import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../workouts/presentation/widgets/intensity_chip.dart';
import '../../data/exercise_guide_content.dart';
import '../../data/muscle_atlas.dart';
import '../../domain/guide_catalog.dart';
import '../widgets/guide_widgets.dart';
import '../widgets/muscle_map.dart';
import 'muscle_group_detail_screen.dart';

/// Detailed guide for one exercise. Muscle targets, sets, reps and intensity
/// come straight from the workout plan.
class ExerciseGuideDetailScreen extends StatelessWidget {
  const ExerciseGuideDetailScreen({super.key, required this.exerciseName});

  final String exerciseName;

  @override
  Widget build(BuildContext context) {
    final guideExercise = GuideCatalog.exerciseNamed(exerciseName);
    final content = ExerciseGuideLibrary.forExercise(exerciseName);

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
              ScreenTopHeader(eyebrow: 'EXERCISE GUIDE', title: exerciseName),
              const SizedBox(height: AppTokens.spaceMd),
              if (guideExercise == null)
                Text(
                  'This exercise is not in your current plan.',
                  style: AppTypography.bodyMedium,
                )
              else ...[
                _GroupChips(exercise: guideExercise),
                const SizedBox(height: AppTokens.spaceLg),
                _PlanSection(exercise: guideExercise),
                _MuscleFocusSection(
                  exercise: guideExercise,
                  focusCues: content?.focusCues ?? const [],
                ),
                if (content != null) ...[
                  GuideSection(
                    title: 'HOW TO DO IT',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          content.overview,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const GuideSubheading('Starting position'),
                        Text(
                          content.startingPosition,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const GuideSubheading('Movement'),
                        GuideBulletList(items: content.steps, numbered: true),
                      ],
                    ),
                  ),
                  GuideSection(
                    title: 'COMMON MISTAKES',
                    child: GuideBulletList(items: content.commonMistakes),
                  ),
                  GuideSection(
                    title: 'SAFETY & FORM',
                    child: GuideBulletList(items: content.safety),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupChips extends StatelessWidget {
  const _GroupChips({required this.exercise});

  final GuideExercise exercise;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTokens.spaceSm,
      runSpacing: AppTokens.spaceXs,
      children: [
        for (final id in exercise.primaryGroups)
          InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MuscleGroupDetailScreen(groupId: id),
              ),
            ),
            child: StatusChip(
              label: MuscleAtlas.group(id).name,
              icon: Icons.accessibility_new_rounded,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryContainer,
            ),
          ),
      ],
    );
  }
}

class _PlanSection extends StatelessWidget {
  const _PlanSection({required this.exercise});

  final GuideExercise exercise;

  @override
  Widget build(BuildContext context) {
    final notes = {
      for (final p in exercise.prescriptions)
        if (p.exercise.intensityNote != null) p.exercise.intensityNote!,
    };
    return GuideSection(
      title: 'IN YOUR PLAN',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < exercise.prescriptions.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTokens.spaceSm),
                child: Container(height: 1, color: AppColors.borderSubtle),
              ),
            _PrescriptionRow(prescription: exercise.prescriptions[i]),
          ],
          for (final note in notes) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.health_and_safety_outlined,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PrescriptionRow extends StatelessWidget {
  const _PrescriptionRow({required this.prescription});

  final ExercisePrescription prescription;

  @override
  Widget build(BuildContext context) {
    final exercise = prescription.exercise;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          prescription.dayNames.join(', '),
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (exercise.hasPrescription)
              Text(
                exercise.isOptional
                    ? 'Suggested: ${prescriptionLabel(exercise)}'
                    : prescriptionLabel(exercise),
                style: AppTypography.labelMedium.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (exercise.intensity != null)
              IntensityChip(intensity: exercise.intensity!),
            if (exercise.isOptional)
              StatusChip(
                label: 'OPTIONAL',
                fontSize: 9.5,
                letterSpacing: 0.5,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                color: AppColors.textSecondary,
                backgroundColor: AppColors.surfaceElevated,
              ),
          ],
        ),
      ],
    );
  }
}

class _MuscleFocusSection extends StatelessWidget {
  const _MuscleFocusSection({required this.exercise, required this.focusCues});

  final GuideExercise exercise;
  final List<String> focusCues;

  @override
  Widget build(BuildContext context) {
    final e = exercise.exercise;
    return GuideSection(
      title: 'MUSCLE FOCUS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MuscleMap(
            primary: exercise.primaryRegions,
            secondary: exercise.secondaryRegions,
            semanticLabel:
                'Muscle diagram. Primary: ${e.primaryMuscles.join(', ')}. '
                'Secondary: ${e.secondaryMuscles.isEmpty ? 'none' : e.secondaryMuscles.join(', ')}.',
          ),
          const SizedBox(height: AppTokens.spaceSm),
          MuscleMapKey(showSecondary: exercise.secondaryRegions.isNotEmpty),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            'PRIMARY TARGET',
            style: AppTypography.sectionLabel.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(
            e.primaryMuscles.join(', '),
            style: AppTypography.titleSmall,
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Text('SECONDARY TARGETS', style: AppTypography.sectionLabel),
          const SizedBox(height: 4),
          Text(
            e.secondaryMuscles.isEmpty
                ? 'No significant secondary target'
                : e.secondaryMuscles.join(', '),
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Container(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.center_focus_strong_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    e.targetDescription,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (focusCues.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceMd),
            GuideBulletList(items: focusCues),
          ],
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            'This is a guide to where you should feel the exercise. No exercise '
            'isolates a single muscle completely.',
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
