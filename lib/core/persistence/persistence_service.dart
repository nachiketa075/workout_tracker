import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/achievements/data/in_memory_achievement_repository.dart';
import '../../features/achievements/domain/models/achievement.dart';
import '../../features/logging/data/in_memory_log_repository.dart';
import '../../features/logging/domain/models/workout_set.dart';
import '../../features/today/data/in_memory_bodyweight_repository.dart';
import '../../features/today/domain/models/bodyweight_entry.dart';
import '../../features/workouts/data/in_memory_workout_session_repository.dart';
import '../../features/workouts/domain/models/workout_session.dart';
import '../theme/theme_notifier.dart';
import 'app_data_changes.dart';

/// Saves all app data to local device storage and restores it on launch, so
/// workouts, logged sets, personal records, bodyweight check-ins and the
/// theme choice survive closing the app.
///
/// Storage is a single JSON document in [SharedPreferences] (on-device
/// key-value storage; `localStorage` on web). Writes are debounced so rapid
/// edits — e.g. typing a bodyweight — produce one write, not one per change.
class PersistenceService {
  PersistenceService._();
  static final PersistenceService instance = PersistenceService._();

  static const String storageKey = 'workout_tracker_data_v1';
  static const Duration _saveDelay = Duration(milliseconds: 400);

  SharedPreferences? _prefs;
  Timer? _pendingSave;
  bool _restoring = false;

  /// Loads stored data into the repositories and starts listening for
  /// changes. Call once before `runApp`; calling again re-reads storage.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _restore(jsonDecode(raw) as Map<String, dynamic>);
      } catch (error) {
        // Corrupt or incompatible stored data: start fresh rather than crash.
        debugPrint('PersistenceService: ignoring stored data ($error)');
      }
    }
    AppDataChanges.listener = _scheduleSave;
  }

  void _scheduleSave() {
    if (_restoring || _prefs == null) return;
    _pendingSave?.cancel();
    _pendingSave = Timer(_saveDelay, () {
      unawaited(saveNow());
    });
  }

  /// Serializes all repositories and writes them to storage immediately.
  Future<void> saveNow() async {
    final prefs = _prefs;
    if (prefs == null) return;
    _pendingSave?.cancel();
    _pendingSave = null;
    await prefs.setString(storageKey, jsonEncode(_snapshot()));
  }

  Map<String, dynamic> _snapshot() => {
        'version': 1,
        'blackAndWhite': ThemeNotifier.instance.isBlackAndWhite,
        'sessions': [
          for (final session
              in InMemoryWorkoutSessionRepository.instance.getAllSessions())
            session.toJson(),
        ],
        'achievements': [
          for (final achievement
              in InMemoryAchievementRepository.instance.getAllAchievements())
            achievement.toJson(),
        ],
        'bodyweights': [
          for (final entry
              in InMemoryBodyweightRepository.instance.getAllEntries())
            entry.toJson(),
        ],
        'logs': {
          for (final entry
              in InMemoryLogRepository.instance.getAllSets().entries)
            entry.key: [for (final set in entry.value) set.toJson()],
        },
      };

  /// Copy of all app data as readable JSON, for the user to keep as a backup.
  String exportBackup({DateTime? now}) {
    final data = {
      'app': backupAppId,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      ..._snapshot(),
    };
    return const JsonEncoder.withIndent(' ').convert(data);
  }

  /// Replaces all app data with a backup made by [exportBackup] and saves it.
  ///
  /// The whole backup is validated before anything is changed, so a damaged
  /// or unrelated text throws a [FormatException] and leaves current data
  /// untouched.
  Future<BackupSummary> importBackup(String text) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(text.trim());
    } on FormatException {
      throw const FormatException('This is not a Workout Tracker backup.');
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['app'] != backupAppId ||
        decoded['sessions'] is! List) {
      throw const FormatException('This is not a Workout Tracker backup.');
    }
    final _ParsedData parsed;
    try {
      parsed = _parse(decoded);
    } catch (_) {
      throw const FormatException(
        'The backup is incomplete or damaged. Copy it again in full.',
      );
    }
    _apply(parsed);
    await saveNow();
    return BackupSummary(
      workouts: parsed.sessions.length,
      bodyweights: parsed.bodyweights.length,
      records: parsed.achievements.length,
    );
  }

  /// Identifies backups made by this app.
  static const String backupAppId = 'workout_tracker';

  void _restore(Map<String, dynamic> data) => _apply(_parse(data));

  /// Converts stored JSON into models without touching the repositories, so
  /// a parse error cannot leave the app half-restored.
  _ParsedData _parse(Map<String, dynamic> data) {
    final rawLogs = data['logs'] as Map<String, dynamic>? ?? const {};
    return _ParsedData(
      sessions: [
        for (final raw in data['sessions'] as List? ?? const [])
          WorkoutSession.fromJson(raw as Map<String, dynamic>),
      ],
      achievements: [
        for (final raw in data['achievements'] as List? ?? const [])
          Achievement.fromJson(raw as Map<String, dynamic>),
      ],
      bodyweights: [
        for (final raw in data['bodyweights'] as List? ?? const [])
          BodyweightEntry.fromJson(raw as Map<String, dynamic>),
      ],
      logs: {
        for (final entry in rawLogs.entries)
          entry.key: [
            for (final rawSet in entry.value as List)
              WorkoutSet.fromJson(rawSet as Map<String, dynamic>),
          ],
      },
      blackAndWhite: data['blackAndWhite'] as bool? ?? false,
    );
  }

  void _apply(_ParsedData data) {
    _restoring = true;
    try {
      final sessions = InMemoryWorkoutSessionRepository.instance;
      final achievements = InMemoryAchievementRepository.instance;
      final bodyweights = InMemoryBodyweightRepository.instance;
      final logs = InMemoryLogRepository.instance;

      sessions.clear();
      achievements.clear();
      bodyweights.clear();
      logs.clear();

      data.sessions.forEach(sessions.saveSession);
      data.achievements.forEach(achievements.addAchievement);
      for (final entry in data.bodyweights) {
        bodyweights.setBodyweight(entry.date, entry.weightKg);
      }
      for (final entry in data.logs.entries) {
        for (final set in entry.value) {
          logs.addSet(entry.key, set);
        }
      }
      ThemeNotifier.instance.setBlackAndWhite(data.blackAndWhite);
    } finally {
      _restoring = false;
    }
  }

  /// Detaches the change listener and cancels pending writes (tests only).
  @visibleForTesting
  void detach() {
    _pendingSave?.cancel();
    _pendingSave = null;
    if (AppDataChanges.listener == _scheduleSave) {
      AppDataChanges.listener = null;
    }
  }
}

/// What a restored backup contained.
@immutable
class BackupSummary {
  const BackupSummary({
    required this.workouts,
    required this.bodyweights,
    required this.records,
  });

  final int workouts;
  final int bodyweights;
  final int records;
}

class _ParsedData {
  const _ParsedData({
    required this.sessions,
    required this.achievements,
    required this.bodyweights,
    required this.logs,
    required this.blackAndWhite,
  });

  final List<WorkoutSession> sessions;
  final List<Achievement> achievements;
  final List<BodyweightEntry> bodyweights;
  final Map<String, List<WorkoutSet>> logs;
  final bool blackAndWhite;
}
