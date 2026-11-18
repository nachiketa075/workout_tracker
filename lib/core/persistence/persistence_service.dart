import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../features/today/data/in_memory_bodyweight_repository.dart';
import '../../features/workouts/data/workout_schedule.dart';
import 'app_data_changes.dart';
import 'app_snapshot.dart';
import 'backup_codec.dart';
import 'storage/app_storage.dart';
import 'storage/opened_storage.dart';
import 'storage/platform_storage.dart';
import 'storage/shared_prefs_storage.dart';

/// How a backup is restored.
enum RestoreMode {
  /// Replace all current data with the backup (a safety copy is kept first).
  replace,

  /// Add records from the backup that are not in the app yet; nothing
  /// existing is changed.
  merge,
}

/// What a backup contains, shown before restoring it.
@immutable
class BackupPreview {
  const BackupPreview({
    required this.metadata,
    required this.counts,
    required this.alreadyImportedAt,
    required this.matchesCurrentData,
  });

  final BackupMetadata metadata;
  final Map<String, int> counts;

  /// When this exact backup was restored before, if it was.
  final DateTime? alreadyImportedAt;

  /// Whether the backup holds exactly the data already in the app.
  final bool matchesCurrentData;
}

/// What a restored backup contained.
@immutable
class BackupSummary {
  const BackupSummary({
    required this.workouts,
    required this.bodyweights,
    required this.records,
    this.mode = RestoreMode.replace,
    this.workoutsAdded,
    this.safetyBackup,
  });

  final int workouts;
  final int bodyweights;
  final int records;
  final RestoreMode mode;

  /// For a merge: workouts that were new to the app.
  final int? workoutsAdded;

  /// Where the copy of the replaced data was kept, if one was made.
  final String? safetyBackup;
}

/// Loads the app's data at launch and saves every change.
///
/// Repositories keep the data in memory for the UI and call
/// [AppDataChanges.notify] after each change; this service writes the
/// changes to [AppStorage] (SQLite on Android, browser storage on the web)
/// shortly after, immediately when the app goes to the background, and on
/// demand through [saveNow], which completes only once storage confirms it.
class PersistenceService with WidgetsBindingObserver {
  PersistenceService._();
  static final PersistenceService instance = PersistenceService._();

  /// Key of the data document in browser storage (and on Android before
  /// the SQLite database).
  static const String storageKey = SharedPrefsStorage.dataKey;

  /// Identifies backups made by this app.
  static const String backupAppId = BackupCodec.appId;

  static const Duration _saveDelay = Duration(milliseconds: 300);
  static const String _importsKey = 'imported_backups';

  AppStorage? _storage;
  Timer? _pendingSave;
  /// The write in progress, if any. Later writes wait for it.
  Future<void>? _inFlight;
  bool _restoring = false;
  bool _observing = false;
  String _appVersion = 'unknown';
  String? _startupNotice;
  bool _startupNoticeIsWarning = false;

  /// The latest save failure, or null once saving works again.
  final ValueNotifier<String?> saveError = ValueNotifier<String?>(null);

  /// `sqlite`, `browser`, `device-preferences`, `unavailable` or `none`.
  String get storageKind => _storage?.kind ?? 'none';

  /// A one-time message from startup (e.g. data was moved), if any.
  String? takeStartupNotice() {
    final notice = _startupNotice;
    _startupNotice = null;
    return notice;
  }

  bool get startupNoticeIsWarning => _startupNoticeIsWarning;

  /// Opens storage, loads the saved data into the repositories and starts
  /// saving changes. Call once before `runApp`. [storage] overrides the
  /// platform default (used by tests).
  Future<void> init({AppStorage? storage}) async {
    await _inFlight;
    final opened = storage != null
        ? OpenedStorage(storage)
        : await openPlatformStorage();
    _storage = opened.storage;
    _startupNotice = opened.notice;
    _startupNoticeIsWarning = opened.isWarning;

    final snapshot = await opened.storage.load();
    _apply(snapshot);

    // If an accidental 65 kg bodyweight entry exists, remove it as requested.
    final bwRepo = InMemoryBodyweightRepository.instance;
    final entries65 = bwRepo
        .getAllEntries()
        .where((e) => (e.weightKg - 65.0).abs() < 0.01)
        .toList();
    if (entries65.isNotEmpty) {
      for (final e in entries65) {
        bwRepo.setBodyweight(e.date, null);
      }
      unawaited(opened.storage.save(AppSnapshot.capture()));
    }

    AppDataChanges.listener = _scheduleSave;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    _appVersion = await _readAppVersion();
  }

  void _scheduleSave() {
    if (_restoring || _storage == null) return;
    _pendingSave?.cancel();
    _pendingSave = Timer(_saveDelay, () => unawaited(_saveQuietly()));
  }

  Future<void> _saveQuietly() async {
    try {
      await saveNow();
    } catch (_) {
      // Reported through [saveError]; retried on the next change.
    }
  }

  /// Writes the current data and completes once storage has confirmed it.
  /// Throws if the write failed (the error is also published on
  /// [saveError]). Writes run one at a time, in order.
  Future<void> saveNow() {
    _pendingSave?.cancel();
    _pendingSave = null;
    final storage = _storage;
    if (storage == null) return Future.value();
    final previous = _inFlight;
    final write = previous == null
        ? _write(storage)
        : previous.then((_) => _write(storage));
    final settled = write.catchError((Object _) {});
    _inFlight = settled;
    settled.whenComplete(() {
      if (identical(_inFlight, settled)) _inFlight = null;
    });
    return write;
  }

