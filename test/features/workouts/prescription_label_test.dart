import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/presentation/prescription_label.dart';

Exercise _exercise(int weekday, String name) => WorkoutSchedule
    .getWorkoutForWeekday(weekday)
    .exercises
    .singleWhere((e) => e.name == name);

void main() {
  group('prescriptionLabel', () {
    test('timed exercises show the hold time without a "Reps" suffix', () {
      final plank = _exercise(DateTime.monday, 'Plank');
      final sidePlank = _exercise(DateTime.thursday, 'Side Plank');
      expect(plank.isTimed, isTrue);
      expect(sidePlank.isTimed, isTrue);
      expect(prescriptionLabel(plank), '3 Sets × 30 sec');
      expect(prescriptionLabel(sidePlank), '2 Sets × 20 sec');
    });

    test('rep-based exercises keep the "Reps" suffix', () {
      expect(prescriptionLabel(_exercise(DateTime.monday, 'Deadlift')),
          '3 Sets × 5 Reps');
      expect(prescriptionLabel(_exercise(DateTime.wednesday, 'Crunches')),
          '3 Sets × 15 Reps');
      expect(prescriptionLabel(_exercise(DateTime.saturday, 'Walking Lunges')),
          '3 Sets × 10 Reps');
    });

    test('optional exercises are a suggestion, with singular "Set"', () {
      expect(prescriptionLabel(_exercise(DateTime.sunday, 'Push-Ups')),
          'Suggested: 1 Set × 10–15 Reps');
      expect(prescriptionLabel(_exercise(DateTime.monday, 'Pull-Ups')),
          '4 Sets × 6–10 Reps');
    });

    test('a timed optional exercise is a suggestion without "Reps"', () {
      const hold = Exercise(
        name: 'Hold',
        targetMuscle: 'Abs',
        isOptional: true,
        sets: 1,
        reps: '45 sec',
      );
      expect(prescriptionLabel(hold), 'Suggested: 1 Set × 45 sec');
    });

    test('empty when the plan prescribes no sets and reps', () {
      expect(
        prescriptionLabel(const Exercise(name: 'Free', targetMuscle: 'Abs')),
        '',
      );
    });

    test('only an "N sec" rep value counts as timed', () {
      for (final reps in ['12–15', '10', '6–10', 'second set']) {
        expect(
          Exercise(name: 'x', targetMuscle: 'y', sets: 1, reps: reps).isTimed,
          isFalse,
          reason: reps,
        );
      }
    });
  });

  group('Exercise.copyWith', () {
    test('changes the prescription and keeps name and muscle targets', () {
      final optional = _exercise(DateTime.sunday, 'Pull-Ups');
      final monday = optional.copyWith(
        isOptional: false,
        sets: 4,
        reps: '6–10',
      );
      expect(monday, _exercise(DateTime.monday, 'Pull-Ups'));
      expect(monday.name, optional.name);
      expect(monday.primaryMuscles, optional.primaryMuscles);
      expect(monday.secondaryMuscles, optional.secondaryMuscles);
      expect(monday.targetDescription, optional.targetDescription);
    });
  });
}
