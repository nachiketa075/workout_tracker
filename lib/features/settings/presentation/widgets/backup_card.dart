import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/persistence/storage/app_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../demo/data/demo_data_service.dart';

/// Save all app data to a backup file (or copy it as text) and restore it.
///
/// Backups are plain JSON files the user keeps anywhere (Downloads, Google
/// Drive, WhatsApp to themselves) and restores after reinstalling, on a new
/// phone, or to move data from the web version to the Android app.
class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  PersistenceService get _service => PersistenceService.instance;

  static void _snack(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
      );
  }

  Future<void> _onSaveFile(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await FilePicker.saveFile(
        fileName: PersistenceService.backupFileName(),
        bytes: utf8.encode(_service.exportBackup()),
        mimeType: 'application/json',
        dialogTitle: 'Save workout backup',
      );
      if (saved == null) return; // Cancelled.
      _snack(messenger, 'Backup saved. Keep it somewhere safe, e.g. Google Drive.');
    } catch (error) {
      _snack(
        messenger,
        'The backup file could not be saved ($error). '
        'Try "Copy backup as text" instead.',
      );
    }
  }

  Future<void> _onCopy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _service.exportBackup()));
    _snack(
      messenger,
      'Backup copied. Paste it somewhere safe, e.g. WhatsApp to yourself or Google Keep.',
    );
  }

  Future<void> _onRestore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final source = await showDialog<_RestoreSource>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Restore from backup'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(_RestoreSource.file),
            child: const _SourceOption(
              icon: Icons.file_open_rounded,
              label: 'Choose backup file',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(_RestoreSource.text),
            child: const _SourceOption(
              icon: Icons.content_paste_rounded,
              label: 'Paste backup text',
            ),
          ),
        ],
      ),
    );
    if (source == null || !context.mounted) return;

    final String? text;
    if (source == _RestoreSource.file) {
      text = await _readPickedFile(messenger);
    } else {
      text = await showDialog<String>(
        context: context,
        builder: (_) => const _PasteBackupDialog(),
      );
    }
    if (text == null || text.trim().isEmpty || !context.mounted) return;

    final BackupPreview preview;
    try {
      preview = await _service.previewBackup(text);
    } on FormatException catch (e) {
      _snack(messenger, 'Nothing changed. ${e.message}');
      return;
    }
    if (!context.mounted) return;

    final mode = await showDialog<RestoreMode>(
      context: context,
      builder: (_) => _ConfirmRestoreDialog(preview: preview),
    );
    if (mode == null) return;

    try {
      final summary = await _service.importBackup(text, mode: mode);
      DemoDataService.instance.dataVersion.value++;
      _snack(messenger, _summaryText(summary));
    } on FormatException catch (e) {
      _snack(messenger, 'Nothing changed. ${e.message}');
    } on StorageException catch (e) {
      _snack(messenger, e.message);
    } catch (error) {
      _snack(
        messenger,
        'Nothing changed. ${PersistenceService.describeError(error)}',
      );
    }
  }

  Future<String?> _readPickedFile(ScaffoldMessengerState messenger) async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Choose a Workout Tracker backup',
      );
      if (files.isEmpty) return null;
      return utf8.decode(await files.first.readAsBytes());
    } on FormatException {
      _snack(messenger, 'Nothing changed. That file is not a backup.');
    } catch (error) {
      _snack(messenger, 'The file could not be opened ($error).');
    }
    return null;
  }

  static String _summaryText(BackupSummary s) {
    if (s.mode == RestoreMode.merge) {
      final added = s.workoutsAdded ?? 0;
      return 'Merged the backup: $added new '
          '${added == 1 ? 'workout' : 'workouts'} added. Existing data was kept.';
    }
    return 'Restored ${s.workouts} workouts, ${s.bodyweights} bodyweight '
        'check-ins and ${s.records} personal records.'
        '${s.safetyBackup != null ? ' A safety copy of the previous data was kept.' : ''}';
  }

  String get _storageNote {
    switch (_service.storageKind) {
      case 'sqlite':
        return 'Your data is saved permanently on this phone and works '
            'offline. Uninstalling the app or clearing its storage deletes '
            'it, so save a backup file regularly.';
      case 'browser':
        return 'Your data is saved in this browser. Clearing the browser’s '
            'site data deletes it, so save a backup file regularly.';
      case 'unavailable':
        return 'Your data could not be loaded from this phone. Restore a '
            'backup file, or restart the app.';
      default:
        return 'Your data is saved on this device. Save a backup file '
            'regularly to keep it safe.';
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
            _storageNote,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          PremiumButton(
            label: 'Save backup file',
            icon: Icons.save_alt_rounded,
            onPressed: () => _onSaveFile(context),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          PremiumButton(
            label: 'Restore from backup',
            icon: Icons.settings_backup_restore_rounded,
            variant: PremiumButtonVariant.secondary,
            onPressed: () => _onRestore(context),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: () => _onCopy(context),
              icon: const Icon(Icons.content_copy_rounded, size: 16),
              label: const Text('Copy backup as text'),
            ),
          ),
        ],
      ),
    );
  }
}

enum _RestoreSource { file, text }

class _SourceOption extends StatelessWidget {
  const _SourceOption({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: AppTokens.spaceMd),
          Text(label, style: AppTypography.bodyLarge),
        ],
      ),
    );
  }
}

/// Shows what a backup contains and asks how to restore it.
class _ConfirmRestoreDialog extends StatelessWidget {
  const _ConfirmRestoreDialog({required this.preview});

  final BackupPreview preview;

  static String _date(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final local = d.toLocal();
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, '
        '${local.hour}:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final c = preview.counts;
    final meta = preview.metadata;
    final warnings = [
      if (preview.matchesCurrentData)
        'This backup holds exactly the data already in the app.',
      if (preview.alreadyImportedAt != null)
        'You already restored this backup on ${_date(preview.alreadyImportedAt!)}.',
    ];
    return AlertDialog(
      title: const Text('Restore this backup?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              meta.exportedAt != null
                  ? 'Saved ${_date(meta.exportedAt!)}'
                      '${meta.appVersion != null ? ' (app ${meta.appVersion})' : ''}'
                  : 'Backup from an earlier app version',
              style: AppTypography.labelMedium,
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              '${c['sessions']} workouts · ${c['sets']} sets · '
              '${c['personalRecords']} personal records · '
              '${c['bodyweights']} bodyweight check-ins',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            for (final warning in warnings) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                warning,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              'Merge adds workouts and records you don’t have yet; nothing '
              'already in the app changes.\n\nReplace swaps everything in the '
              'app for this backup. A safety copy of your current data is '
              'kept first.',
              style: AppTypography.bodySmall,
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
          onPressed: () => Navigator.of(context).pop(RestoreMode.merge),
          child: const Text('Merge'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(RestoreMode.replace),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Replace'),
        ),
      ],
    );
  }
}

/// Dialog where the user pastes a backup; returns the text on Continue.
class _PasteBackupDialog extends StatefulWidget {
  const _PasteBackupDialog();

  @override
  State<_PasteBackupDialog> createState() => _PasteBackupDialogState();
}

class _PasteBackupDialogState extends State<_PasteBackupDialog> {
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
      title: const Text('Paste backup text'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Paste the backup text below. You can review it before anything changes.',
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
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
