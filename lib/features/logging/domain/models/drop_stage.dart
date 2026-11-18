import 'package:flutter/foundation.dart';

/// One drop inside a drop set: the lighter weight and the reps done with it
/// straight after the main set (or the previous drop).
@immutable
class DropStage {
  const DropStage({required this.weightKg, required this.reps});

  /// Total weight for this drop (rod + plates for barbell sets, weight per
  /// hand for dumbbell sets), same as the set's main weight.
  final double weightKg;
  final int reps;

  double get volume => weightKg * reps;

  Map<String, Object> toJson() => {'weightKg': weightKg, 'reps': reps};

  factory DropStage.fromJson(Map<String, dynamic> json) => DropStage(
        weightKg: (json['weightKg'] as num).toDouble(),
        reps: (json['reps'] as num).toInt(),
      );

  /// Why [drops] can't be saved, or null when they are valid.
  static String? validate(List<DropStage> drops) {
    if (drops.isEmpty) return 'Add at least one drop, or choose Normal Set.';
    for (var i = 0; i < drops.length; i++) {
      if (drops[i].weightKg < 0) {
        return 'Drop ${i + 1}: enter a valid weight (0 or greater).';
      }
      if (drops[i].reps <= 0) {
        return 'Drop ${i + 1}: reps must be greater than 0.';
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is DropStage && weightKg == other.weightKg && reps == other.reps;

  @override
  int get hashCode => Object.hash(weightKg, reps);

  @override
  String toString() => 'DropStage($weightKg kg × $reps)';
}
