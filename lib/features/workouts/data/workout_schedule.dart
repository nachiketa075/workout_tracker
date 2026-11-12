import '../domain/models/daily_workout.dart';
import '../domain/models/exercise.dart';

/// Centralized local repository providing the immutable 7-day workout schedule.
abstract final class WorkoutSchedule {
  static const List<DailyWorkout> weeklySchedule = [
    // -------------------------------------------------------------------------
    // Monday — Back + Forearms
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.monday,
      dayName: 'Monday',
      title: 'Back + Forearms',
      exercises: [
        Exercise(
          name: 'Pull-Ups',
          targetMuscle: 'Lats / Upper Back',
          isOptional: true,
        ),
        Exercise(
          name: 'Deadlift',
          targetMuscle: 'Back / Posterior Chain',
        ),
        Exercise(
          name: 'Lat Pulldown',
          targetMuscle: 'Lats',
        ),
        Exercise(
          name: 'Seated Row',
          targetMuscle: 'Mid Back / Rhomboids',
        ),
        Exercise(
          name: 'Straight-Arm Pulldown',
          targetMuscle: 'Lats',
        ),
        Exercise(
          name: 'Wrist Curl',
          targetMuscle: 'Forearms',
        ),
        Exercise(
          name: 'Reverse Wrist Curl',
          targetMuscle: 'Forearms',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Tuesday — Chest + Shoulders
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.tuesday,
      dayName: 'Tuesday',
      title: 'Chest + Shoulders',
      exercises: [
        Exercise(
          name: 'Incline Dumbbell Press',
          targetMuscle: 'Upper Chest',
        ),
        Exercise(
          name: 'Flat Bench Press',
          targetMuscle: 'Chest',
        ),
        Exercise(
          name: 'Decline Dumbbell Press',
          targetMuscle: 'Lower Chest',
        ),
        Exercise(
          name: 'Pec Deck Fly',
          targetMuscle: 'Chest',
        ),
        Exercise(
          name: 'Smith Machine Shoulder Press',
          targetMuscle: 'Front / Side Delts',
        ),
        Exercise(
          name: 'Dumbbell Lateral Raise',
          targetMuscle: 'Side Delts',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Wednesday — Biceps + Triceps
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.wednesday,
      dayName: 'Wednesday',
      title: 'Biceps + Triceps',
      exercises: [
        Exercise(
          name: 'Preacher Curl',
          targetMuscle: 'Biceps',
        ),
        Exercise(
          name: 'Barbell Curl',
          targetMuscle: 'Biceps',
        ),
        Exercise(
          name: 'Dumbbell Curl',
          targetMuscle: 'Biceps',
        ),
        Exercise(
          name: 'Hammer Curl',
          targetMuscle: 'Brachialis / Brachioradialis',
        ),
        Exercise(
          name: 'Triceps Pushdown',
          targetMuscle: 'Triceps',
        ),
        Exercise(
          name: 'Single-Arm Cable Pushdown',
          targetMuscle: 'Triceps',
        ),
        Exercise(
          name: 'Double-Arm Overhead Triceps Extension',
          targetMuscle: 'Long Head Triceps',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Thursday — Legs
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.thursday,
      dayName: 'Thursday',
      title: 'Legs',
      exercises: [
        Exercise(
          name: 'Barbell Back Squat',
          targetMuscle: 'Quads / Glutes',
        ),
        Exercise(
          name: 'Lunges',
          targetMuscle: 'Quads / Glutes',
        ),
        Exercise(
          name: 'Leg Extension',
          targetMuscle: 'Quads',
        ),
        Exercise(
          name: 'Seated / Lying Leg Curl',
          targetMuscle: 'Hamstrings',
        ),
        Exercise(
          name: 'Standing Calf Raise',
          targetMuscle: 'Calves',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Friday — Back + Rear Delts
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.friday,
      dayName: 'Friday',
      title: 'Back + Rear Delts',
      exercises: [
        Exercise(
          name: 'Pull-Ups',
          targetMuscle: 'Lats / Upper Back',
          isOptional: false,
        ),
        Exercise(
          name: 'Chest-Supported T-Bar Row',
          targetMuscle: 'Mid Back / Rhomboids',
        ),
        Exercise(
          name: 'Neutral-Grip Lat Pulldown',
          targetMuscle: 'Lats',
        ),
        Exercise(
          name: 'Chest-Supported Dumbbell Row',
          targetMuscle: 'Mid Back',
        ),
        Exercise(
          name: 'Reverse Pec Deck',
          targetMuscle: 'Rear Delts',
        ),
        Exercise(
          name: 'Dumbbell Shrugs',
          targetMuscle: 'Traps',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Saturday — Chest + Shoulders
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.saturday,
      dayName: 'Saturday',
      title: 'Chest + Shoulders',
      exercises: [
        Exercise(
          name: 'Incline Bench Press',
          targetMuscle: 'Upper Chest',
        ),
        Exercise(
          name: 'Decline Dumbbell Press',
          targetMuscle: 'Lower Chest',
        ),
        Exercise(
          name: 'Flat Dumbbell Press',
          targetMuscle: 'Chest',
        ),
        Exercise(
          name: 'Pec Deck Fly',
          targetMuscle: 'Chest',
        ),
        Exercise(
          name: 'Smith Machine Shoulder Press',
          targetMuscle: 'Front / Side Delts',
        ),
        Exercise(
          name: 'Dumbbell Lateral Raise',
          targetMuscle: 'Side Delts',
        ),
        Exercise(
          name: 'Reverse Pec Deck',
          targetMuscle: 'Rear Delts',
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // Sunday — Triceps + Biceps
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.sunday,
      dayName: 'Sunday',
      title: 'Triceps + Biceps',
      exercises: [
        Exercise(
          name: 'Close-Grip Smith Bench Press',
          targetMuscle: 'Triceps',
        ),
        Exercise(
          name: 'Overhead Dumbbell Triceps Extension',
          targetMuscle: 'Long Head Triceps',
        ),
        Exercise(
          name: 'Lying Dumbbell Triceps Extension',
          targetMuscle: 'Triceps',
        ),
        Exercise(
          name: 'Dumbbell Hammer Curl',
          targetMuscle: 'Brachialis / Brachioradialis',
        ),
        Exercise(
          name: 'Preacher Curl',
          targetMuscle: 'Biceps',
        ),
        Exercise(
          name: 'Alternating Dumbbell Curl',
          targetMuscle: 'Biceps',
        ),
      ],
    ),
  ];

  /// Retrieves the scheduled [DailyWorkout] for a given [weekday] (1 = Monday, 7 = Sunday).
  static DailyWorkout getWorkoutForWeekday(int weekday) {
    // Normalize into 1..7
    final normalized = ((weekday - 1) % 7 + 7) % 7 + 1;
    return weeklySchedule.firstWhere((workout) => workout.weekday == normalized);
  }

  /// Retrieves the scheduled [DailyWorkout] for a given [date].
  static DailyWorkout getWorkoutForDate(DateTime date) {
    return getWorkoutForWeekday(date.weekday);
  }
}
