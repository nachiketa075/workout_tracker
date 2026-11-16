import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'settings_dao.g.dart';

/// User preferences stored as key / JSON value pairs.
@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<Map<String, String>> loadAll() async => {
        for (final row in await select(appSettings).get()) row.key: row.value,
      };

  /// Writes the values that differ from what is stored.
  Future<void> putAll(Map<String, String> values, DateTime now) async {
    final current = await loadAll();
    for (final entry in values.entries) {
      if (current[entry.key] == entry.value) continue;
      await into(appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: entry.key,
          value: entry.value,
          updatedAt: now,
        ),
      );
    }
  }
}
