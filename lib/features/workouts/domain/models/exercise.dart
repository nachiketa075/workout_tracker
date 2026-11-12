import 'package:flutter/foundation.dart';

/// Immutable model representing an individual exercise in a workout.
@immutable
class Exercise {
  const Exercise({
    required this.name,
    required this.targetMuscle,
    this.isOptional = false,
  });

  /// Name of the exercise (e.g. 'Pull-Ups', 'Flat Bench Press').
  final String name;

  /// Primary target muscle group (e.g. 'Lats / Upper Back', 'Chest').
  final String targetMuscle;

  /// Whether this exercise is optional in the workout session.
  final bool isOptional;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Exercise &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          targetMuscle == other.targetMuscle &&
          isOptional == other.isOptional;

  @override
  int get hashCode => Object.hash(name, targetMuscle, isOptional);

  @override
  String toString() =>
      'Exercise(name: $name, targetMuscle: $targetMuscle, isOptional: $isOptional)';
}
