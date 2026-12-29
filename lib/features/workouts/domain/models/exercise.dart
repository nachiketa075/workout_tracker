import 'package:flutter/foundation.dart';

import 'exercise_intensity.dart';

/// Immutable model representing an individual exercise in a workout.
@immutable
class Exercise {
  const Exercise({
    required this.name,
    required this.targetMuscle,
    this.isOptional = false,
    this.sets,
    this.reps,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.targetDescription = '',
    this.intensity,
    this.intensityNote,
  });

  /// Name of the exercise (e.g. 'Pull-Ups', 'Flat Bench Press').
  ///
  /// Also serves as the exercise's identity: logged sets, sessions and
  /// personal records are keyed by it, so it must not be renamed.
  final String name;

  /// Primary target muscle group (e.g. 'Lats / Upper Back', 'Chest').
  final String targetMuscle;

  /// Whether this exercise is optional in the workout session.
  final bool isOptional;

  /// Prescribed number of sets, when the plan specifies one. For optional
  /// exercises this is a suggestion only, never a requirement.
  final int? sets;

  /// Prescribed rep range (e.g. '6–10'), when the plan specifies one.
  final String? reps;

  /// Main muscles the exercise is intended to train.
  final List<String> primaryMuscles;

  /// Supporting muscles involved in the movement (empty when none are
  /// significant).
  final List<String> secondaryMuscles;

  /// Short, user-friendly cue describing which muscle to focus on.
  final String targetDescription;

  /// Prescribed training intensity (Heavy / Moderate / Light), if set.
  final ExerciseIntensity? intensity;

  /// Extra caution or context for [intensity] (e.g. medical clearance).
  final String? intensityNote;

  /// Whether the plan prescribes sets and reps for this exercise.
  bool get hasPrescription => sets != null && reps != null;

  /// Whether [reps] is a hold time (e.g. '30 sec') rather than a rep count.
  /// Timed exercises are logged by entering the seconds in the reps field.
  bool get isTimed => reps?.endsWith(' sec') ?? false;

  /// This exercise with another prescription. Name and muscle targets are
  /// kept, so an exercise scheduled on several days stays one exercise.
  Exercise copyWith({
    bool? isOptional,
    int? sets,
    String? reps,
    ExerciseIntensity? intensity,
    String? intensityNote,
  }) =>
      Exercise(
        name: name,
        targetMuscle: targetMuscle,
        isOptional: isOptional ?? this.isOptional,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        primaryMuscles: primaryMuscles,
        secondaryMuscles: secondaryMuscles,
        targetDescription: targetDescription,
        intensity: intensity ?? this.intensity,
        intensityNote: intensityNote ?? this.intensityNote,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Exercise &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          targetMuscle == other.targetMuscle &&
          isOptional == other.isOptional &&
          sets == other.sets &&
          reps == other.reps &&
          listEquals(primaryMuscles, other.primaryMuscles) &&
          listEquals(secondaryMuscles, other.secondaryMuscles) &&
          targetDescription == other.targetDescription &&
          intensity == other.intensity &&
          intensityNote == other.intensityNote;

  @override
  int get hashCode => Object.hash(
        name,
        targetMuscle,
        isOptional,
        sets,
        reps,
        Object.hashAll(primaryMuscles),
        Object.hashAll(secondaryMuscles),
        targetDescription,
        intensity,
        intensityNote,
      );

  @override
  String toString() =>
      'Exercise(name: $name, targetMuscle: $targetMuscle, isOptional: $isOptional)';
}
