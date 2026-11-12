import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';

void main() {
  group('WorkoutSchedule 7-day mapping tests', () {
    test('Monday (1) selects Back + Forearms', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(1);
      expect(workout.dayName, 'Monday');
      expect(workout.title, 'Back + Forearms');
    });

    test('Tuesday (2) selects Chest + Shoulders', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(2);
      expect(workout.dayName, 'Tuesday');
      expect(workout.title, 'Chest + Shoulders');
    });

    test('Wednesday (3) selects Biceps + Triceps', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(3);
      expect(workout.dayName, 'Wednesday');
      expect(workout.title, 'Biceps + Triceps');
    });

    test('Thursday (4) selects Legs', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(4);
      expect(workout.dayName, 'Thursday');
      expect(workout.title, 'Legs');
    });

    test('Friday (5) selects Back + Rear Delts', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(5);
      expect(workout.dayName, 'Friday');
      expect(workout.title, 'Back + Rear Delts');
    });

    test('Saturday (6) selects Chest + Shoulders', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(6);
      expect(workout.dayName, 'Saturday');
      expect(workout.title, 'Chest + Shoulders');
    });

    test('Sunday (7) selects Triceps + Biceps', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(7);
      expect(workout.dayName, 'Sunday');
      expect(workout.title, 'Triceps + Biceps');
    });

    test('getWorkoutForDate selects correctly based on date weekday', () {
      // 2026-11-09 is a Monday
      final monday = DateTime(2026, 11, 9);
      expect(WorkoutSchedule.getWorkoutForDate(monday).title, 'Back + Forearms');

      // 2026-11-12 is a Thursday
      final thursday = DateTime(2026, 11, 12);
      expect(WorkoutSchedule.getWorkoutForDate(thursday).title, 'Legs');
    });
  });

  group('Workout exercises and ordering preservation', () {
    test('Monday contains exact exercises in exact order with target muscles', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(1);
      expect(workout.exercises.length, 7);

      expect(workout.exercises[0].name, 'Pull-Ups');
      expect(workout.exercises[0].targetMuscle, 'Lats / Upper Back');
      expect(workout.exercises[0].isOptional, isTrue);

      expect(workout.exercises[1].name, 'Deadlift');
      expect(workout.exercises[1].targetMuscle, 'Back / Posterior Chain');
      expect(workout.exercises[1].isOptional, isFalse);

      expect(workout.exercises[2].name, 'Lat Pulldown');
      expect(workout.exercises[2].targetMuscle, 'Lats');
      expect(workout.exercises[2].isOptional, isFalse);

      expect(workout.exercises[3].name, 'Seated Row');
      expect(workout.exercises[3].targetMuscle, 'Mid Back / Rhomboids');
      expect(workout.exercises[3].isOptional, isFalse);

      expect(workout.exercises[4].name, 'Straight-Arm Pulldown');
      expect(workout.exercises[4].targetMuscle, 'Lats');
      expect(workout.exercises[4].isOptional, isFalse);

      expect(workout.exercises[5].name, 'Wrist Curl');
      expect(workout.exercises[5].targetMuscle, 'Forearms');
      expect(workout.exercises[5].isOptional, isFalse);

      expect(workout.exercises[6].name, 'Reverse Wrist Curl');
      expect(workout.exercises[6].targetMuscle, 'Forearms');
      expect(workout.exercises[6].isOptional, isFalse);
    });

    test('Tuesday contains exact exercises in exact order', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(2);
      expect(workout.exercises.length, 6);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Incline Dumbbell Press',
        'Flat Bench Press',
        'Decline Dumbbell Press',
        'Pec Deck Fly',
        'Smith Machine Shoulder Press',
        'Dumbbell Lateral Raise',
      ]);

      expect(workout.exercises[0].targetMuscle, 'Upper Chest');
      expect(workout.exercises[1].targetMuscle, 'Chest');
      expect(workout.exercises[2].targetMuscle, 'Lower Chest');
      expect(workout.exercises[3].targetMuscle, 'Chest');
      expect(workout.exercises[4].targetMuscle, 'Front / Side Delts');
      expect(workout.exercises[5].targetMuscle, 'Side Delts');
    });

    test('Wednesday contains exact exercises in exact order', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(3);
      expect(workout.exercises.length, 7);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Preacher Curl',
        'Barbell Curl',
        'Dumbbell Curl',
        'Hammer Curl',
        'Triceps Pushdown',
        'Single-Arm Cable Pushdown',
        'Double-Arm Overhead Triceps Extension',
      ]);

      expect(workout.exercises[0].targetMuscle, 'Biceps');
      expect(workout.exercises[1].targetMuscle, 'Biceps');
      expect(workout.exercises[2].targetMuscle, 'Biceps');
      expect(workout.exercises[3].targetMuscle, 'Brachialis / Brachioradialis');
      expect(workout.exercises[4].targetMuscle, 'Triceps');
      expect(workout.exercises[5].targetMuscle, 'Triceps');
      expect(workout.exercises[6].targetMuscle, 'Long Head Triceps');
    });

    test('Thursday contains exact exercises in exact order', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(4);
      expect(workout.exercises.length, 5);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Barbell Back Squat',
        'Lunges',
        'Leg Extension',
        'Seated / Lying Leg Curl',
        'Standing Calf Raise',
      ]);

      expect(workout.exercises[0].targetMuscle, 'Quads / Glutes');
      expect(workout.exercises[1].targetMuscle, 'Quads / Glutes');
      expect(workout.exercises[2].targetMuscle, 'Quads');
      expect(workout.exercises[3].targetMuscle, 'Hamstrings');
      expect(workout.exercises[4].targetMuscle, 'Calves');
    });

    test('Friday contains exact exercises in exact order and Pull-Ups are NOT optional', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(5);
      expect(workout.exercises.length, 6);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Pull-Ups',
        'Chest-Supported T-Bar Row',
        'Neutral-Grip Lat Pulldown',
        'Chest-Supported Dumbbell Row',
        'Reverse Pec Deck',
        'Dumbbell Shrugs',
      ]);

      expect(workout.exercises[0].isOptional, isFalse);
      expect(workout.exercises[0].targetMuscle, 'Lats / Upper Back');
      expect(workout.exercises[1].targetMuscle, 'Mid Back / Rhomboids');
      expect(workout.exercises[2].targetMuscle, 'Lats');
      expect(workout.exercises[3].targetMuscle, 'Mid Back');
      expect(workout.exercises[4].targetMuscle, 'Rear Delts');
      expect(workout.exercises[5].targetMuscle, 'Traps');
    });

    test('Saturday contains exact exercises in exact order', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(6);
      expect(workout.exercises.length, 7);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Incline Bench Press',
        'Decline Dumbbell Press',
        'Flat Dumbbell Press',
        'Pec Deck Fly',
        'Smith Machine Shoulder Press',
        'Dumbbell Lateral Raise',
        'Reverse Pec Deck',
      ]);

      expect(workout.exercises[0].targetMuscle, 'Upper Chest');
      expect(workout.exercises[1].targetMuscle, 'Lower Chest');
      expect(workout.exercises[2].targetMuscle, 'Chest');
      expect(workout.exercises[3].targetMuscle, 'Chest');
      expect(workout.exercises[4].targetMuscle, 'Front / Side Delts');
      expect(workout.exercises[5].targetMuscle, 'Side Delts');
      expect(workout.exercises[6].targetMuscle, 'Rear Delts');
    });

    test('Sunday contains exact exercises in exact order', () {
      final workout = WorkoutSchedule.getWorkoutForWeekday(7);
      expect(workout.exercises.length, 6);

      final names = workout.exercises.map((e) => e.name).toList();
      expect(names, [
        'Close-Grip Smith Bench Press',
        'Overhead Dumbbell Triceps Extension',
        'Lying Dumbbell Triceps Extension',
        'Dumbbell Hammer Curl',
        'Preacher Curl',
        'Alternating Dumbbell Curl',
      ]);

      expect(workout.exercises[0].targetMuscle, 'Triceps');
      expect(workout.exercises[1].targetMuscle, 'Long Head Triceps');
      expect(workout.exercises[2].targetMuscle, 'Triceps');
      expect(workout.exercises[3].targetMuscle, 'Brachialis / Brachioradialis');
      expect(workout.exercises[4].targetMuscle, 'Biceps');
      expect(workout.exercises[5].targetMuscle, 'Biceps');
    });
  });
}
