import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../features/achievements/data/in_memory_achievement_repository.dart';
import '../../features/achievements/domain/models/achievement.dart';
import '../../features/logging/data/in_memory_log_repository.dart';
import '../../features/logging/domain/models/workout_set.dart';
import '../../features/logging/domain/services/equipment_preferences.dart';
import '../../features/logging/domain/services/rest_timer.dart';
import '../../features/today/data/in_memory_bodyweight_repository.dart';
import '../../features/today/domain/models/bodyweight_entry.dart';
import '../../features/workouts/data/in_memory_workout_session_repository.dart';
import '../../features/workouts/domain/models/workout_session.dart';
import '../theme/theme_notifier.dart';

/// User preferences that are saved with the app's data.
@immutable
class AppPreferences {
  const AppPreferences({
    this.blackAndWhite = false,
    this.restTimerSeconds = 90,
    this.restTimerAutoStart = true,
    this.exerciseEquipment = const {},
    this.defaultBarWeightKg,
  });

  final bool blackAndWhite;
  final int restTimerSeconds;
  final bool restTimerAutoStart;

  /// Remembered equipment and custom bar per exercise.
  final Map<String, EquipmentChoice> exerciseEquipment;

  /// Default barbell / rod weight for every barbell exercise (null = unset).
  final double? defaultBarWeightKg;

  static AppPreferences capture() => AppPreferences(
        blackAndWhite: ThemeNotifier.instance.isBlackAndWhite,
        restTimerSeconds: RestTimer.instance.presetSeconds,
        restTimerAutoStart: RestTimer.instance.autoStart,
        exerciseEquipment: EquipmentPreferences.instance.all,
        defaultBarWeightKg: EquipmentPreferences.instance.defaultBarWeightKg,
      );

  void apply() {
    ThemeNotifier.instance.setBlackAndWhite(blackAndWhite);
    RestTimer.instance.restorePreferences(
      seconds: restTimerSeconds,
      autoStart: restTimerAutoStart,
    );
    EquipmentPreferences.instance.restore(
      defaultBarWeightKg: defaultBarWeightKg,
      choices: exerciseEquipment,
    );
  }

  /// These preferences with equipment settings from [other] added where
  /// none exist here (used when merging a backup).
  AppPreferences withMissingEquipmentFrom(AppPreferences other) =>
      AppPreferences(
        blackAndWhite: blackAndWhite,
        restTimerSeconds: restTimerSeconds,
        restTimerAutoStart: restTimerAutoStart,
        exerciseEquipment: {...other.exerciseEquipment, ...exerciseEquipment},
        defaultBarWeightKg: defaultBarWeightKg ?? other.defaultBarWeightKg,
      );

  /// Every key is always present (null when unset), so clearing a value is
  /// saved as well.
  Map<String, Object?> toJson() => {
        'blackAndWhite': blackAndWhite,
        'restTimerSeconds': restTimerSeconds,
        'restTimerAutoStart': restTimerAutoStart,
        'exerciseEquipment': {
          for (final entry in exerciseEquipment.entries)
            entry.key: entry.value.toJson(),
        },
        'defaultBarWeightKg': defaultBarWeightKg,
      };

  /// Reads preferences, falling back to defaults for missing or invalid
  /// values. [legacyBlackAndWhite] is the old top-level theme flag.
  factory AppPreferences.fromJson(
    Map<String, dynamic>? json, {
    bool? legacyBlackAndWhite,
  }) {
    const defaults = AppPreferences();
    final seconds = json?['restTimerSeconds'];
    final equipment = json?['exerciseEquipment'];
    final defaultBar = json?['defaultBarWeightKg'];
    return AppPreferences(
      blackAndWhite: json?['blackAndWhite'] as bool? ??
          legacyBlackAndWhite ??
          defaults.blackAndWhite,
      restTimerSeconds: seconds is int && seconds > 0
          ? seconds
          : defaults.restTimerSeconds,
      restTimerAutoStart:
          json?['restTimerAutoStart'] as bool? ?? defaults.restTimerAutoStart,
      exerciseEquipment: {
        if (equipment is Map)
          for (final entry in equipment.entries)
            if (entry.key is String &&
                EquipmentChoice.fromJson(entry.value) != null)
              entry.key as String: EquipmentChoice.fromJson(entry.value)!,
      },
      defaultBarWeightKg:
          defaultBar is num && defaultBar >= 0 ? defaultBar.toDouble() : null,
    );
  }

