import 'package:flutter/foundation.dart';

/// Categories of Personal Records automatically detected on workout completion.
enum AchievementType {
  weightPR('Weight PR'),
  repPR('Rep PR'),
  volumePR('Volume PR');

  const AchievementType(this.label);
  final String label;
}

/// Immutable milestone record representing a Personal Record achieved during
/// a completed workout session.
///
/// Achievement records are append-only: newer records never overwrite or remove
/// previously achieved milestones.
@immutable
class Achievement {
  const Achievement({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.type,
    required this.weightKg,
    required this.reps,
    required this.volume,
    required this.date,
    required this.previousBest,
    required this.sourceSessionId,
  });

  final String id;
  final String exerciseId;
  final String exerciseName;
  final AchievementType type;
  final double weightKg;
  final int reps;
  final double volume;
  final DateTime date;
  final String previousBest;
  final String sourceSessionId;

  /// Serializes this achievement for local storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'type': type.name,
        'weightKg': weightKg,
        'reps': reps,
        'volume': volume,
        'date': date.toIso8601String(),
        'previousBest': previousBest,
        'sourceSessionId': sourceSessionId,
      };

  /// Restores an achievement previously stored with [toJson].
  factory Achievement.fromJson(Map<String, dynamic> json) => Achievement(
        id: json['id'] as String,
        exerciseId: json['exerciseId'] as String,
        exerciseName: json['exerciseName'] as String,
        type: AchievementType.values.asNameMap()[json['type']] ??
            AchievementType.weightPR,
        weightKg: (json['weightKg'] as num).toDouble(),
        reps: (json['reps'] as num).toInt(),
        volume: (json['volume'] as num).toDouble(),
        date: DateTime.parse(json['date'] as String),
        previousBest: json['previousBest'] as String? ?? '',
        sourceSessionId: json['sourceSessionId'] as String? ?? '',
      );

  /// Canonical lowercase exercise identifier derived from [exerciseName].
  static String canonicalExerciseId(String exerciseName) =>
      exerciseName.trim().toLowerCase();

  /// Formats numeric weight without unnecessary `.0` decimals (e.g. `105`, `22.5`).
  static String formatWeight(double weightKg) {
    return weightKg == weightKg.roundToDouble()
        ? weightKg.toInt().toString()
        : weightKg.toString();
  }

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Concise summary of the achieved set (e.g. `105 kg × 8 reps`).
  String get performanceSummary =>
      '${formatWeight(weightKg)} kg × $reps ${reps == 1 ? 'rep' : 'reps'}';

  /// Formatted calendar date (e.g. `Nov 12, 2026`).
  String get formattedDate =>
      '${_months[date.month - 1]} ${date.day}, ${date.year}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Achievement &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          exerciseId == other.exerciseId &&
          exerciseName == other.exerciseName &&
          type == other.type &&
          weightKg == other.weightKg &&
          reps == other.reps &&
          volume == other.volume &&
          date.year == other.date.year &&
          date.month == other.date.month &&
          date.day == other.date.day &&
          previousBest == other.previousBest &&
          sourceSessionId == other.sourceSessionId;

  @override
  int get hashCode => Object.hash(
        id,
        exerciseId,
        exerciseName,
        type,
        weightKg,
        reps,
        volume,
        date.year,
        date.month,
        date.day,
        previousBest,
        sourceSessionId,
      );

  @override
  String toString() =>
      'Achievement(id: $id, exercise: $exerciseName, type: ${type.label}, weightKg: $weightKg, reps: $reps, date: $date)';
}
