import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/models/achievement.dart';

/// Badge for a personal record's type, with an icon and tone per type so
/// Weight, Rep and Volume PRs are easy to tell apart at a glance. Uses the
/// app's existing theme colors.
class PrTypeBadge extends StatelessWidget {
  const PrTypeBadge({super.key, required this.type});

  final AchievementType type;

  static (IconData icon, Color color, Color background) styleFor(
    AchievementType type,
  ) {
    switch (type) {
      case AchievementType.weightPR:
        return (
          Icons.fitness_center_rounded,
          AppColors.primary,
          AppColors.primaryContainer,
        );
      case AchievementType.repPR:
        return (
          Icons.repeat_rounded,
          AppColors.success,
          AppColors.successContainer,
        );
      case AchievementType.volumePR:
        return (
          Icons.stacked_bar_chart_rounded,
          AppColors.warning,
          AppColors.warningContainer,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = styleFor(type);
    return StatusChip(
      label: type.label,
      icon: icon,
      color: color,
      backgroundColor: background,
      fontSize: 11,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    );
  }
}
