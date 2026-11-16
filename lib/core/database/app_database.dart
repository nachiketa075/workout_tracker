import 'package:drift/drift.dart';

import 'daos/bodyweight_dao.dart';
import 'daos/draft_sets_dao.dart';
import 'daos/meta_dao.dart';
import 'daos/personal_records_dao.dart';
import 'daos/plan_dao.dart';
import 'daos/sessions_dao.dart';
import 'daos/settings_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Thrown when the database file was written by a newer app version.
class DatabaseTooNewException implements Exception {
  const DatabaseTooNewException(this.fileVersion, this.appVersion);

  final int fileVersion;
  final int appVersion;

  @override
  String toString() =>
      'This data was saved by a newer version of Workout Tracker (database '
      'v$fileVersion, this app supports v$appVersion). Update the app to open it.';
}

/// The app's single on-device SQLite database.
@DriftDatabase(
  tables: [
    WorkoutSessions,
    SessionExercises,
    SessionSets,
    DraftSets,
    PersonalRecords,
    BodyweightEntries,
    AppSettings,
    PlanDays,
    PlanExercises,
    AppMeta,
  ],
  daos: [
    SessionsDao,
    DraftSetsDao,
    PersonalRecordsDao,
    BodyweightDao,
    SettingsDao,
    PlanDao,
    MetaDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// File name (without extension) of the on-device database.
  static const String fileName = 'workout_tracker';

  /// Bump when the schema changes and add a step to [_upgradeSteps].
  static const int currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Schema upgrade steps: key `n` upgrades a database from version `n` to
  /// `n + 1`. Steps run in order inside drift's migration transaction.
  static final Map<int, Future<void> Function(Migrator m, AppDatabase db)>
      _upgradeSteps = {};

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from > to) {
            // Never touch data written by a newer schema.
            throw DatabaseTooNewException(from, to);
          }
          for (var version = from; version < to; version++) {
            final step = _upgradeSteps[version];
            if (step == null) {
              throw StateError('No migration from schema v$version.');
            }
            await step(m, this);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
