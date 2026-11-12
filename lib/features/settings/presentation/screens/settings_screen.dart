import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_notifier.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';

/// Settings screen matching the clean light mobile design system while preserving
/// the global Black & White grayscale toggle.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: ListenableBuilder(
          listenable: ThemeNotifier.instance,
          builder: (context, _) {
            final isBlackAndWhite = ThemeNotifier.instance.isBlackAndWhite;

            return SingleChildScrollView(
              padding: AppTokens.responsivePagePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ScreenTopHeader(
                    eyebrow: 'SETTINGS',
                    title: 'Settings',
                  ),
                  const SizedBox(height: AppTokens.spaceXl),

                  // Appearance Section
                  const SectionHeader(title: 'Appearance'),
                  PremiumCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    hasShadow: true,
                    child: SwitchListTile(
                      title: Text(
                        'Black & White',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: Text(
                        'Use grayscale colors',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      secondary: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusMd,
                          ),
                        ),
                        child: Icon(
                          Icons.contrast_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      value: isBlackAndWhite,
                      onChanged: (value) {
                        ThemeNotifier.instance.setBlackAndWhite(value);
                      },
                      activeThumbColor: AppColors.onPrimary,
                      activeTrackColor: AppColors.primary,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: AppColors.surfaceHighlight,
                      trackOutlineColor:
                          WidgetStateProperty.all(Colors.transparent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXl),

                  // App Information Section
                  const SectionHeader(title: 'App Information'),
                  PremiumCard(
                    hasShadow: true,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _InfoRow(
                          label: 'Active Theme',
                          value: isBlackAndWhite ? 'Grayscale' : 'Light',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Container(
                            height: 1,
                            color: AppColors.borderSubtle,
                          ),
                        ),
                        const _InfoRow(
                          label: 'Storage',
                          value: 'Local',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Container(
                            height: 1,
                            color: AppColors.borderSubtle,
                          ),
                        ),
                        const _InfoRow(
                          label: 'Workout Plan',
                          value: '7-day',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),

                  Center(
                    child: Text(
                      'App preferences and configurations.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceMd),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
