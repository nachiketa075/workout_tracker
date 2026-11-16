// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bodyweight_dao.dart';

// ignore_for_file: type=lint
mixin _$BodyweightDaoMixin on DatabaseAccessor<AppDatabase> {
  $BodyweightEntriesTable get bodyweightEntries =>
      attachedDatabase.bodyweightEntries;
  BodyweightDaoManager get managers => BodyweightDaoManager(this);
}

class BodyweightDaoManager {
  final _$BodyweightDaoMixin _db;
  BodyweightDaoManager(this._db);
  $$BodyweightEntriesTableTableManager get bodyweightEntries =>
      $$BodyweightEntriesTableTableManager(
        _db.attachedDatabase,
        _db.bodyweightEntries,
      );
}
