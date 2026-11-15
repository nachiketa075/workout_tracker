import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../demo/data/demo_data_service.dart';

/// Copy all app data as text, and restore it by pasting that text back.
///
/// Works without any account or extra permission: the user keeps the copied
/// text anywhere (WhatsApp to themselves, Notes, Keep, Drive) and pastes it
/// after reinstalling or on a new phone.
class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  Future<void> _onCopy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = PersistenceService.instance.exportBackup();
    await Clipboard.setData(ClipboardData(text: text));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Backup copied. Paste it somewhere safe, e.g. WhatsApp to yourself or Google Keep.',
          ),
          duration: Duration(seconds: 4),
        ),
      );
  }

  Future<void> _onRestore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _RestoreDialog(),
    );
    if (text == null || text.trim().isEmpty) return;

    try {
      final summary = await PersistenceService.instance.importBackup(text);
      DemoDataService.instance.dataVersion.value++;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Restored ${summary.workouts} workouts, '
              '${summary.bodyweights} bodyweight check-ins and '
              '${summary.records} personal records.',
            ),
            duration: const Duration(seconds: 4),
          ),
        );
    } on FormatException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Nothing changed. ${e.message}'),
            duration: const Duration(seconds: 4),
          ),
        );
    }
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
            'Keep your data safe',
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Copy a backup of all workouts, records and bodyweight before reinstalling or changing phones, then paste it back to restore.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          PremiumButton(
            label: 'Copy backup',
            icon: Icons.content_copy_rounded,
            onPressed: () => _onCopy(context),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          PremiumButton(
            label: 'Restore from backup',
            icon: Icons.settings_backup_restore_rounded,
            variant: PremiumButtonVariant.secondary,
            onPressed: () => _onRestore(context),
          ),
        ],
      ),
    );
  }
}

/// Dialog where the user pastes a backup; returns the text on Restore.
class _RestoreDialog extends StatefulWidget {
  const _RestoreDialog();

  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && mounted) {
      setState(() => _controller.text = text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Restore from backup'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Paste the backup text below. This replaces everything currently in the app.',
            ),
            const SizedBox(height: AppTokens.spaceMd),
            TextField(
              key: const ValueKey('restore-backup-field'),
              controller: _controller,
              minLines: 3,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              style: AppTypography.bodySmall.copyWith(
                fontFamily: 'monospace',
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: '{ "app": "workout_tracker", … }',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Paste from clipboard'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed:
              hasText ? () => Navigator.of(context).pop(_controller.text) : null,
          child: const Text('Restore'),
        ),
      ],
    );
  }
}
