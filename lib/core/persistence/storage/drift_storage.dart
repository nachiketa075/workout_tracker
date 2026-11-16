import 'dart:convert';
import 'dart:io';

import '../../../features/today/domain/models/bodyweight_entry.dart';
import '../../../features/workouts/data/workout_schedule.dart';
import '../../../features/workouts/domain/models/workout_session.dart';
import '../../database/app_database.dart';
import '../../database/daos/bodyweight_dao.dart';
import '../../../features/logging/domain/models/workout_set.dart';
import '../app_snapshot.dart';
import 'app_storage.dart';

/// Stores the app's data in the on-device SQLite database ([AppDatabase]).
///
/// Every save runs in one transaction and writes only rows whose content
/// changed since the last confirmed save; removed records are soft-deleted
/// (`deletedAt`) so a future cloud sync can see deletions.
class DriftStorage implements AppStorage {
  DriftStorage(
    this.db, {
    required this.backupDirectory,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;

  /// Private folder for safety and migration backup files.
  final Future<Directory> Function() backupDirectory;
  final DateTime Function() _clock;

  static const int _safetyBackupsKept = 10;

  // What the database holds, as of the last confirmed write.
  Map<String, String> _sessionPrints = {};
  Map<String, String> _recordPrints = {};
  Map<String, int> _recordSequence = {};
  int _nextSequence = 0;
  Map<String, double> _bodyweights = {};
  String? _draftPrint;
  String? _preferencesPrint;

  @override
  String get kind => 'sqlite';

  @override
  int? get schemaVersion => db.schemaVersion;

  DateTime _now() => _clock().toUtc();

  /// Opens the database (creating or upgrading it) and stores the current
  /// weekly plan.
  Future<void> open() => db.transaction(
        () => db.planDao.sync(WorkoutSchedule.weeklySchedule, _now()),
      );

  @override
  Future<AppSnapshot> load() async {
    final sessions = await db.sessionsDao.loadAll();
    final records = await db.personalRecordsDao.loadAll();
    final bodyweights = await db.bodyweightDao.loadAll();
    final drafts = await db.draftSetsDao.loadAll();
    final preferences =
        AppPreferences.fromSettings(await db.settingsDao.loadAll());

    _sessionPrints = _printSessions(sessions);
    _recordPrints = {
      for (final (record, _) in records) record.id: jsonEncode(record.toJson()),
    };
    _recordSequence = {
      for (final (record, sequence) in records) record.id: sequence,
    };
    _nextSequence = await db.personalRecordsDao.maxSequence() + 1;
    _bodyweights = _bodyweightMap(bodyweights);
    _draftPrint = _printDrafts(drafts);
    _preferencesPrint = jsonEncode(preferences.toJson());

    return AppSnapshot(
      sessions: sessions,
      records: [for (final (record, _) in records) record],
      bodyweights: bodyweights,
      draftSets: drafts,
      preferences: preferences,
    );
  }

  @override
  Future<void> save(AppSnapshot snapshot) => saveVerified(snapshot);

  /// Like [save], and runs [verify] inside the same transaction after
  /// writing: if it throws, nothing is written.
  Future<void> saveVerified(
    AppSnapshot snapshot, {
    Future<void> Function()? verify,
  }) async {
    final now = _now();
    final sessionPrints = _printSessions(snapshot.sessions);
    final sessionsById = {for (final s in snapshot.sessions) s.id: s};
    final recordPrints = {
      for (final r in snapshot.records) r.id: jsonEncode(r.toJson()),
    };
    var next = _nextSequence;
    final sequences = {
      for (final r in snapshot.records)
        r.id: _recordSequence[r.id] ?? next++,
    };
    final bodyweights = _bodyweightMap(snapshot.bodyweights);
    final draftPrint = _printDrafts(snapshot.draftSets);
    final preferencesPrint = jsonEncode(snapshot.preferences.toJson());

    await db.transaction(() async {
      for (final entry in sessionPrints.entries) {
        if (_sessionPrints[entry.key] != entry.value) {
          await db.sessionsDao.upsert(sessionsById[entry.key]!, now);
        }
      }
      for (final id in _sessionPrints.keys) {
        if (!sessionPrints.containsKey(id)) {
          await db.sessionsDao.softDelete(id, now);
        }
      }

      for (final record in snapshot.records) {
        if (_recordPrints[record.id] != recordPrints[record.id]) {
          await db.personalRecordsDao
              .upsert(record, sequences[record.id]!, now);
        }
      }
      for (final id in _recordPrints.keys) {
        if (!recordPrints.containsKey(id)) {
          await db.personalRecordsDao.softDelete(id, now);
        }
      }

      for (final entry in snapshot.bodyweights) {
        final id = BodyweightDao.idFor(entry.date);
        if (_bodyweights[id] != entry.weightKg) {
          await db.bodyweightDao.upsert(entry, now);
        }
      }
      for (final id in _bodyweights.keys) {
        if (!bodyweights.containsKey(id)) {
          await db.bodyweightDao.softDelete(id, now);
        }
      }

      if (draftPrint != _draftPrint) {
        await db.draftSetsDao.sync(snapshot.draftSets, now);
      }
      if (preferencesPrint != _preferencesPrint) {
        await db.settingsDao.putAll(snapshot.preferences.toSettings(), now);
      }

      if (verify != null) await verify();
    });

    // The transaction committed: remember what is stored now.
    _sessionPrints = sessionPrints;
    _recordPrints = recordPrints;
    _recordSequence = sequences;
    _nextSequence = next;
    _bodyweights = bodyweights;
    _draftPrint = draftPrint;
    _preferencesPrint = preferencesPrint;
  }

  @override
  Future<String?> readMeta(String key) => db.metaDao.read(key);

  @override
  Future<void> writeMeta(String key, String value) =>
      db.metaDao.write(key, value, _now());

  @override
  Future<String> keepSafetyBackup(String backupJson) async {
    final file = await writeBackupFile(
      'safety',
      backupJson,
      keep: _safetyBackupsKept,
    );
    return file.path;
  }

  /// Writes [contents] to a new private backup file named after [prefix]
  /// and flushes it to disk. With [keep], older files with the same prefix
  /// beyond that number are removed.
  Future<File> writeBackupFile(
    String prefix,
    String contents, {
    int? keep,
  }) async {
    final dir = await backupDirectory();
    await dir.create(recursive: true);
    final stamp = _now().toIso8601String().replaceAll(':', '-');
    final file = File('${dir.path}${Platform.pathSeparator}$prefix-$stamp.json');
    await file.writeAsString(contents, flush: true);
    if (await file.readAsString() != contents) {
      throw StorageException('Backup file ${file.path} could not be verified.');
    }
    if (keep != null) {
      final siblings = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith('$prefix-'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      if (siblings.length > keep) {
        for (final old in siblings.take(siblings.length - keep)) {
          await old.delete();
        }
      }
    }
    return file;
  }

  @override
  Future<void> close() => db.close();

  static Map<String, String> _printSessions(List<WorkoutSession> sessions) => {
        for (final s in sessions) s.id: jsonEncode(s.toJson()),
      };

  static Map<String, double> _bodyweightMap(List<BodyweightEntry> entries) => {
        for (final b in entries) BodyweightDao.idFor(b.date): b.weightKg,
      };

  static String _printDrafts(Map<String, List<WorkoutSet>> drafts) =>
      jsonEncode({
        for (final entry in drafts.entries)
          if (entry.value.isNotEmpty)
            entry.key: [for (final s in entry.value) s.toJson()],
      });
}
