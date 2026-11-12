import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/presentation/screens/achievements_screen.dart';

/// Progress screen featuring future analytics placeholder and entry to
/// chronological Personal Record Achievements.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prCount =
        InMemoryAchievementRepository.instance.getAllAchievements().length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTopHeader(
                eyebrow: 'PROGRESS',
                title: 'Progress',
              ),
              const SizedBox(height: AppTokens.spaceXl),
              PremiumCard(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AchievementsScreen(),
                    ),
                  );
                },
                hasShadow: true,
                padding: AppTokens.cardPadding,
                borderRadius: AppTokens.radiusLg,
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      child: Icon(
                        Icons.emoji_events_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Personal Records',
                            style: AppTypography.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'View chronological PR milestones by exercise.',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    StatusChip(
                      label: '$prCount',
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryContainer,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              const EmptyStateView(
                icon: Icons.trending_up_rounded,
                title: 'Analytics preview',
                message: 'Progress analytics will appear here.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
