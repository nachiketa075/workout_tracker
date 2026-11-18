import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/workout_set.dart';

/// "Last time" strip in the Add Set card: the sets done for this exercise in
/// the most recent earlier session. Tapping one fills the inputs with it;
/// the set matching the next set number is highlighted.
class LastTimeSets extends StatelessWidget {
  const LastTimeSets({
    super.key,
    required this.sets,
    required this.date,
    required this.nextIndex,
    required this.onPick,
  });

  /// Sets from the previous session, in order.
  final List<WorkoutSet> sets;
  final DateTime date;

  /// Index of the set being logged next (sets already logged today).
  final int nextIndex;
  final ValueChanged<WorkoutSet> onPick;

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _kg(double kg) => kg == kg.roundToDouble()
      ? kg.toInt().toString()
      : kg.toString();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LAST TIME · ${_months[date.month - 1]} ${date.day} — tap to fill',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm),
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          children: [
            for (var i = 0; i < sets.length; i++)
              _SetChip(
                key: ValueKey('last-time-set-$i'),
                label: 'S${i + 1}  ${_kg(sets[i].weightKg)}×${sets[i].reps}'
                    '${sets[i].drops.isEmpty ? (sets[i].isDropSet ? '  drop' : '') : '  +${sets[i].drops.length} drop${sets[i].drops.length == 1 ? '' : 's'}'}',
                isNext: i == nextIndex,
                onTap: () => onPick(sets[i]),
              ),
          ],
        ),
      ],
    );
  }
}

class _SetChip extends StatelessWidget {
  const _SetChip({
    super.key,
    required this.label,
    required this.isNext,
    required this.onTap,
  });

  final String label;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isNext ? AppColors.primaryContainer : AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            border: Border.all(
              color: isNext ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: isNext ? AppColors.primary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
