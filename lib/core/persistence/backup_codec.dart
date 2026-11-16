import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../features/workouts/domain/models/daily_workout.dart';
import 'app_snapshot.dart';

/// Information stored alongside the data in a backup file.
@immutable
class BackupMetadata {
  const BackupMetadata({
    required this.formatVersion,
    this.appVersion,
    this.schemaVersion,
    this.exportedAt,
    this.platform,
  });

  final int formatVersion;
  final String? appVersion;
  final int? schemaVersion;
  final DateTime? exportedAt;
  final String? platform;
}

/// A validated backup, ready to restore.
@immutable
class ParsedBackup {
  const ParsedBackup({
    required this.metadata,
    required this.snapshot,
    required this.fingerprint,
  });

  final BackupMetadata metadata;
  final AppSnapshot snapshot;

  /// Identifies the backup's data (independent of when it was exported), so
  /// restoring the same backup twice can be detected.
  final String fingerprint;
}

/// Reads and writes Workout Tracker backup files (versioned JSON).
abstract final class BackupCodec {
  /// Identifies files made by this app.
  static const String appId = 'workout_tracker';

  /// Current backup format. Version 1 is the earlier copy/paste format.
  static const int formatVersion = 2;

  static const String notABackup = 'This is not a Workout Tracker backup.';
  static const String damaged =
      'The backup is incomplete or damaged. Export it again in full.';

  /// Encodes [snapshot] as a backup file.
  static String encode(
    AppSnapshot snapshot, {
    required String appVersion,
    required int? schemaVersion,
    required String platform,
    required List<DailyWorkout> plan,
    DateTime? now,
  }) {
    final data = {
      'app': appId,
      'formatVersion': formatVersion,
      'appVersion': appVersion,
      'schemaVersion': schemaVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'platform': platform,
      'counts': countsOf(snapshot),
      'plan': planToJson(plan),
      ...snapshot.toDataJson(),
    };
    return const JsonEncoder.withIndent(' ').convert(data);
  }

  /// Validates and parses a backup. Throws a [FormatException] with a
  /// user-facing message when the text cannot be restored.
  static ParsedBackup decode(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text.trim());
    } on FormatException {
      throw const FormatException(notABackup);
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['app'] != appId ||
        decoded['sessions'] is! List) {
      throw const FormatException(notABackup);
    }

    final version = decoded['formatVersion'];
    final format = version is int ? version : 1;
    if (format > formatVersion) {
      throw const FormatException(
        'This backup was made by a newer version of Workout Tracker. '
        'Update the app to restore it.',
      );
    }

    final AppSnapshot snapshot;
    try {
      snapshot = AppSnapshot.fromDataJson(decoded);
    } catch (_) {
      throw const FormatException(damaged);
    }

    // Version 2 files record their counts; a mismatch means edits or loss.
    final counts = decoded['counts'];
    if (counts is Map<String, dynamic>) {
      final actual = countsOf(snapshot);
      for (final entry in actual.entries) {
        final expected = counts[entry.key];
        if (expected is int && expected != entry.value) {
          throw const FormatException(damaged);
        }
      }
    }

    final exportedAt = decoded['exportedAt'];
    return ParsedBackup(
      metadata: BackupMetadata(
        formatVersion: format,
        appVersion: decoded['appVersion'] as String?,
        schemaVersion: decoded['schemaVersion'] as int?,
        exportedAt:
            exportedAt is String ? DateTime.tryParse(exportedAt) : null,
        platform: decoded['platform'] as String?,
      ),
      snapshot: snapshot,
      fingerprint: fingerprintOf(snapshot),
    );
  }

  static Map<String, int> countsOf(AppSnapshot snapshot) => {
        'sessions': snapshot.sessions.length,
        'sets': snapshot.sessionSetCount,
        'personalRecords': snapshot.records.length,
        'bodyweights': snapshot.bodyweights.length,
        'draftSets': snapshot.draftSetCount,
      };

  /// SHA-256 of the snapshot's workout data (preferences excluded).
  static String fingerprintOf(AppSnapshot snapshot) {
    final data = snapshot.toDataJson()
      ..remove('preferences')
      ..remove('blackAndWhite');
    return sha256.convert(utf8.encode(jsonEncode(data))).toString();
  }

  /// The weekly plan as stored in backups (for reference; the plan itself is
  /// defined by the app and is not changed by restoring).
  static List<Map<String, Object?>> planToJson(List<DailyWorkout> plan) => [
        for (final day in plan)
          {
            'weekday': day.weekday,
            'dayName': day.dayName,
            'title': day.title,
            'isRestDay': day.isRestDay,
            'exercises': [
              for (final e in day.exercises)
                {
                  'name': e.name,
                  'isOptional': e.isOptional,
                  'sets': e.sets,
                  'reps': e.reps,
                  'intensity': e.intensity?.name,
                  'primaryMuscles': e.primaryMuscles,
                  'secondaryMuscles': e.secondaryMuscles,
                  'targetDescription': e.targetDescription,
                },
            ],
          },
      ];
}
