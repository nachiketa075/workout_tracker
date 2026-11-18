import 'package:drift/drift.dart';

import 'app_database.steps.dart';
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

  /// Bump when the schema changes, run `dart run drift_dev make-migrations`
  /// and add the new step to [_upgrade].
  static const int currentSchemaVersion = 3;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Schema upgrades, one step per version. Each step uses drift's frozen
  /// snapshot of that version (app_database.steps.dart), so old steps keep
  /// working when tables change later. Steps run inside drift's migration
  /// transaction.
  static final OnUpgrade _upgrade = stepByStep(
    // v1 → v2: drop sets and equipment on logged sets. Columns are added
    // with safe defaults; existing rows are kept unchanged.
    from1To2: (m, schema) async {
      await m.addColumn(schema.sessionSets, schema.sessionSets.isDropSet);
      await m.addColumn(schema.sessionSets, schema.sessionSets.equipment);
      await m.addColumn(schema.sessionSets, schema.sessionSets.rodWeightKg);
      await m.addColumn(schema.draftSets, schema.draftSets.isDropSet);
      await m.addColumn(schema.draftSets, schema.draftSets.equipment);
      await m.addColumn(schema.draftSets, schema.draftSets.rodWeightKg);
    },
    // v2 → v3: a drop set's drops are stored inside the set itself.
    from2To3: (m, schema) async {
      await m.addColumn(schema.sessionSets, schema.sessionSets.dropStages);
      await m.addColumn(schema.draftSets, schema.draftSets.dropStages);
    },
  );

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from > to) {
            // Never touch data written by a newer schema.
            throw DatabaseTooNewException(from, to);
          }
          await _upgrade(m, from, to);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
