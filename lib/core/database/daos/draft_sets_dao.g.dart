// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'draft_sets_dao.dart';

// ignore_for_file: type=lint
mixin _$DraftSetsDaoMixin on DatabaseAccessor<AppDatabase> {
  $DraftSetsTable get draftSets => attachedDatabase.draftSets;
  DraftSetsDaoManager get managers => DraftSetsDaoManager(this);
}

class DraftSetsDaoManager {
  final _$DraftSetsDaoMixin _db;
  DraftSetsDaoManager(this._db);
  $$DraftSetsTableTableManager get draftSets =>
      $$DraftSetsTableTableManager(_db.attachedDatabase, _db.draftSets);
}
