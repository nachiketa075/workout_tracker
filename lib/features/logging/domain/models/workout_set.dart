import 'package:flutter/foundation.dart';

import 'drop_stage.dart';
import 'exercise_equipment.dart';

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
    this.isDropSet = false,
    this.drops = const [],
    this.equipment,
    this.rodWeightKg,
  });

  final String id;
  final double weightKg;
  final int reps;
  final int easyReps;
  final int mediumReps;
  final int hardReps;

  /// Whether this is a drop set: the main stage ([weightKg] × [reps], with
  /// the effort breakdown) followed by [drops]. However many drops it has, a
  /// drop set is ONE logical set.
  final bool isDropSet;

  /// The drops after the main stage, in order (empty for normal sets).
  final List<DropStage> drops;

  /// Equipment used, for exercises that offer a choice (null otherwise and
  /// for sets logged before equipment could be chosen).
  final ExerciseEquipment? equipment;

  /// Weight of the rod/bar itself, for barbell sets. [weightKg] is then the
  /// total (rod + plates); for dumbbell sets it is the weight per hand.
  final double? rodWeightKg;

  /// A new set's ID: the moment it is logged, in microseconds since the
  /// epoch. [loggedAt] reads it back.
  static String newId({DateTime? now}) =>
      (now ?? DateTime.now()).microsecondsSinceEpoch.toString();

  /// When this set was logged, read from its ID (see [newId]); null when the
  /// ID was made another way (e.g. sample data).
  DateTime? get loggedAt {
    final micros = int.tryParse(id);
    if (micros == null) return null;
    final at = DateTime.fromMicrosecondsSinceEpoch(micros);
    // Small numbers and other non-timestamp IDs are not a logging time.
    if (at.year < 2020 || at.year > 2100) return null;
    return at;
  }

  /// Plates loaded on the rod, for barbell sets with a known rod weight.
  double? get plateWeightKg =>
      equipment == ExerciseEquipment.barbell && rodWeightKg != null
          ? weightKg - rodWeightKg!
          : null;

  /// Volume of the main stage only (`weightKg × reps`). Personal records
  /// use this, so drops never create records of their own.
  double get mainVolume => weightKg * reps;

  /// Total volume of the set: the main stage plus every drop. Equals
  /// [mainVolume] for normal sets.
  double get volume =>
      mainVolume + drops.fold<double>(0, (sum, drop) => sum + drop.volume);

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
        // Written only when set, so older sets and backups are unchanged.
        if (isDropSet) 'isDropSet': true,
        if (drops.isNotEmpty) 'drops': [for (final d in drops) d.toJson()],
        if (equipment != null) 'equipment': equipment!.name,
        'rodWeightKg': ?rodWeightKg,
      };

  /// Restores a set previously stored with [toJson].
  factory WorkoutSet.fromJson(Map<String, dynamic> json) => WorkoutSet(
        id: json['id'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        reps: (json['reps'] as num).toInt(),
        easyReps: (json['easyReps'] as num?)?.toInt() ?? 0,
        mediumReps: (json['mediumReps'] as num?)?.toInt() ?? 0,
        hardReps: (json['hardReps'] as num?)?.toInt() ?? 0,
        isDropSet: json['isDropSet'] as bool? ?? false,
        drops: [
          for (final raw in json['drops'] as List? ?? const [])
            DropStage.fromJson(raw as Map<String, dynamic>),
        ],
        equipment: ExerciseEquipment.tryParse(json['equipment']),
        rodWeightKg: (json['rodWeightKg'] as num?)?.toDouble(),
      );

  WorkoutSet copyWith({
    String? id,
    double? weightKg,
    int? reps,
    int? easyReps,
    int? mediumReps,
    int? hardReps,
    bool? isDropSet,
    List<DropStage>? drops,
    ExerciseEquipment? equipment,
    double? rodWeightKg,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      easyReps: easyReps ?? this.easyReps,
      mediumReps: mediumReps ?? this.mediumReps,
      hardReps: hardReps ?? this.hardReps,
      isDropSet: isDropSet ?? this.isDropSet,
      drops: drops ?? this.drops,
      equipment: equipment ?? this.equipment,
      rodWeightKg: rodWeightKg ?? this.rodWeightKg,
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
          hardReps == other.hardReps &&
          isDropSet == other.isDropSet &&
          listEquals(drops, other.drops) &&
          equipment == other.equipment &&
          rodWeightKg == other.rodWeightKg;

  @override
  int get hashCode => Object.hash(
        id,
        weightKg,
        reps,
        easyReps,
        mediumReps,
        hardReps,
        isDropSet,
        Object.hashAll(drops),
        equipment,
        rodWeightKg,
      );

  @override
  String toString() =>
      'WorkoutSet(id: $id, weightKg: $weightKg, reps: $reps, easy: $easyReps, medium: $mediumReps, hard: $hardReps'
      '${isDropSet ? ', drop set $drops' : ''}'
      '${equipment != null ? ', ${equipment!.name}' : ''}'
      '${rodWeightKg != null ? ', rod $rodWeightKg kg' : ''})';
}
