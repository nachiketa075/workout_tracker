import 'package:drift/drift.dart';

import '../../../features/achievements/domain/models/achievement.dart';
import '../app_database.dart';
import '../tables.dart';

part 'personal_records_dao.g.dart';

/// Personal records, kept in the order they were achieved.
@DriftAccessor(tables: [PersonalRecords])
class PersonalRecordsDao extends DatabaseAccessor<AppDatabase>
    with _$PersonalRecordsDaoMixin {
  PersonalRecordsDao(super.db);

  /// Active records with their sequence numbers, oldest first.
  Future<List<(Achievement, int)>> loadAll() async {
    final rows = await (select(personalRecords)
          ..where((r) => r.deletedAt.isNull())
          ..orderBy([(r) => OrderingTerm(expression: r.sequence)]))
        .get();
    return [for (final row in rows) (_toModel(row), row.sequence)];
  }

  Future<void> upsert(Achievement record, int sequence, DateTime now) async {
    final old = await (select(personalRecords)
          ..where((r) => r.id.equals(record.id)))
        .getSingleOrNull();
    await into(personalRecords).insertOnConflictUpdate(
      PersonalRecordsCompanion.insert(
        id: record.id,
        exerciseId: record.exerciseId,
        exerciseName: record.exerciseName,
        recordType: record.type.name,
        weightKg: record.weightKg,
        reps: record.reps,
        volume: record.volume,
        achievedAt: record.date,
        previousBest: record.previousBest,
        sourceSessionId: record.sourceSessionId,
        sequence: sequence,
        createdAt: old?.createdAt ?? now,
        updatedAt: now,
        deletedAt: const Value(null),
      ),
    );
  }

  Future<void> softDelete(String id, DateTime now) =>
      (update(personalRecords)
            ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
          .write(PersonalRecordsCompanion(
        updatedAt: Value(now),
        deletedAt: Value(now),
      ));

  /// Highest sequence number used so far (including deleted rows).
  Future<int> maxSequence() async {
    final max = personalRecords.sequence.max();
    final row =
        await (selectOnly(personalRecords)..addColumns([max])).getSingle();
    return row.read(max) ?? -1;
  }

  /// IDs of every record row, including soft-deleted ones.
  Future<Set<String>> allIds() async =>
      (await (selectOnly(personalRecords)..addColumns([personalRecords.id]))
              .get())
          .map((r) => r.read(personalRecords.id)!)
          .toSet();

  Future<int> countActive() async {
    final count = personalRecords.id.count();
    final row = await (selectOnly(personalRecords)
          ..addColumns([count])
          ..where(personalRecords.deletedAt.isNull()))
        .getSingle();
    return row.read(count) ?? 0;
  }

  static Achievement _toModel(PersonalRecordRow row) => Achievement(
        id: row.id,
        exerciseId: row.exerciseId,
        exerciseName: row.exerciseName,
        type: AchievementType.values.asNameMap()[row.recordType] ??
            AchievementType.weightPR,
        weightKg: row.weightKg,
        reps: row.reps,
        volume: row.volume,
        date: row.achievedAt,
        previousBest: row.previousBest,
        sourceSessionId: row.sourceSessionId,
      );
}
