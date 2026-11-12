import 'package:flutter/foundation.dart';

/// Immutable model representing a single completed or logged exercise set
/// with per-rep effort breakdown.
@immutable
class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.weightKg,
    required this.reps,
    required this.easyReps,
    required this.mediumReps,
    required this.hardReps,
  });

  final String id;
  final double weightKg;
  final int reps;
  final int easyReps;
  final int mediumReps;
  final int hardReps;

  /// Total volume lifted in this set (`weightKg × reps`).
  double get volume => weightKg * reps;

  /// Sum of easy, medium, and hard reps recorded for this set.
  int get breakdownSum => easyReps + mediumReps + hardReps;

  /// Whether the per-rep breakdown is non-negative and equals [reps].
  bool get hasValidEffortBreakdown =>
      validateEffortBreakdown(
        totalReps: reps,
        easyReps: easyReps,
        mediumReps: mediumReps,
        hardReps: hardReps,
      ) ==
      null;

  /// Whether at least half of the reps in this set were rated Hard.
  bool get isPredominantlyHard =>
      reps > 0 && hardReps > 0 && hardReps >= (reps / 2);

  /// Validates that [easyReps], [mediumReps], and [hardReps] are non-negative
  /// and sum exactly to [totalReps]. Returns `null` when valid.
  static String? validateEffortBreakdown({
    required int totalReps,
    required int easyReps,
    required int mediumReps,
    required int hardReps,
  }) {
    if (totalReps <= 0) {
      return 'Total reps must be greater than 0.';
    }
    if (easyReps < 0 || mediumReps < 0 || hardReps < 0) {
      return 'Rep effort counts cannot be negative.';
    }
    final sum = easyReps + mediumReps + hardReps;
    if (sum != totalReps) {
      return 'Easy ($easyReps) + Medium ($mediumReps) + Hard ($hardReps) = $sum must equal Total ($totalReps).';
    }
    return null;
  }

  /// Serializes this set for local storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'weightKg': weightKg,
        'reps': reps,
        'easyReps': easyReps,
        'mediumReps': mediumReps,
        'hardReps': hardReps,
      };

  /// Restores a set previously stored with [toJson].
  factory WorkoutSet.fromJson(Map<String, dynamic> json) => WorkoutSet(
        id: json['id'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        reps: (json['reps'] as num).toInt(),
        easyReps: (json['easyReps'] as num?)?.toInt() ?? 0,
        mediumReps: (json['mediumReps'] as num?)?.toInt() ?? 0,
        hardReps: (json['hardReps'] as num?)?.toInt() ?? 0,
      );

  WorkoutSet copyWith({
    String? id,
    double? weightKg,
    int? reps,
    int? easyReps,
    int? mediumReps,
    int? hardReps,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      easyReps: easyReps ?? this.easyReps,
      mediumReps: mediumReps ?? this.mediumReps,
      hardReps: hardReps ?? this.hardReps,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkoutSet &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          weightKg == other.weightKg &&
          reps == other.reps &&
          easyReps == other.easyReps &&
          mediumReps == other.mediumReps &&
          hardReps == other.hardReps;

  @override
  int get hashCode =>
      Object.hash(id, weightKg, reps, easyReps, mediumReps, hardReps);

  @override
  String toString() =>
      'WorkoutSet(id: $id, weightKg: $weightKg, reps: $reps, easy: $easyReps, medium: $mediumReps, hard: $hardReps)';
}
