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

  void _restore(Map<String, dynamic> data) {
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

      for (final raw in data['sessions'] as List? ?? const []) {
        sessions.saveSession(
          WorkoutSession.fromJson(raw as Map<String, dynamic>),
        );
      }
      for (final raw in data['achievements'] as List? ?? const []) {
        achievements.addAchievement(
          Achievement.fromJson(raw as Map<String, dynamic>),
        );
      }
      for (final raw in data['bodyweights'] as List? ?? const []) {
        final entry = BodyweightEntry.fromJson(raw as Map<String, dynamic>);
        bodyweights.setBodyweight(entry.date, entry.weightKg);
      }
      final rawLogs = data['logs'] as Map<String, dynamic>? ?? const {};
      for (final entry in rawLogs.entries) {
        for (final rawSet in entry.value as List) {
          logs.addSet(
            entry.key,
            WorkoutSet.fromJson(rawSet as Map<String, dynamic>),
          );
        }
      }
      ThemeNotifier.instance
          .setBlackAndWhite(data['blackAndWhite'] as bool? ?? false);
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