  /// Captures the current data when the write starts, so a queued write
  /// always stores the latest state.
  Future<void> _write(AppStorage storage) async {
    try {
      await storage.save(AppSnapshot.capture());
      saveError.value = null;
    } catch (error) {
      saveError.value = describeError(error);
      rethrow;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    // Leaving the foreground: write anything still waiting right away.
    if ((_pendingSave?.isActive ?? false) || saveError.value != null) {
      unawaited(_saveQuietly());
    }
  }

  // ---------------------------------------------------------------------------
  // Backup and restore
  // ---------------------------------------------------------------------------

  /// All app data as a versioned JSON backup.
  String exportBackup({DateTime? now}) => BackupCodec.encode(
        AppSnapshot.capture(),
        appVersion: _appVersion,
        schemaVersion: _storage?.schemaVersion,
        platform: kIsWeb ? 'web' : defaultTargetPlatform.name,
        plan: WorkoutSchedule.weeklySchedule,
        now: now,
      );

  /// Suggested file name for a backup made at [now].
  static String backupFileName([DateTime? now]) {
    final t = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'workout-tracker-backup-${t.year}-${two(t.month)}-${two(t.day)}'
        '-${two(t.hour)}${two(t.minute)}.json';
  }

  /// Keeps a private copy of the current data before a destructive action
  /// (e.g. clearing all data). Returns where it was kept, or null when there
  /// is nothing to keep.
  Future<String?> keepSafetyBackup() async {
    final storage = _storage;
    if (storage == null || AppSnapshot.capture().isEmpty) return null;
    return storage.keepSafetyBackup(exportBackup());
  }

  /// Validates a backup and describes it without changing anything. Throws
  /// a [FormatException] if it cannot be restored.
  Future<BackupPreview> previewBackup(String text) async {
    final parsed = BackupCodec.decode(text);
    final imports = await _readImports();
    final at = imports[parsed.fingerprint];
    return BackupPreview(
      metadata: parsed.metadata,
      counts: BackupCodec.countsOf(parsed.snapshot),
      alreadyImportedAt: at == null ? null : DateTime.tryParse(at),
      matchesCurrentData: parsed.fingerprint ==
          BackupCodec.fingerprintOf(AppSnapshot.capture()),
    );
  }

  /// Restores a backup made by [exportBackup] (or by earlier app versions).
  ///
  /// The backup is fully validated first: a damaged or unrelated text throws
  /// a [FormatException] and leaves current data untouched. With
  /// [RestoreMode.replace], a safety copy of the current data is kept before
  /// replacing it. If the restored data cannot be saved, the previous data is
  /// put back and a [StorageException] is thrown.
  Future<BackupSummary> importBackup(
    String text, {
    RestoreMode mode = RestoreMode.replace,
  }) async {
    final parsed = BackupCodec.decode(text);
    final storage = _storage;

    // Make sure everything current is safely stored before restoring.
    await saveNow();
    final before = AppSnapshot.capture();

    String? safetyBackup;
    if (mode == RestoreMode.replace && !before.isEmpty && storage != null) {
      safetyBackup = await storage.keepSafetyBackup(exportBackup());
    }

    final next = mode == RestoreMode.replace
        ? parsed.snapshot
        : before.mergedWith(parsed.snapshot);
    _apply(next);
    try {
      await saveNow();
    } catch (error) {
      _apply(before);
      await _saveQuietly();
      throw StorageException(
        'The backup could not be saved, so nothing was changed. '
        '(${describeError(error)})',
      );
    }

    await _recordImport(parsed.fingerprint);
    return BackupSummary(
      workouts: parsed.snapshot.sessions.length,
      bodyweights: parsed.snapshot.bodyweights.length,
      records: parsed.snapshot.records.length,
      mode: mode,
      workoutsAdded: mode == RestoreMode.merge
          ? next.sessions.length - before.sessions.length
          : null,
      safetyBackup: safetyBackup,
    );
  }

  Future<Map<String, String>> _readImports() async {
    try {
      final raw = await _storage?.readMeta(_importsKey);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
    } catch (_) {
      return {};
    }
  }

  Future<void> _recordImport(String fingerprint) async {
    try {
      final imports = await _readImports();
      imports[fingerprint] = DateTime.now().toIso8601String();
      final recent = imports.entries.toList();
      final kept = recent.length > 50 ? recent.sublist(recent.length - 50) : recent;
      await _storage?.writeMeta(
        _importsKey,
        jsonEncode({for (final e in kept) e.key: e.value}),
      );
    } catch (error) {
      // Only used for the "already restored" hint; never fails a restore.
      debugPrint('PersistenceService: could not record import ($error)');
    }
  }

  // ---------------------------------------------------------------------------

  void _apply(AppSnapshot snapshot) {
    _restoring = true;
    try {
      snapshot.applyToRepositories();
    } finally {
      _restoring = false;
    }
  }

  Future<String> _readAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return 'unknown';
    }
  }

  /// A short, user-facing description of a storage error.
  static String describeError(Object error) {
    if (error is StorageException) return error.message;
    return 'Could not save to this device ($error).';
  }

  /// Stops saving, waits for writes in progress and closes storage (tests).
  @visibleForTesting
  Future<void> shutdownForTest() async {
    detach();
    await _inFlight;
    await _storage?.close();
    _storage = null;
  }

  /// Detaches the change listener and cancels pending writes (tests only).
  @visibleForTesting
  void detach() {
    _pendingSave?.cancel();
    _pendingSave = null;
    if (AppDataChanges.listener == _scheduleSave) {
      AppDataChanges.listener = null;
    }
    if (_observing) {
      WidgetsBinding.instance.removeObserver(this);
      _observing = false;
    }
  }
}
