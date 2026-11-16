import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_snapshot.dart';
import 'app_storage.dart';

/// Stores all data as one JSON document in [SharedPreferences]: the
/// browser's `localStorage` on the web. This is the format every earlier
/// app version used, on Android as well.
class SharedPrefsStorage implements AppStorage {
  SharedPrefsStorage(this._prefs, {this.kind = 'browser'});

  final SharedPreferences _prefs;

  @override
  final String kind;

  /// Key of the data document (unchanged since the first app version).
  static const String dataKey = 'workout_tracker_data_v1';
  static const String _metaPrefix = 'workout_tracker_meta_';
  static const String _safetyKey = 'workout_tracker_safety_backups';
  static const int _safetyBackupsKept = 3;

  /// Unreadable data found on load, kept until it has been preserved.
  String? _unreadable;

  @override
  int? get schemaVersion => null;

  @override
  Future<AppSnapshot> load() async {
    final raw = _prefs.getString(dataKey);
    if (raw == null || raw.isEmpty) return AppSnapshot.empty;
    try {
      return AppSnapshot.fromDataJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error) {
      // Start fresh, but keep the unreadable text instead of overwriting it.
      debugPrint('SharedPrefsStorage: stored data unreadable ($error)');
      _unreadable = raw;
      return AppSnapshot.empty;
    }
  }

  @override
  Future<void> save(AppSnapshot snapshot) async {
    final unreadable = _unreadable;
    if (unreadable != null) {
      final stamp = DateTime.now().toUtc().toIso8601String();
      if (!await _prefs.setString('${dataKey}_unreadable_$stamp', unreadable)) {
        throw const StorageException('Could not preserve unreadable data.');
      }
      _unreadable = null;
    }
    final ok = await _prefs.setString(
      dataKey,
      jsonEncode({'version': 1, ...snapshot.toDataJson()}),
    );
    if (!ok) throw const StorageException('The browser refused to save data.');
  }

  @override
  Future<String?> readMeta(String key) async =>
      _prefs.getString('$_metaPrefix$key');

  @override
  Future<void> writeMeta(String key, String value) async {
    if (!await _prefs.setString('$_metaPrefix$key', value)) {
      throw const StorageException('Could not save app information.');
    }
  }

  @override
  Future<String> keepSafetyBackup(String backupJson) async {
    final kept = _prefs.getStringList(_safetyKey) ?? const <String>[];
    final next = [...kept, backupJson];
    final trimmed = next.length > _safetyBackupsKept
        ? next.sublist(next.length - _safetyBackupsKept)
        : next;
    if (!await _prefs.setStringList(_safetyKey, trimmed)) {
      throw const StorageException('Could not keep a safety copy.');
    }
    return 'this browser';
  }

  @override
  Future<void> close() async {}
}
