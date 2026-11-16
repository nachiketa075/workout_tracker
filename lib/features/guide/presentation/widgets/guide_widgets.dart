import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../workouts/domain/models/exercise.dart';

/// Back button styled like the app's other detail screens.
class GuideBackButton extends StatelessWidget {
  const GuideBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTokens.radiusMd);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radius,
          border: Border.all(color: AppColors.border),
          boxShadow: AppTokens.subtleShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: radius,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: AppColors.textPrimary,
                semanticLabel: 'Back',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A titled card section used throughout the Guide.
class GuideSection extends StatelessWidget {
  const GuideSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
      padding: AppTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: title,
            useMicroLabel: true,
            padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
          ),
          child,
        ],
      ),
    );
  }
}

/// Bulleted or numbered list of short instructions.
class GuideBulletList extends StatelessWidget {
  const GuideBulletList({
    super.key,
    required this.items,
    this.numbered = false,
  });

  final List<String> items;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 20,
                  child: Text(
                    numbered ? '${i + 1}.' : '•',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    items[i],
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Small subheading inside a [GuideSection].
class GuideSubheading extends StatelessWidget {
  const GuideSubheading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.spaceMd, bottom: 4),
      child: Text(text, style: AppTypography.titleSmall),
    );
  }
}

/// Primary / secondary colour key for the muscle diagrams.
class MuscleMapKey extends StatelessWidget {
  const MuscleMapKey({super.key, this.showSecondary = true});

  final bool showSecondary;

  @override
  Widget build(BuildContext context) {
    Widget swatch(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: AppTypography.labelSmall),
          ],
        );
    final muscle =
        Color.lerp(AppColors.surfaceHighlight, AppColors.textMuted, 0.28)!;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppTokens.spaceLg,
      runSpacing: AppTokens.spaceXs,
      children: [
        swatch(AppColors.primary, 'Primary'),
        if (showSecondary)
          swatch(Color.lerp(muscle, AppColors.primary, 0.42)!, 'Secondary'),
      ],
    );
  }
}

/// '3 Sets × 6–10 Reps' (or an empty string when no prescription is set).
String prescriptionLabel(Exercise exercise) {
  if (!exercise.hasPrescription) return '';
  final sets = exercise.sets!;
  return '$sets ${sets == 1 ? 'Set' : 'Sets'} × ${exercise.reps} Reps';
}
