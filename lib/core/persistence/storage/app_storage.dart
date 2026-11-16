import '../app_snapshot.dart';

/// Thrown when data could not be written to (or read from) storage.
class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Where the app's data is kept: SQLite on Android, browser storage on the
/// web. The rest of the app goes through `PersistenceService`, never
/// directly to a database.
abstract class AppStorage {
  /// Storage engine: `sqlite`, `browser` or `device-preferences`.
  String get kind;

  /// Database schema version, when the storage has one.
  int? get schemaVersion;

  /// Reads everything stored.
  Future<AppSnapshot> load();

  /// Stores [snapshot]. Completes only once the write is confirmed and
  /// throws a [StorageException] (or the underlying error) otherwise.
  Future<void> save(AppSnapshot snapshot);

  Future<String?> readMeta(String key);
  Future<void> writeMeta(String key, String value);

  /// Keeps a private copy of [backupJson] before data is replaced. Returns a
  /// short description of where it was kept.
  Future<String> keepSafetyBackup(String backupJson);

  Future<void> close();
}

/// Used when the on-device database cannot be opened: shows nothing and
/// refuses to save, so a broken database is never silently replaced.
class UnavailableStorage implements AppStorage {
  UnavailableStorage(this.reason);

  final String reason;

  @override
  String get kind => 'unavailable';

  @override
  int? get schemaVersion => null;

  StorageException get _error =>
      StorageException('Your workout database is unavailable: $reason');

  @override
  Future<AppSnapshot> load() async => AppSnapshot.empty;

  @override
  Future<void> save(AppSnapshot snapshot) async => throw _error;

  @override
  Future<String?> readMeta(String key) async => null;

  @override
  Future<void> writeMeta(String key, String value) async => throw _error;

  @override
  Future<String> keepSafetyBackup(String backupJson) async => throw _error;

  @override
  Future<void> close() async {}
}
