import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../database/daos/bodyweight_dao.dart';
import '../app_snapshot.dart';
import 'drift_storage.dart';
import 'shared_prefs_storage.dart';

enum LegacyMigrationStatus {
  /// There was no earlier data to move.
  notNeeded,

  /// The data was moved on an earlier launch.
  alreadyDone,

  /// The data was moved into SQLite on this launch.
  migrated,

  /// Earlier data existed but could not be read; it was kept untouched in a
  /// backup file and in its original place.
  skippedUnreadable,
}

/// Outcome of moving earlier data into the SQLite database.
@immutable
class LegacyMigrationResult {
  const LegacyMigrationResult(
    this.status, {
    this.counts = const {},
    this.conflicts = 0,
    this.backupPath,
  });

  final LegacyMigrationStatus status;

  /// Records found in the earlier data, by type.
  final Map<String, int> counts;

  /// Earlier records whose ID already existed in SQLite with different
  /// content. The SQLite version was kept; nothing was overwritten.
  final int conflicts;

  /// Untouched copy of the earlier data, written before migrating.
  final String? backupPath;
}

/// Thrown when migrated data does not read back exactly as expected. The
/// migration transaction is rolled back.
class MigrationVerificationException implements Exception {
  const MigrationVerificationException(this.message);

  final String message;

  @override
  String toString() => 'Migration check failed: $message';
}

/// Moves data saved by earlier app versions (one JSON document in
/// SharedPreferences) into the SQLite database.
///
/// Safe to run on every launch: it backs up the earlier data first, never
/// overwrites a record already in SQLite, verifies the result inside the
/// same transaction, and records completion so it runs once. The earlier
/// data is left in place.
class LegacyMigration {
  LegacyMigration({required this.prefs, required this.storage});

  final SharedPreferences prefs;
  final DriftStorage storage;

  /// Database marker written when the migration has completed.
  static const String markerKey = 'legacy_shared_prefs_migration';

  /// SharedPreferences flag: data lives in SQLite from now on.
  static const String engineKey = 'workout_tracker_storage_engine';

  Future<LegacyMigrationResult> run() async {
    final marker = await storage.readMeta(markerKey);
    if (marker != null) {
      return const LegacyMigrationResult(LegacyMigrationStatus.alreadyDone);
    }

    final raw = prefs.getString(SharedPrefsStorage.dataKey);
    if (raw == null || raw.trim().isEmpty) {
      await _complete({'status': 'nothing-to-migrate'});
      return const LegacyMigrationResult(LegacyMigrationStatus.notNeeded);
    }

    // 1. Keep an untouched copy before changing anything.
    final backup = await storage.writeBackupFile('pre-sqlite-migration', raw);

    // 2. Read the earlier data.
    final AppSnapshot legacy;
    try {
      legacy = AppSnapshot.fromDataJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error) {
      await _complete({
        'status': 'skipped-unreadable',
        'backup': backup.path,
        'error': '$error',
      });
      return LegacyMigrationResult(
        LegacyMigrationStatus.skippedUnreadable,
        backupPath: backup.path,
      );
    }

    // 3. Merge into the database; existing SQLite records always win.
    final current = await storage.load();
    final conflicts = _conflicts(current, legacy);
    final counts = {
      'sessions': legacy.sessions.length,
      'sets': legacy.sessionSetCount,
      'personalRecords': legacy.records.length,
      'bodyweights': legacy.bodyweights.length,
      'draftSets': legacy.draftSetCount,
    };
    final merged = current.mergedWith(legacy);
    await storage.saveVerified(
      // Earlier preferences apply only if SQLite has none of its own yet.
      current.isEmpty
          ? AppSnapshot(
              sessions: merged.sessions,
              records: merged.records,
              bodyweights: merged.bodyweights,
              draftSets: merged.draftSets,
              preferences: legacy.preferences,
            )
          : merged,
      verify: () async {
        await _verify(legacy, conflicts.sessionIds);
        await storage.writeMeta(
          markerKey,
          jsonEncode({
            'status': 'migrated',
            'at': DateTime.now().toUtc().toIso8601String(),
            'backup': backup.path,
            'counts': counts,
            'conflicts': conflicts.total,
          }),
        );
      },
    );
    await prefs.setString(engineKey, 'sqlite');

    return LegacyMigrationResult(
      LegacyMigrationStatus.migrated,
      counts: counts,
      conflicts: conflicts.total,
      backupPath: backup.path,
    );
  }

  Future<void> _complete(Map<String, Object?> marker) async {
    await storage.writeMeta(
      markerKey,
      jsonEncode({...marker, 'at': DateTime.now().toUtc().toIso8601String()}),
    );
    await prefs.setString(engineKey, 'sqlite');
  }

  /// Checks, inside the migration transaction, that every earlier record
  /// reads back from SQLite with the same values.
  Future<void> _verify(AppSnapshot legacy, Set<String> conflictSessions) async {
    final db = storage.db;
    final sessions = {
      for (final s in await db.sessionsDao.loadAll()) s.id: s,
    };
    for (final expected in legacy.sessions) {
      final stored = sessions[expected.id];
      if (stored == null) {
        throw MigrationVerificationException('workout ${expected.id} missing');
      }
      if (!conflictSessions.contains(expected.id) &&
          jsonEncode(stored.toJson()) != jsonEncode(expected.toJson())) {
        throw MigrationVerificationException(
            'workout ${expected.id} differs after saving');
      }
    }

    final recordIds = {
      for (final (r, _) in await db.personalRecordsDao.loadAll()) r.id,
    };
    for (final record in legacy.records) {
      if (!recordIds.contains(record.id)) {
        throw MigrationVerificationException('record ${record.id} missing');
      }
    }

    final bodyweightIds = {
      for (final b in await db.bodyweightDao.loadAll())
        BodyweightDao.idFor(b.date),
    };
    for (final entry in legacy.bodyweights) {
      if (!bodyweightIds.contains(BodyweightDao.idFor(entry.date))) {
        throw MigrationVerificationException(
            'bodyweight ${BodyweightDao.idFor(entry.date)} missing');
      }
    }

    final drafts = await db.draftSetsDao.loadAll();
    for (final entry in legacy.draftSets.entries) {
      final storedIds = {for (final s in drafts[entry.key] ?? []) s.id};
      for (final set in entry.value) {
        if (!storedIds.contains(set.id)) {
          throw MigrationVerificationException(
              'logged set ${set.id} (${entry.key}) missing');
        }
      }
    }

    if (await db.sessionsDao.countActiveSessions() < legacy.sessions.length ||
        await db.personalRecordsDao.countActive() < legacy.records.length) {
      throw const MigrationVerificationException('record counts too low');
    }
  }

  static ({Set<String> sessionIds, int total}) _conflicts(
    AppSnapshot current,
    AppSnapshot legacy,
  ) {
    final sessions = {for (final s in current.sessions) s.id: s};
    final records = {for (final r in current.records) r.id: r};
    final sessionIds = <String>{
      for (final s in legacy.sessions)
        if (sessions[s.id] != null &&
            jsonEncode(sessions[s.id]!.toJson()) != jsonEncode(s.toJson()))
          s.id,
    };
    final recordConflicts = legacy.records
        .where((r) =>
            records[r.id] != null &&
            jsonEncode(records[r.id]!.toJson()) != jsonEncode(r.toJson()))
        .length;
    return (sessionIds: sessionIds, total: sessionIds.length + recordConflicts);
  }
}