  /// Key / JSON-value pairs for the settings table.
  Map<String, String> toSettings() => {
        for (final entry in toJson().entries) entry.key: jsonEncode(entry.value),
      };

  factory AppPreferences.fromSettings(Map<String, String> settings) =>
      AppPreferences.fromJson({
        for (final entry in settings.entries)
          entry.key: _tryDecode(entry.value),
      });

  static Object? _tryDecode(String value) {
    try {
      return jsonDecode(value);
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      blackAndWhite == other.blackAndWhite &&
      restTimerSeconds == other.restTimerSeconds &&
      restTimerAutoStart == other.restTimerAutoStart &&
      mapEquals(exerciseEquipment, other.exerciseEquipment) &&
      defaultBarWeightKg == other.defaultBarWeightKg;

  @override
  int get hashCode => Object.hash(
        blackAndWhite,
        restTimerSeconds,
        restTimerAutoStart,
        Object.hashAllUnordered(exerciseEquipment.entries
            .map((e) => Object.hash(e.key, e.value))),
        defaultBarWeightKg,
      );
}

/// Everything the app saves: completed workouts, personal records,
/// bodyweight check-ins, today's not-yet-completed sets and preferences.
///
/// Independent of where it is stored (SQLite on Android, browser storage on
/// the web) and of the backup file format.
@immutable
class AppSnapshot {
  const AppSnapshot({
    this.sessions = const [],
    this.records = const [],
    this.bodyweights = const [],
    this.draftSets = const {},
    this.preferences = const AppPreferences(),
  });

  final List<WorkoutSession> sessions;

  /// Personal records in the order they were achieved (oldest first).
  final List<Achievement> records;
  final List<BodyweightEntry> bodyweights;

  /// Sets logged on the Today screen, per exercise name.
  final Map<String, List<WorkoutSet>> draftSets;
  final AppPreferences preferences;

  static const AppSnapshot empty = AppSnapshot();

  bool get isEmpty =>
      sessions.isEmpty &&
      records.isEmpty &&
      bodyweights.isEmpty &&
      draftSets.values.every((sets) => sets.isEmpty);

  int get sessionSetCount => sessions.fold(
        0,
        (sum, s) => sum + s.exerciseSets.values.fold(0, (n, l) => n + l.length),
      );

  int get draftSetCount =>
      draftSets.values.fold(0, (sum, sets) => sum + sets.length);

  /// Reads the current contents of the app's repositories.
  static AppSnapshot capture() => AppSnapshot(
        sessions: InMemoryWorkoutSessionRepository.instance.getAllSessions(),
        records:
            InMemoryAchievementRepository.instance.getAllInInsertionOrder(),
        bodyweights: InMemoryBodyweightRepository.instance.getAllEntries(),
        draftSets: InMemoryLogRepository.instance.getAllSets(),
        preferences: AppPreferences.capture(),
      );

  /// Replaces the repositories' contents with this snapshot.
  void applyToRepositories() {
    final sessionRepo = InMemoryWorkoutSessionRepository.instance;
    final recordRepo = InMemoryAchievementRepository.instance;
    final bodyweightRepo = InMemoryBodyweightRepository.instance;
    final logRepo = InMemoryLogRepository.instance;

    sessionRepo.clear();
    recordRepo.clear();
    bodyweightRepo.clear();
    logRepo.clear();

    sessions.forEach(sessionRepo.saveSession);
    records.forEach(recordRepo.addAchievement);
    for (final entry in bodyweights) {
      bodyweightRepo.setBodyweight(entry.date, entry.weightKg);
    }
    for (final entry in draftSets.entries) {
      for (final set in entry.value) {
        logRepo.addSet(entry.key, set);
      }
    }
    preferences.apply();
  }

  /// Adds everything from [incoming] that this snapshot does not have yet.
  /// On any ID conflict the existing record is kept; nothing is overwritten.
  AppSnapshot mergedWith(AppSnapshot incoming) {
    final sessionIds = {for (final s in sessions) s.id};
    final recordIds = {for (final r in records) r.id};
    final bodyweightDays = {for (final b in bodyweights) _dayKey(b.date)};
    final mergedDrafts = <String, List<WorkoutSet>>{
      for (final entry in draftSets.entries) entry.key: [...entry.value],
    };
    for (final entry in incoming.draftSets.entries) {
      final target = mergedDrafts.putIfAbsent(entry.key, () => []);
      final ids = {for (final s in target) s.id};
      target.addAll(entry.value.where((s) => !ids.contains(s.id)));
    }
    return AppSnapshot(
      sessions: [
        ...sessions,
        ...incoming.sessions.where((s) => !sessionIds.contains(s.id)),
      ],
      records: [
        ...records,
        ...incoming.records.where((r) => !recordIds.contains(r.id)),
      ],
      bodyweights: [
        ...bodyweights,
        ...incoming.bodyweights
            .where((b) => !bodyweightDays.contains(_dayKey(b.date))),
      ],
      draftSets: mergedDrafts,
      preferences: preferences.withMissingEquipmentFrom(incoming.preferences),
    );
  }

  /// JSON for the data part of storage blobs and backup files. Compatible
  /// with the format earlier app versions read.
  Map<String, dynamic> toDataJson() => {
        'sessions': [for (final s in sessions) s.toJson()],
        'achievements': [for (final r in records) r.toJson()],
        'achievementsOrder': 'oldest-first',
        'bodyweights': [for (final b in bodyweights) b.toJson()],
        'logs': {
          for (final entry in draftSets.entries)
            if (entry.value.isNotEmpty)
              entry.key: [for (final set in entry.value) set.toJson()],
        },
        'preferences': preferences.toJson(),
        // Read by earlier app versions.
        'blackAndWhite': preferences.blackAndWhite,
      };

  /// Parses [toDataJson] output, including data saved by earlier versions
  /// (which listed records newest first). Throws on malformed data so a
  /// damaged source can never be half-applied.
  factory AppSnapshot.fromDataJson(Map<String, dynamic> data) {
    final rawLogs = data['logs'] as Map<String, dynamic>? ?? const {};
    final records = [
      for (final raw in data['achievements'] as List? ?? const [])
        Achievement.fromJson(raw as Map<String, dynamic>),
    ];
    final oldestFirst = data['achievementsOrder'] == 'oldest-first';
    return AppSnapshot(
      sessions: [
        for (final raw in data['sessions'] as List? ?? const [])
          WorkoutSession.fromJson(raw as Map<String, dynamic>),
      ],
      records: oldestFirst ? records : records.reversed.toList(),
      bodyweights: [
        for (final raw in data['bodyweights'] as List? ?? const [])
          BodyweightEntry.fromJson(raw as Map<String, dynamic>),
      ],
      draftSets: {
        for (final entry in rawLogs.entries)
          entry.key: [
            for (final rawSet in entry.value as List)
              WorkoutSet.fromJson(rawSet as Map<String, dynamic>),
          ],
      },
      preferences: AppPreferences.fromJson(
        data['preferences'] as Map<String, dynamic>?,
        legacyBlackAndWhite: data['blackAndWhite'] as bool?,
      ),
    );
  }

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
}
