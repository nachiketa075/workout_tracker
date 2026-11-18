import 'package:flutter/material.dart';
import '../../../../core/persistence/persistence_service.dart';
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
import '../widgets/bar_weight_card.dart';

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

                  // Equipment Section
                  const SectionHeader(title: 'Equipment'),
                  const BarWeightCard(),
                  const SizedBox(height: AppTokens.spaceXl),

                  // Backup Section
                  const SectionHeader(title: 'Backup & Restore'),
                  const BackupCard(),
                  const SizedBox(height: AppTokens.spaceXl),

                  // Reset Data Section
                  const SectionHeader(title: 'Reset Data'),
                  const _ResetDataCard(),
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

/// Lets the user wipe all data to reset the app.
class _ResetDataCard extends StatelessWidget {
  const _ResetDataCard();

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
    final error = await _beforeReplacing();
    if (error != null) {
      _report(messenger, error);
      return;
    }
    DemoDataService.instance.clearAllData();
    _report(messenger, await _saved('All data cleared.'));
  }

  /// Keeps a private safety copy of the current data. Returns an error
  /// message if that failed (and the action should not go ahead).
  Future<String?> _beforeReplacing() async {
    try {
      await PersistenceService.instance.keepSafetyBackup();
      return null;
    } catch (error) {
      return 'Nothing changed: a safety copy of your data could not be kept '
          '(${PersistenceService.describeError(error)}).';
    }
  }

  /// [success] once the change is saved, otherwise what went wrong.
  Future<String> _saved(String success) async {
    try {
      await PersistenceService.instance.saveNow();
      return success;
    } catch (error) {
      return 'Not saved yet: ${PersistenceService.describeError(error)} '
          'It will retry automatically.';
    }
  }

  void _report(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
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
            'Reset all workout data',
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Permanently deletes every workout, logged set, personal record and bodyweight entry from this device.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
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
