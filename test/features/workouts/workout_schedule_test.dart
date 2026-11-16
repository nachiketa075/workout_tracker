import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/guide/data/muscle_atlas.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise_intensity.dart';

const _h = ExerciseIntensity.heavy;
const _m = ExerciseIntensity.moderate;
const _l = ExerciseIntensity.light;

/// (name, sets, reps, intensity) for the non-optional exercises of a day.
List<(String, int?, String?, ExerciseIntensity?)> _plan(int weekday) => [
      for (final e in WorkoutSchedule.getWorkoutForWeekday(weekday).exercises)
        if (!e.isOptional) (e.name, e.sets, e.reps, e.intensity),
    ];

List<String> _optionalNames(int weekday) => [
      for (final e in WorkoutSchedule.getWorkoutForWeekday(weekday).exercises)
        if (e.isOptional) e.name,
    ];

void main() {
  group('Weekly split', () {
    test('six training days and a Sunday rest day, in order', () {
      expect(
        [
          for (final day in WorkoutSchedule.weeklySchedule)
            (day.weekday, day.dayName, day.title, day.isRestDay),
        ],
        [
          (1, 'Monday', 'Back + Forearms', false),
          (2, 'Tuesday', 'Chest + Shoulders', false),
          (3, 'Wednesday', 'Biceps + Triceps', false),
          (4, 'Thursday', 'Legs + Abs', false),
          (5, 'Friday', 'Back + Rear Delts', false),
          (6, 'Saturday', 'Chest + Shoulders', false),
          (7, 'Sunday', 'Complete Rest', true),
        ],
      );
      expect(WorkoutSchedule.restWeekdays, {DateTime.sunday});
    });

    test('Thursday keeps its earlier "Legs" title for history matching', () {
      expect(WorkoutSchedule.getWorkoutForWeekday(4).previousTitles, ['Legs']);
    });

    test('getWorkoutForDate selects correctly based on date weekday', () {
      // 2026-11-09 is a Monday, 2026-11-12 a Thursday, 2026-11-15 a Sunday.
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 9)).title,
          'Back + Forearms');
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 12)).title,
          'Legs + Abs');
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 15)).title,
          'Complete Rest');
    });
  });

  group('Exercises, order, sets, reps and intensity', () {
    test('Monday — Back + Forearms', () {
      expect(_plan(1), [
        ('Deadlift', 3, '3–5', _h),
        ('Lat Pulldown', 3, '8–12', _m),
        ('Chest-Supported Dumbbell Row', 3, '8–12', _m),
        ('Straight-Arm Pulldown', 2, '12–15', _l),
        ('Wrist Curl', 2, '12–15', _l),
        ('Reverse Wrist Curl', 2, '12–15', _l),
      ]);
      final deadlift = WorkoutSchedule.getWorkoutForWeekday(1).exercises.first;
      expect(deadlift.name, 'Deadlift');
      expect(deadlift.intensityNote, contains('medical clearance'));
    });

    test('Tuesday — Chest + Shoulders (upper chest), no Incline Smith', () {
      expect(_plan(2), [
        ('Incline Dumbbell Press', 3, '6–10', _h),
        ('Flat Bench Press', 3, '8–10', _m),
        ('Decline Dumbbell Press', 2, '10–12', _m),
        ('Pec Deck Fly', 2, '12–15', _l),
        ('Smith Machine Shoulder Press', 2, '8–12', _m),
        ('Dumbbell Lateral Raise', 3, '12–20', _l),
      ]);
      expect(
        WorkoutSchedule.getWorkoutForWeekday(2).exercises.map((e) => e.name),
        isNot(contains('Incline Smith Machine Press')),
      );
    });

    test('Wednesday — dedicated arm day', () {
      expect(_plan(3), [
        ('Preacher Curl', 3, '8–12', _m),
        ('Barbell Curl', 2, '8–10', _m),
        ('Hammer Curl', 2, '10–12', _m),
        ('Triceps Pushdown', 3, '10–12', _m),
        ('Overhead Dumbbell Triceps Extension', 2, '10–12', _m),
        ('Lying Dumbbell Triceps Extension', 2, '12–15', _l),
      ]);
    });

    test('Thursday — Legs + Abs with compulsory Leg Press', () {
      expect(_plan(4), [
        ('Barbell Back Squat', 3, '6–8', _h),
        ('Leg Press', 3, '10–15', _m),
        ('Leg Extension', 2, '12–15', _l),
        ('Seated / Lying Leg Curl', 3, '10–15', _m),
        ('Standing Calf Raise', 3, '12–20', _m),
        ('Hanging Leg Raise', 2, '10–15', _m),
      ]);
      final legPress = WorkoutSchedule.getWorkoutForWeekday(4)
          .exercises
          .singleWhere((e) => e.name == 'Leg Press');
      expect(legPress.isOptional, isFalse);
    });

    test('Friday — Back + Rear Delts', () {
      expect(_plan(5), [
        ('Pull-Ups', 3, '6–10', _m),
        ('Chest-Supported T-Bar Row', 3, '8–12', _m),
        ('Neutral-Grip Lat Pulldown', 2, '10–12', _m),
        ('Reverse Pec Deck', 3, '12–20', _l),
        ('Dumbbell Shrugs', 2, '12–15', _m),
      ]);
    });

    test('Saturday — Chest + Shoulders with Incline Bench Press', () {
      expect(_plan(6), [
        ('Incline Bench Press', 3, '8–10', _m),
        ('Decline Dumbbell Press', 3, '8–12', _m),
        ('Flat Dumbbell Press', 2, '10–12', _m),
        ('Pec Deck Fly', 2, '12–15', _l),
        ('Dumbbell Lateral Raise', 3, '12–20', _l),
        ('Reverse Pec Deck', 2, '15–20', _l),
      ]);
      expect(
        WorkoutSchedule.getWorkoutForWeekday(6).exercises.map((e) => e.name),
        isNot(contains('Incline Dumbbell Press')),
      );
    });

    test('Sunday — complete rest with nothing compulsory', () {
      final sunday = WorkoutSchedule.getWorkoutForWeekday(7);
      expect(sunday.isRestDay, isTrue);
      expect(_plan(7), isEmpty);
      expect(sunday.exercises.every((e) => e.isOptional), isTrue);
    });

    test('every exercise has sets, reps and intensity', () {
      for (final day in WorkoutSchedule.weeklySchedule) {
        for (final e in day.exercises) {
          final where = '${day.dayName} ${e.name}';
          expect(e.sets, isNotNull, reason: where);
          expect(e.reps, isNotNull, reason: where);
          expect(e.intensity, isNotNull, reason: where);
        }
      }
    });
  });

  group('Daily optional exercises', () {
    test('Push-Ups and Pull-Ups stay optional every day without duplicates', () {
      for (final day in WorkoutSchedule.weeklySchedule) {
        final names = day.exercises.map((e) => e.name).toList();
        expect(names.toSet().length, names.length,
            reason: '${day.dayName} has a duplicate exercise');

        final pushUps = day.exercises.singleWhere((e) => e.name == 'Push-Ups');
        expect(pushUps.isOptional, isTrue, reason: day.dayName);

        final pullUps = day.exercises.singleWhere((e) => e.name == 'Pull-Ups');
        // Friday's Pull-Ups are a regular exercise; no optional duplicate.
        expect(pullUps.isOptional, day.weekday != DateTime.friday,
            reason: day.dayName);
      }
      expect(_optionalNames(5), ['Push-Ups']);
      expect(_optionalNames(7), ['Push-Ups', 'Pull-Ups']);
    });

    test('optional exercises carry suggested volume only', () {
      for (final day in WorkoutSchedule.weeklySchedule) {
        for (final e in day.exercises.where((e) => e.isOptional)) {
          if (e.name == 'Push-Ups') {
            expect((e.sets, e.reps), (1, '10–15'));
          } else {
            expect(e.name, 'Pull-Ups');
            expect((e.sets, e.reps), (1, '3–5'));
          }
        }
      }
    });
  });

  group('Muscle target mapping', () {
    final allExercises = [
      for (final day in WorkoutSchedule.weeklySchedule)
        for (final e in day.exercises) (day.dayName, e),
    ];

    test('every exercise has primary muscles and a target description', () {
      for (final (day, e) in allExercises) {
        expect(e.primaryMuscles, isNotEmpty, reason: '$day ${e.name}');
        expect(e.targetDescription.trim(), isNotEmpty, reason: '$day ${e.name}');
      }
    });

    test('every exercise has secondary muscles except pure isolation moves', () {
      const noSignificantSecondary = {'Leg Extension'};
      for (final (day, e) in allExercises) {
        if (noSignificantSecondary.contains(e.name)) {
          expect(e.secondaryMuscles, isEmpty, reason: '$day ${e.name}');
        } else {
          expect(e.secondaryMuscles, isNotEmpty, reason: '$day ${e.name}');
        }
      }
    });

    test('every muscle label is mapped in the anatomy atlas', () {
      for (final (day, e) in allExercises) {
        for (final label in [...e.primaryMuscles, ...e.secondaryMuscles]) {
          expect(MuscleAtlas.targetFor(label), isNotNull,
              reason: '$day ${e.name}: "$label"');
        }
      }
    });

    test('no muscle is listed as both primary and secondary', () {
      for (final (day, e) in allExercises) {
        expect(
          e.primaryMuscles.toSet().intersection(e.secondaryMuscles.toSet()),
          isEmpty,
          reason: '$day ${e.name}',
        );
      }
    });

    test('an exercise shared across days has the same mapping everywhere', () {
      final byName = <String, List<Object>>{};
      for (final (_, e) in allExercises) {
        final mapping = [
          e.primaryMuscles,
          e.secondaryMuscles,
          e.targetDescription,
        ];
        expect(byName.putIfAbsent(e.name, () => mapping), mapping,
            reason: e.name);
      }
    });

    test('key exercises map to the specified primary and secondary muscles', () {
      Iterable<(String, List<String>, List<String>, String)> spec() sync* {
        yield (
          'Incline Dumbbell Press',
          ['Upper Chest (Clavicular Head of Pectoralis Major)'],
          ['Anterior Deltoids (Front Delts)', 'Triceps'],
          'Focus on the upper chest while pressing the dumbbells upward.',
        );
        yield (
          'Lat Pulldown',
          ['Latissimus Dorsi (Lats)'],
          ['Biceps', 'Brachialis', 'Teres Major'],
          'Drive your elbows downward and focus on contracting your lats.',
        );
        yield (
          'Dumbbell Lateral Raise',
          ['Lateral Deltoids (Side Delts)'],
          ['Supraspinatus (Rotator Cuff)', 'Upper Trapezius (Upper Traps)'],
          'Raise your arms out to the sides to target your side shoulders.',
        );
        yield (
          'Preacher Curl',
          ['Biceps Brachii'],
          ['Brachialis'],
          'Keep your upper arms supported and contract your biceps while curling.',
        );
        yield (
          'Overhead Dumbbell Triceps Extension',
          ['Triceps Long Head'],
          ['Triceps Lateral Head', 'Triceps Medial Head'],
          'Extend your elbows while keeping your upper arms stable.',
        );
        yield (
          'Leg Press',
          ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          ['Adductors (Inner Thighs)', 'Hamstrings'],
          'Push through your feet while maintaining controlled knee movement.',
        );
        yield (
          'Seated / Lying Leg Curl',
          ['Hamstrings'],
          ['Gastrocnemius (Calves)'],
          'Curl your heels downward and focus on the back of your thighs.',
        );
      }

      for (final (name, primary, secondary, description) in spec()) {
        final e = allExercises.firstWhere((x) => x.$2.name == name).$2;
        expect(e.primaryMuscles, primary, reason: name);
        expect(e.secondaryMuscles, secondary, reason: name);
        expect(e.targetDescription, description, reason: name);
      }

      final legExtension =
          allExercises.firstWhere((x) => x.$2.name == 'Leg Extension').$2;
      expect(legExtension.primaryMuscles.single,
          contains('Rectus Femoris, Vastus Lateralis, Vastus Medialis, Vastus Intermedius'));
    });
  });
}
