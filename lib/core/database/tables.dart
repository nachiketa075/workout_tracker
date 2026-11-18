import 'package:drift/drift.dart';

/// Timestamps on every user-data row, ready for a future cloud sync:
/// [deletedAt] is set instead of removing a row so deletions can be synced.
mixin SyncColumns on Table {
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

/// A completed workout. [id] is the app's existing session ID.
@DataClassName('SessionRow')
class WorkoutSessions extends Table with SyncColumns {
  TextColumn get id => text()();
  DateTimeColumn get sessionDate => dateTime()();
  IntColumn get weekday => integer()();
  TextColumn get workoutName => text()();
  TextColumn get dayIdentifier => text()();
  BoolColumn get isCompleted =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// An exercise performed in a completed workout, in logging order.
@DataClassName('SessionExerciseRow')
class SessionExercises extends Table with SyncColumns {
  TextColumn get sessionId => text().references(WorkoutSessions, #id)();
  TextColumn get exerciseName => text()();

  /// Canonical exercise ID (lower-case name), as used by PR tracking.
  TextColumn get exerciseId => text()();
  IntColumn get position => integer()();
  BoolColumn get isCompleted => boolean()();

  @override
  Set<Column> get primaryKey => {sessionId, exerciseName};
}

/// A logged set inside a completed workout.
@DataClassName('SessionSetRow')
class SessionSets extends Table with SyncColumns {
  TextColumn get sessionId => text().references(WorkoutSessions, #id)();
  TextColumn get exerciseName => text()();
  TextColumn get setId => text()();
  IntColumn get position => integer()();
  RealColumn get weightKg => real()();
  IntColumn get reps => integer()();
  IntColumn get easyReps => integer()();
  IntColumn get mediumReps => integer()();
  IntColumn get hardReps => integer()();

  /// Added in schema v2. Older rows read as normal sets without equipment.
  BoolColumn get isDropSet => boolean().withDefault(const Constant(false))();
  TextColumn get equipment => text().nullable()();
  RealColumn get rodWeightKg => real().nullable()();

  /// Added in schema v3: a drop set's drops as a JSON list of
  /// `{weightKg, reps}`, kept inside this one set. Null for normal sets.
  TextColumn get dropStages => text().nullable()();

  @override
  Set<Column> get primaryKey => {sessionId, exerciseName, setId};
}

/// Sets logged on the Today screen that are not part of a completed
/// workout yet.
@DataClassName('DraftSetRow')
class DraftSets extends Table with SyncColumns {
  TextColumn get exerciseName => text()();
  TextColumn get setId => text()();
  IntColumn get position => integer()();
  RealColumn get weightKg => real()();
  IntColumn get reps => integer()();
  IntColumn get easyReps => integer()();
  IntColumn get mediumReps => integer()();
  IntColumn get hardReps => integer()();

  /// Added in schema v2. Older rows read as normal sets without equipment.
  BoolColumn get isDropSet => boolean().withDefault(const Constant(false))();
  TextColumn get equipment => text().nullable()();
  RealColumn get rodWeightKg => real().nullable()();

  /// Added in schema v3: a drop set's drops as a JSON list of
  /// `{weightKg, reps}`, kept inside this one set. Null for normal sets.
  TextColumn get dropStages => text().nullable()();

  @override
  Set<Column> get primaryKey => {exerciseName, setId};
}

/// A personal record. [sequence] keeps the order records were achieved in.
@DataClassName('PersonalRecordRow')
class PersonalRecords extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get exerciseId => text()();
  TextColumn get exerciseName => text()();
  TextColumn get recordType => text()();
  RealColumn get weightKg => real()();
  IntColumn get reps => integer()();
  RealColumn get volume => real()();
  DateTimeColumn get achievedAt => dateTime()();
  TextColumn get previousBest => text()();
  TextColumn get sourceSessionId => text()();
  IntColumn get sequence => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A daily bodyweight check-in. [id] is the date as `yyyy-MM-dd`.
@DataClassName('BodyweightRow')
class BodyweightEntries extends Table with SyncColumns {
  TextColumn get id => text()();
  DateTimeColumn get entryDate => dateTime()();
  RealColumn get weightKg => real()();

  @override
  Set<Column> get primaryKey => {id};
}

/// User preferences as JSON-encoded values (theme, rest timer, ...).
@DataClassName('SettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

/// A day of the weekly plan (synced from the plan defined in the app).
@DataClassName('PlanDayRow')
class PlanDays extends Table {
  IntColumn get weekday => integer()();
  TextColumn get dayName => text()();
  TextColumn get title => text()();
  BoolColumn get isRestDay => boolean()();

  /// JSON list of earlier titles of this routine.
  TextColumn get previousTitles => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {weekday};
}

/// An exercise in the weekly plan. [id] is `weekday:exerciseName`.
@DataClassName('PlanExerciseRow')
class PlanExercises extends Table {
  TextColumn get id => text()();
  IntColumn get weekday => integer().references(PlanDays, #weekday)();
  IntColumn get position => integer()();
  TextColumn get exerciseName => text()();
  TextColumn get exerciseId => text()();
  TextColumn get targetMuscle => text()();
  BoolColumn get isOptional => boolean()();
  IntColumn get sets => integer().nullable()();
  TextColumn get reps => text().nullable()();
  TextColumn get intensity => text().nullable()();
  TextColumn get intensityNote => text().nullable()();

  /// JSON lists of muscle labels.
  TextColumn get primaryMuscles => text()();
  TextColumn get secondaryMuscles => text()();
  TextColumn get targetDescription => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Internal bookkeeping (migration markers, imported backups, ...).
@DataClassName('MetaRow')
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}
