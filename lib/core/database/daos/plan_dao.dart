import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../features/achievements/domain/models/achievement.dart';
import '../../../features/workouts/domain/models/daily_workout.dart';
import '../app_database.dart';
import '../tables.dart';

part 'plan_dao.g.dart';

/// Stored copy of the weekly plan. The plan itself is defined in the app;
/// this copy keeps it alongside the user's data for backups and future sync.
@DriftAccessor(tables: [PlanDays, PlanExercises])
class PlanDao extends DatabaseAccessor<AppDatabase> with _$PlanDaoMixin {
  PlanDao(super.db);

  /// Plan exercise row ID.
  static String exerciseIdFor(int weekday, String exerciseName) =>
      '$weekday:$exerciseName';

  /// Makes the stored plan match [plan]. Only changed rows are written;
  /// exercises no longer in the plan are soft-deleted.
  Future<void> sync(List<DailyWorkout> plan, DateTime now) async {
    final days = {
      for (final row in await select(planDays).get()) row.weekday: row,
    };
    final exercises = {
      for (final row in await select(planExercises).get()) row.id: row,
    };
    final kept = <String>{};

    for (final day in plan) {
      final previousTitles = jsonEncode(day.previousTitles);
      final oldDay = days[day.weekday];
      if (oldDay == null ||
          oldDay.dayName != day.dayName ||
          oldDay.title != day.title ||
          oldDay.isRestDay != day.isRestDay ||
          oldDay.previousTitles != previousTitles) {
        await into(planDays).insertOnConflictUpdate(PlanDaysCompanion.insert(
          weekday: Value(day.weekday),
          dayName: day.dayName,
          title: day.title,
          isRestDay: day.isRestDay,
          previousTitles: previousTitles,
          updatedAt: now,
        ));
      }

      for (var i = 0; i < day.exercises.length; i++) {
        final e = day.exercises[i];
        final id = exerciseIdFor(day.weekday, e.name);
        kept.add(id);
        final row = PlanExercisesCompanion.insert(
          id: id,
          weekday: day.weekday,
          position: i,
          exerciseName: e.name,
          exerciseId: Achievement.canonicalExerciseId(e.name),
          targetMuscle: e.targetMuscle,
          isOptional: e.isOptional,
          sets: Value(e.sets),
          reps: Value(e.reps),
          intensity: Value(e.intensity?.name),
          intensityNote: Value(e.intensityNote),
          primaryMuscles: jsonEncode(e.primaryMuscles),
          secondaryMuscles: jsonEncode(e.secondaryMuscles),
          targetDescription: e.targetDescription,
          updatedAt: now,
          deletedAt: const Value(null),
        );
        final old = exercises[id];
        if (old != null && old.deletedAt == null && _same(old, row)) continue;
        await into(planExercises).insertOnConflictUpdate(row);
      }
    }

    for (final old in exercises.values) {
      if (old.deletedAt != null || kept.contains(old.id)) continue;
      await (update(planExercises)..where((e) => e.id.equals(old.id))).write(
        PlanExercisesCompanion(updatedAt: Value(now), deletedAt: Value(now)),
      );
    }
  }

  /// Active plan rows, for backups: days with their exercises in order.
  Future<List<Map<String, Object?>>> export() async {
    final days = await (select(planDays)
          ..orderBy([(d) => OrderingTerm(expression: d.weekday)]))
        .get();
    final exercises = await (select(planExercises)
          ..where((e) => e.deletedAt.isNull())
          ..orderBy([(e) => OrderingTerm(expression: e.position)]))
        .get();
    return [
      for (final day in days)
        {
          'weekday': day.weekday,
          'dayName': day.dayName,
          'title': day.title,
          'isRestDay': day.isRestDay,
          'exercises': [
            for (final e in exercises)
              if (e.weekday == day.weekday) _exerciseJson(e),
          ],
        },
    ];
  }

  static Map<String, Object?> _exerciseJson(PlanExerciseRow e) => {
        'name': e.exerciseName,
        'isOptional': e.isOptional,
        'sets': e.sets,
        'reps': e.reps,
        'intensity': e.intensity,
        'primaryMuscles': jsonDecode(e.primaryMuscles),
        'secondaryMuscles': jsonDecode(e.secondaryMuscles),
        'targetDescription': e.targetDescription,
      };

  static bool _same(PlanExerciseRow old, PlanExercisesCompanion row) =>
      old.weekday == row.weekday.value &&
      old.position == row.position.value &&
      old.exerciseName == row.exerciseName.value &&
      old.targetMuscle == row.targetMuscle.value &&
      old.isOptional == row.isOptional.value &&
      old.sets == row.sets.value &&
      old.reps == row.reps.value &&
      old.intensity == row.intensity.value &&
      old.intensityNote == row.intensityNote.value &&
      old.primaryMuscles == row.primaryMuscles.value &&
      old.secondaryMuscles == row.secondaryMuscles.value &&
      old.targetDescription == row.targetDescription.value;
}
