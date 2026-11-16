import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../database/app_database.dart';
import 'app_storage.dart';
import 'drift_storage.dart';
import 'legacy_migration.dart';
import 'opened_storage.dart';
import 'shared_prefs_storage.dart';

/// Opens the on-device SQLite database in the app's private storage
/// (`/data/data/<app>/files/workout_tracker.sqlite` on Android) and moves any
/// data saved by earlier app versions into it.
Future<OpenedStorage> openPlatformStorage() async {
  final prefs = await SharedPreferences.getInstance();
  AppDatabase? db;
  try {
    db = AppDatabase(
      driftDatabase(
        name: AppDatabase.fileName,
        native: const DriftNativeOptions(
          databaseDirectory: getApplicationSupportDirectory,
        ),
      ),
    );
    final storage = DriftStorage(db, backupDirectory: _backupDirectory);
    await storage.open();

    final LegacyMigrationResult migration;
    try {
      migration = await LegacyMigration(prefs: prefs, storage: storage).run();
    } catch (error) {
      // Nothing was changed: keep using the earlier storage and retry the
      // move on the next launch.
      debugPrint('Legacy migration failed: $error');
      await db.close();
      return OpenedStorage(
        SharedPrefsStorage(prefs, kind: 'device-preferences'),
        notice: 'Your workouts could not be moved to the new database yet. '
            'They are safe and still saved the previous way; the app will '
            'try again next time it starts.',
        isWarning: true,
      );
    }
    return OpenedStorage(storage, notice: _noticeFor(migration));
  } catch (error) {
    debugPrint('Opening the database failed: $error');
    try {
      await db?.close();
    } catch (_) {}
    if (prefs.getString(LegacyMigration.engineKey) != 'sqlite') {
      // Data has never been in SQLite: the earlier storage is up to date.
      return OpenedStorage(
        SharedPrefsStorage(prefs, kind: 'device-preferences'),
        notice: 'The on-device database could not be opened, so data is '
            'being saved the previous way.',
        isWarning: true,
      );
    }
    final reason = error is DatabaseTooNewException
        ? error.toString()
        : 'it could not be opened ($error)';
    return OpenedStorage(
      UnavailableStorage(reason),
      notice: 'Your workout database is unavailable: $reason. Nothing has '
          'been deleted. Restart the app; if this continues, restore a '
          'backup file.',
      isWarning: true,
    );
  }
}

Future<Directory> _backupDirectory() async {
  final base = await getApplicationSupportDirectory();
  return Directory('${base.path}${Platform.pathSeparator}backups');
}

String? _noticeFor(LegacyMigrationResult result) {
  switch (result.status) {
    case LegacyMigrationStatus.migrated:
      final sessions = result.counts['sessions'] ?? 0;
      return 'Your data was moved to the new on-device database '
          '($sessions ${sessions == 1 ? 'workout' : 'workouts'}). '
          'A copy of the earlier data was kept.';
    case LegacyMigrationStatus.skippedUnreadable:
      return 'Earlier saved data could not be read. It was kept unchanged '
          'in a private backup file.';
    case LegacyMigrationStatus.notNeeded:
    case LegacyMigrationStatus.alreadyDone:
      return null;
  }
}
