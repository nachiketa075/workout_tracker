import 'package:flutter/foundation.dart';

import '../../workouts/data/workout_schedule.dart';
import '../../workouts/domain/models/daily_workout.dart';
import '../../workouts/domain/models/exercise.dart';
import '../../workouts/domain/models/exercise_intensity.dart';
import '../data/muscle_atlas.dart';
import 'muscle_group.dart';
import 'muscle_region.dart';

/// How strongly an exercise trains a muscle group.
enum Involvement { primary, secondary }

/// One way an exercise is scheduled (e.g. "Tue, Sat · 2 × 12–15 · Light").
@immutable
class ExercisePrescription {
  const ExercisePrescription({
    required this.dayNames,
    required this.exercise,
  });

  final List<String> dayNames;

  /// The scheduled exercise (sets, reps, intensity, optional flag).
  final Exercise exercise;
}

/// An exercise from the workout plan, with everything the Guide shows about
/// it derived from [WorkoutSchedule].
@immutable
class GuideExercise {
  const GuideExercise({required this.exercise, required this.prescriptions});

  /// The plan's exercise (muscle targets are identical on every day).
  final Exercise exercise;

  /// Distinct sets / reps / intensity combinations, with the days they apply.
  final List<ExercisePrescription> prescriptions;

  String get name => exercise.name;

  /// Days the plan offers this exercise as an optional extra.
  List<String> get optionalDayNames => [
        for (final p in prescriptions)
          if (p.exercise.isOptional) ...p.dayNames,
      ];

  /// Days this exercise is part of the workout itself.
  List<String> get compulsoryDayNames => [
        for (final p in prescriptions)
          if (!p.exercise.isOptional) ...p.dayNames,
      ];

  Set<MuscleRegion> get primaryRegions => {
        for (final label in exercise.primaryMuscles)
          ...?MuscleAtlas.targetFor(label)?.regions,
      };

  /// Secondary regions, excluding anything already primary.
  Set<MuscleRegion> get secondaryRegions => {
        for (final label in exercise.secondaryMuscles)
          ...?MuscleAtlas.targetFor(label)?.regions,
      }.difference(primaryRegions);

  /// Muscle groups trained as a primary target, in label order.
  List<MuscleGroupId> get primaryGroups => _groupsOf(exercise.primaryMuscles);

  List<MuscleGroupId> get secondaryGroups =>
      _groupsOf(exercise.secondaryMuscles);

  static List<MuscleGroupId> _groupsOf(List<String> labels) {
    final groups = <MuscleGroupId>[];
    for (final label in labels) {
      final group = MuscleAtlas.targetFor(label)?.group;
      if (group != null && !groups.contains(group)) groups.add(group);
    }
    return groups;
  }

  /// How this exercise involves [group], or null if it doesn't.
  Involvement? involvementFor(MuscleGroupId group) {
    if (primaryGroups.contains(group)) return Involvement.primary;
    if (secondaryGroups.contains(group)) return Involvement.secondary;
    return null;
  }
}

/// Read-only view of the workout plan for the Guide.
abstract final class GuideCatalog {
  /// Every day of the week, in weekly order.
  static List<DailyWorkout> get days => WorkoutSchedule.weeklySchedule;

  /// Training days (rest days excluded), in weekly order.
  static List<DailyWorkout> get trainingDays => [
        for (final day in WorkoutSchedule.weeklySchedule)
          if (!day.isRestDay) day,
      ];

  static List<DailyWorkout> get restDays => [
        for (final day in WorkoutSchedule.weeklySchedule)
          if (day.isRestDay) day,
      ];

  /// Every distinct exercise in the plan, in first-appearance order.
  static List<GuideExercise> get exercises {
    final byName = <String, List<(DailyWorkout, Exercise)>>{};
    for (final day in WorkoutSchedule.weeklySchedule) {
      for (final exercise in day.exercises) {
        byName.putIfAbsent(exercise.name, () => []).add((day, exercise));
      }
    }
    return [
      for (final entries in byName.values)
        GuideExercise(
          exercise: entries.first.$2,
          prescriptions: _prescriptionsOf(entries),
        ),
    ];
  }

  static List<ExercisePrescription> _prescriptionsOf(
    List<(DailyWorkout, Exercise)> entries,
  ) {
    final groups = <String, (List<String>, Exercise)>{};
    for (final (day, exercise) in entries) {
      final key = '${exercise.isOptional}|${exercise.sets}|${exercise.reps}|'
          '${exercise.intensity}';
      groups.putIfAbsent(key, () => ([], exercise)).$1.add(day.dayName);
    }
    return [
      for (final (days, exercise) in groups.values)
        ExercisePrescription(dayNames: days, exercise: exercise),
    ];
  }

  static GuideExercise? exerciseNamed(String name) {
    for (final exercise in exercises) {
      if (exercise.name == name) return exercise;
    }
    return null;
  }

  /// Plan exercises that train [group], primary involvement first.
  static List<(GuideExercise, Involvement)> exercisesFor(MuscleGroupId group) {
    final primary = <(GuideExercise, Involvement)>[];
    final secondary = <(GuideExercise, Involvement)>[];
    for (final exercise in exercises) {
      switch (exercise.involvementFor(group)) {
        case Involvement.primary:
          primary.add((exercise, Involvement.primary));
        case Involvement.secondary:
          secondary.add((exercise, Involvement.secondary));
        case null:
          break;
      }
    }
    return [...primary, ...secondary];
  }

  /// Plan exercises prescribed at [intensity] on at least one day.
  static List<GuideExercise> exercisesWithIntensity(
    ExerciseIntensity intensity,
  ) =>
      [
        for (final exercise in exercises)
          if (exercise.prescriptions
              .any((p) => p.exercise.intensity == intensity))
            exercise,
      ];
}
