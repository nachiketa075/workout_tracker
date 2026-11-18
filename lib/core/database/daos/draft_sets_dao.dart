import 'package:drift/drift.dart';

import '../../../features/logging/domain/models/exercise_equipment.dart';
import '../../../features/logging/domain/models/workout_set.dart';
import '../app_database.dart';
import 'drop_stages_codec.dart';
import '../tables.dart';

part 'draft_sets_dao.g.dart';

/// Sets logged on the Today screen before a workout is completed.
@DriftAccessor(tables: [DraftSets])
class DraftSetsDao extends DatabaseAccessor<AppDatabase>
    with _$DraftSetsDaoMixin {
  DraftSetsDao(super.db);

  /// Active draft sets per exercise, in logging order.
  Future<Map<String, List<WorkoutSet>>> loadAll() async {
    final rows = await (select(draftSets)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([(s) => OrderingTerm(expression: s.position)]))
        .get();
    final result = <String, List<WorkoutSet>>{};
    for (final row in rows) {
      result.putIfAbsent(row.exerciseName, () => []).add(WorkoutSet(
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
    return result;
  }

  /// Makes the stored draft sets match [drafts]: changed or new sets are
  /// written and sets no longer present are soft-deleted.
  Future<void> sync(Map<String, List<WorkoutSet>> drafts, DateTime now) async {
    final existing = {
      for (final row in await select(draftSets).get())
        _key(row.exerciseName, row.setId): row,
    };
    final kept = <String>{};
    for (final entry in drafts.entries) {
      for (var i = 0; i < entry.value.length; i++) {
        final set = entry.value[i];
        final key = _key(entry.key, set.id);
        kept.add(key);
        final old = existing[key];
        final unchanged = old != null &&
            old.deletedAt == null &&
            old.position == i &&
            old.weightKg == set.weightKg &&
            old.reps == set.reps &&
            old.easyReps == set.easyReps &&
            old.mediumReps == set.mediumReps &&
            old.hardReps == set.hardReps &&
            old.isDropSet == set.isDropSet &&
            old.equipment == set.equipment?.name &&
            old.rodWeightKg == set.rodWeightKg &&
            old.dropStages == encodeDropStages(set.drops);
        if (unchanged) continue;
        await into(draftSets).insertOnConflictUpdate(
          DraftSetsCompanion.insert(
            exerciseName: entry.key,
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
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
            deletedAt: const Value(null),
          ),
        );
      }
    }
    for (final old in existing.values) {
      if (old.deletedAt != null ||
          kept.contains(_key(old.exerciseName, old.setId))) {
        continue;
      }
      await (update(draftSets)
            ..where((s) =>
                s.exerciseName.equals(old.exerciseName) &
                s.setId.equals(old.setId)))
          .write(DraftSetsCompanion(
        updatedAt: Value(now),
        deletedAt: Value(now),
      ));
    }
  }

  static String _key(String exerciseName, String setId) =>
      '$exerciseName\u0000$setId';
}
