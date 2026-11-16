import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../workouts/presentation/widgets/intensity_chip.dart';
import '../../data/intensity_guide_content.dart';
import '../../domain/guide_catalog.dart';
import '../widgets/guide_widgets.dart';
import 'exercise_guide_detail_screen.dart';

/// Explains Heavy, Moderate and Light training and lists the plan's
/// exercises at each level.
class IntensityGuideScreen extends StatelessWidget {
  const IntensityGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              const ScreenTopHeader(
                eyebrow: 'GUIDE',
                title: 'Training Intensity',
                subtitle: 'Heavy, Moderate and Light',
              ),
              const SizedBox(height: AppTokens.spaceLg),
              PremiumCard(
                hasShadow: false,
                elevated: true,
                margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
                padding: AppTokens.compactCardPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: Text(
                        IntensityGuide.disclaimer,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              for (final level in IntensityGuide.levels) _LevelCard(level: level),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level});

  final IntensityGuideInfo level;

  @override
  Widget build(BuildContext context) {
    final (accent, _) = intensityColors(level.intensity);
    final exercises = GuideCatalog.exercisesWithIntensity(level.intensity);
    return PremiumCard(
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      padding: AppTokens.cardPadding,
      borderColor: accent.withAlpha(90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IntensityChip(intensity: level.intensity),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Text(
                  level.suggestedReps,
                  style: AppTypography.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Rest: ${level.rest}', style: AppTypography.bodySmall),
          const GuideSubheading('Purpose'),
          GuideBulletList(items: level.purpose),
          const GuideSubheading('How to train'),
          GuideBulletList(items: level.instructions),
          const GuideSubheading('In your plan'),
          for (final exercise in exercises)
            InkWell(
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ExerciseGuideDetailScreen(exerciseName: exercise.name),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(exercise.name, style: AppTypography.labelLarge),
                          const SizedBox(height: 2),
                          Text(
                            <String>{
                              for (final p in exercise.prescriptions)
                                if (p.exercise.intensity == level.intensity &&
                                    p.exercise.hasPrescription)
                                  '${p.exercise.sets} × ${p.exercise.reps}',
                            }.join('  ·  '),
                            style: AppTypography.bodySmall.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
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
      ),
    );
  }
}
