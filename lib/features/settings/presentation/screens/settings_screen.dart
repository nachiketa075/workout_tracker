import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_notifier.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../demo/data/demo_data_service.dart';
import '../widgets/backup_card.dart';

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

                  // Backup Section
                  const SectionHeader(title: 'Backup & Restore'),
                  const BackupCard(),
                  const SizedBox(height: AppTokens.spaceXl),

                  // Sample Data Section
                  const SectionHeader(title: 'Sample Data'),
                  const _SampleDataCard(),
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

/// Lets the user fill the app with three weeks of sample workouts, or wipe
/// all data, to try every screen without logging weeks of training.
class _SampleDataCard extends StatelessWidget {
  const _SampleDataCard();

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _onLoad(BuildContext context) async {
    final confirmed = await _confirm(
      context,
      title: 'Load sample data?',
      message:
          'This replaces everything in the app with ${DemoDataService.defaultDays} days of sample workouts, bodyweight check-ins and personal records. Today is left empty for you to log.',
      confirmLabel: 'Load',
    );
    if (!confirmed || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final count = DemoDataService.instance.loadSampleData();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Loaded $count sample workouts. Open History or Today to see them.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _onClear(BuildContext context) async {
    final confirmed = await _confirm(
      context,
      title: 'Clear all data?',
      message:
          'This deletes every workout, logged set, personal record and bodyweight entry.',
      confirmLabel: 'Clear',
    );
    if (!confirmed || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    DemoDataService.instance.clearAllData();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('All data cleared.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Try the app with ${DemoDataService.defaultDays ~/ 7} weeks of past workouts',
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Fills history, progress charts, personal records and suggestions with realistic sample training. This replaces everything currently saved in the app.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          PremiumButton(
            label: 'Load sample data',
            icon: Icons.auto_awesome_rounded,
            onPressed: () => _onLoad(context),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          PremiumButton(
            label: 'Clear all data',
            icon: Icons.delete_outline_rounded,
            variant: PremiumButtonVariant.secondary,
            onPressed: () => _onClear(context),
          ),
        ],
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
