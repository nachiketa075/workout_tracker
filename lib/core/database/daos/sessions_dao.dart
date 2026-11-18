import 'package:drift/drift.dart';

import '../../../features/achievements/domain/models/achievement.dart';
import '../../../features/logging/domain/models/exercise_equipment.dart';
import '../../../features/logging/domain/models/workout_set.dart';
import '../../../features/workouts/domain/models/workout_session.dart';
import '../app_database.dart';
import 'drop_stages_codec.dart';
import '../tables.dart';

part 'sessions_dao.g.dart';

/// Completed workouts with their exercises and sets.
@DriftAccessor(tables: [WorkoutSessions, SessionExercises, SessionSets])
class SessionsDao extends DatabaseAccessor<AppDatabase>
    with _$SessionsDaoMixin {
  SessionsDao(super.db);

  /// All active (not deleted) sessions with exercises and sets in order.
  Future<List<WorkoutSession>> loadAll() async {
    final sessionRows = await (select(workoutSessions)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([(s) => OrderingTerm(expression: s.sessionDate)]))
        .get();
    final exerciseRows = await (select(sessionExercises)
          ..where((e) => e.deletedAt.isNull())
          ..orderBy([(e) => OrderingTerm(expression: e.position)]))
        .get();
    final setRows = await (select(sessionSets)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([(s) => OrderingTerm(expression: s.position)]))
        .get();

    final setsByExercise = <String, List<WorkoutSet>>{};
    for (final row in setRows) {
      setsByExercise
          .putIfAbsent(_childKey(row.sessionId, row.exerciseName), () => [])
          .add(WorkoutSet(
            id: row.setId,
            weightKg: row.weightKg,
            reps: row.reps,
            easyReps: row.easyReps,
            mediumReps: row.mediumReps,
            hardReps: row.hardReps,
            isDropSet: row.isDropSet,
            equipment: ExerciseEquipment.tryParse(row.equipment),
            rodWeightKg: row.rodWeightKg,
            drops: decodeDropStages(row.dropStages),
          ));
    }
    final exercisesBySession = <String, List<SessionExerciseRow>>{};
    for (final row in exerciseRows) {
      exercisesBySession.putIfAbsent(row.sessionId, () => []).add(row);
    }

    return [
      for (final row in sessionRows)
        WorkoutSession(
          id: row.id,
          date: row.sessionDate,
          weekday: row.weekday,
          workoutName: row.workoutName,
          customDayIdentifier: row.dayIdentifier,
          exerciseSets: {
            for (final exercise in exercisesBySession[row.id] ?? const [])
              exercise.exerciseName: List.unmodifiable(
                setsByExercise[_childKey(row.id, exercise.exerciseName)] ??
                    const <WorkoutSet>[],
              ),
          },
        ),
    ];
  }

  /// Inserts or updates [session], its exercises and sets. Rows that did not
  /// change are left untouched; exercises and sets no longer in the session
  /// are soft-deleted.
  Future<void> upsert(WorkoutSession session, DateTime now) async {
    await into(workoutSessions).insert(
      WorkoutSessionsCompanion.insert(
        id: session.id,
        sessionDate: session.date,
        weekday: session.weekday,
        workoutName: session.workoutName,
        dayIdentifier: session.workoutDayIdentifier,
        createdAt: now,
        updatedAt: now,
      ),
      onConflict: DoUpdate(
        (_) => WorkoutSessionsCompanion(
          sessionDate: Value(session.date),
          weekday: Value(session.weekday),
          workoutName: Value(session.workoutName),
          dayIdentifier: Value(session.workoutDayIdentifier),
          isCompleted: const Value(true),
          updatedAt: Value(now),
          deletedAt: const Value(null),
        ),
      ),
    );

    final existingExercises = {
      for (final row in await (select(sessionExercises)
            ..where((e) => e.sessionId.equals(session.id)))
          .get())
        row.exerciseName: row,
    };
    final existingSets = {
      for (final row in await (select(sessionSets)
            ..where((s) => s.sessionId.equals(session.id)))
          .get())
        _setKey(row.exerciseName, row.setId): row,
    };

    final keptExercises = <String>{};
    final keptSets = <String>{};
    var exercisePosition = 0;
    for (final entry in session.exerciseSets.entries) {
      final name = entry.key;
      keptExercises.add(name);
      final old = existingExercises[name];
      final completed = entry.value.isNotEmpty;
      if (old == null ||
          old.deletedAt != null ||
          old.position != exercisePosition ||
          old.isCompleted != completed) {
        await into(sessionExercises).insertOnConflictUpdate(
          SessionExercisesCompanion.insert(
            sessionId: session.id,
            exerciseName: name,
            exerciseId: Achievement.canonicalExerciseId(name),
            position: exercisePosition,
            isCompleted: completed,
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
            deletedAt: const Value(null),
          ),
        );
      }
      exercisePosition++;

      for (var i = 0; i < entry.value.length; i++) {
        final set = entry.value[i];
        final key = _setKey(name, set.id);
        keptSets.add(key);
        final oldSet = existingSets[key];
        if (oldSet == null ||
            oldSet.deletedAt != null ||
            oldSet.position != i ||
            !_sameSet(oldSet, set)) {
          await into(sessionSets).insertOnConflictUpdate(
            SessionSetsCompanion.insert(
              sessionId: session.id,
              exerciseName: name,
              setId: set.id,
              position: i,
              weightKg: set.weightKg,
              reps: set.reps,
              easyReps: set.easyReps,
              mediumReps: set.mediumReps,
              hardReps: set.hardReps,
              isDropSet: Value(set.isDropSet),
              equipment: Value(set.equipment?.name),
              rodWeightKg: Value(set.rodWeightKg),
              dropStages: Value(encodeDropStages(set.drops)),
              createdAt: oldSet?.createdAt ?? now,
              updatedAt: now,
              deletedAt: const Value(null),
            ),
          );
        }
      }
    }

    for (final old in existingExercises.values) {
      if (old.deletedAt == null && !keptExercises.contains(old.exerciseName)) {
        await (update(sessionExercises)
              ..where((e) =>
                  e.sessionId.equals(session.id) &
                  e.exerciseName.equals(old.exerciseName)))
            .write(SessionExercisesCompanion(
          updatedAt: Value(now),
          deletedAt: Value(now),
        ));
      }
    }
    for (final old in existingSets.values) {
      if (old.deletedAt == null &&
          !keptSets.contains(_setKey(old.exerciseName, old.setId))) {
        await (update(sessionSets)
              ..where((s) =>
                  s.sessionId.equals(session.id) &
                  s.exerciseName.equals(old.exerciseName) &
                  s.setId.equals(old.setId)))
            .write(SessionSetsCompanion(
          updatedAt: Value(now),
          deletedAt: Value(now),
        ));
      }
    }
  }

  /// Soft-deletes a session with its exercises and sets.
  Future<void> softDelete(String sessionId, DateTime now) async {
    await (update(workoutSessions)
          ..where((s) => s.id.equals(sessionId) & s.deletedAt.isNull()))
        .write(WorkoutSessionsCompanion(
            updatedAt: Value(now), deletedAt: Value(now)));
    await (update(sessionExercises)
          ..where((e) => e.sessionId.equals(sessionId) & e.deletedAt.isNull()))
        .write(SessionExercisesCompanion(
            updatedAt: Value(now), deletedAt: Value(now)));
    await (update(sessionSets)
          ..where((s) => s.sessionId.equals(sessionId) & s.deletedAt.isNull()))
        .write(SessionSetsCompanion(
            updatedAt: Value(now), deletedAt: Value(now)));
  }

  /// IDs of every session row, including soft-deleted ones.
  Future<Set<String>> allIds() async =>
      (await (selectOnly(workoutSessions)..addColumns([workoutSessions.id]))
              .get())
          .map((r) => r.read(workoutSessions.id)!)
          .toSet();

  Future<int> countActiveSessions() => _count(
      workoutSessions, workoutSessions.deletedAt.isNull(), workoutSessions.id);

  Future<int> countActiveSets() =>
      _count(sessionSets, sessionSets.deletedAt.isNull(), sessionSets.setId);

  Future<int> _count(
    TableInfo table,
    Expression<bool> where,
    Expression<Object> column,
  ) async {
    final count = column.count();
    final row = await (selectOnly(table)
          ..addColumns([count])
          ..where(where))
        .getSingle();
    return row.read(count) ?? 0;
  }

  static String _childKey(String sessionId, String exerciseName) =>
      '$sessionId\u0000$exerciseName';

  static String _setKey(String exerciseName, String setId) =>
      '$exerciseName\u0000$setId';

  static bool _sameSet(SessionSetRow row, WorkoutSet set) =>
      row.weightKg == set.weightKg &&
      row.reps == set.reps &&
      row.easyReps == set.easyReps &&
      row.mediumReps == set.mediumReps &&
      row.hardReps == set.hardReps &&
      row.isDropSet == set.isDropSet &&
      row.equipment == set.equipment?.name &&
      row.rodWeightKg == set.rodWeightKg &&
      row.dropStages == encodeDropStages(set.drops);
}
