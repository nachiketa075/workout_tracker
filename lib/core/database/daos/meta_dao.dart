import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'meta_dao.g.dart';

/// Internal key/value bookkeeping (migration markers, import history).
@DriftAccessor(tables: [AppMeta])
class MetaDao extends DatabaseAccessor<AppDatabase> with _$MetaDaoMixin {
  MetaDao(super.db);

  Future<String?> read(String key) async =>
      (await (select(appMeta)..where((m) => m.key.equals(key)))
              .getSingleOrNull())
          ?.value;

  Future<void> write(String key, String value, DateTime now) =>
      into(appMeta).insertOnConflictUpdate(
        AppMetaCompanion.insert(key: key, value: value, updatedAt: now),
      );
}
