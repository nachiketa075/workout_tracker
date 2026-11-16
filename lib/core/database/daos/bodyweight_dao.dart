import 'package:drift/drift.dart';

import '../../../features/today/domain/models/bodyweight_entry.dart';
import '../app_database.dart';
import '../tables.dart';

part 'bodyweight_dao.g.dart';

/// Daily bodyweight check-ins, one per calendar date.
@DriftAccessor(tables: [BodyweightEntries])
class BodyweightDao extends DatabaseAccessor<AppDatabase>
    with _$BodyweightDaoMixin {
  BodyweightDao(super.db);

  /// Row ID for [date]: the calendar date as `yyyy-MM-dd`.
  static String idFor(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<List<BodyweightEntry>> loadAll() async {
    final rows = await (select(bodyweightEntries)
          ..where((b) => b.deletedAt.isNull())
          ..orderBy([(b) => OrderingTerm(expression: b.entryDate)]))
        .get();
    return [
      for (final row in rows)
        BodyweightEntry(date: row.entryDate, weightKg: row.weightKg),
    ];
  }

  Future<void> upsert(BodyweightEntry entry, DateTime now) async {
    final id = idFor(entry.date);
    final old = await (select(bodyweightEntries)..where((b) => b.id.equals(id)))
        .getSingleOrNull();
    await into(bodyweightEntries).insertOnConflictUpdate(
      BodyweightEntriesCompanion.insert(
        id: id,
        entryDate: DateTime(entry.date.year, entry.date.month, entry.date.day),
        weightKg: entry.weightKg,
        createdAt: old?.createdAt ?? now,
        updatedAt: now,
        deletedAt: const Value(null),
      ),
    );
  }

  Future<void> softDelete(String id, DateTime now) =>
      (update(bodyweightEntries)
            ..where((b) => b.id.equals(id) & b.deletedAt.isNull()))
          .write(BodyweightEntriesCompanion(
        updatedAt: Value(now),
        deletedAt: Value(now),
      ));

  /// IDs of every bodyweight row, including soft-deleted ones.
  Future<Set<String>> allIds() async =>
      (await (selectOnly(bodyweightEntries)
                ..addColumns([bodyweightEntries.id]))
              .get())
          .map((r) => r.read(bodyweightEntries.id)!)
          .toSet();
}
