import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/guide/data/muscle_atlas.dart';
import 'package:workout_tracker/features/guide/domain/muscle_group.dart';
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
          (4, 'Thursday', 'Legs', false),
          (5, 'Friday', 'Back + Rear Delts', false),
          (6, 'Saturday', 'Chest + Shoulders', false),
          (7, 'Sunday', 'Complete Rest', true),
        ],
      );
      expect(WorkoutSchedule.restWeekdays, {DateTime.sunday});
    });

    test('renamed days keep their earlier titles for history matching', () {
      expect(WorkoutSchedule.getWorkoutForWeekday(4).previousTitles,
          ['Legs + Abs']);
      expect(WorkoutSchedule.getWorkoutForWeekday(5).previousTitles,
          ['Back + Shoulders + Abs']);
    });

    test('getWorkoutForDate selects correctly based on date weekday', () {
      // 2026-11-09 is a Monday, 2026-11-12 a Thursday, 2026-11-15 a Sunday.
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 9)).title,
          'Back + Forearms');
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 12)).title,
          'Legs');
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 13)).title,
          'Back + Rear Delts');
      expect(WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 15)).title,
          'Complete Rest');
    });
  });

  group('Exercises, order, sets, reps and intensity', () {
    test('Monday — Back + Forearms', () {
      expect(_plan(1), [
        ('Deadlift', 3, '3–5', _h),
        ('Lat Pulldown', 3, '8–12', _m),
        ('Dumbbell Row / Seated Cable Row', 3, '8–12', _m),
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

    test('Wednesday — arm day, listed biceps first for the weekday', () {
      expect(_plan(3), [
        ('Preacher Curl', 3, '8–12', _m),
        ('Barbell Curl', 2, '8–10', _m),
        ('Hammer Curl', 2, '10–12', _m),
        ('Triceps Pushdown', 3, '10–12', _m),
        ('Overhead Dumbbell Triceps Extension', 2, '10–12', _m),
        ('Lying Dumbbell Triceps Extension', 2, '12–15', _l),
      ]);
    });

    test('Thursday — legs only, with compulsory Leg Press and no abs', () {
      expect(_plan(4), [
        ('Barbell Back Squat', 3, '6–8', _h),
        ('Leg Press', 3, '10–15', _m),
        ('Leg Extension', 2, '12–15', _l),
        ('Seated Leg Curl', 3, '10–15', _m),
        ('Seated Calf Raise', 3, '12–20', _m),
      ]);
      expect(
        WorkoutSchedule.getWorkoutForWeekday(4).exercises.map((e) => e.name),
        isNot(contains('Hanging Leg Raise')),
      );
      final legPress = WorkoutSchedule.getWorkoutForWeekday(4)
          .exercises
          .singleWhere((e) => e.name == 'Leg Press');
      expect(legPress.isOptional, isFalse);
    });

    test('Friday — Back + Rear Delts: no shoulder press, no abs', () {
      expect(_plan(5), [
        ('Lat Pulldown', 3, '8–12', _m),
        ('T-Bar Row', 3, '8–12', _m),
        ('Reverse Pec Deck', 3, '12–20', _l),
        ('Dumbbell Shrugs', 2, '12–15', _m),
      ]);
      final friday = WorkoutSchedule.getWorkoutForWeekday(5).exercises;
      expect(
        friday.map((e) => e.name),
        everyElement(isNot(contains('Shoulder Press'))),
        reason: 'Friday presses nothing overhead',
      );
      expect(
        friday.where((e) => !e.isOptional).map((e) => e.name),
        isNot(contains('Pull-Ups')),
        reason: 'Pull-Ups are an optional extra, never compulsory',
      );
      // Monday and Friday share one Lat Pulldown definition.
      expect(
        friday.first,
        WorkoutSchedule.getWorkoutForWeekday(1)
            .exercises
            .singleWhere((e) => e.name == 'Lat Pulldown'),
      );
    });

    test('Saturday — Chest + Shoulders with Dumbbell Shoulder Press', () {
      expect(_plan(6), [
        ('Incline Bench Press', 3, '8–10', _m),
        ('Decline Dumbbell Press', 3, '8–12', _m),
        ('Flat Dumbbell Press', 2, '10–12', _m),
        ('Dumbbell Shoulder Press', 2, '10–12', _m),
        ('Pec Deck Fly', 2, '12–15', _l),
        ('Dumbbell Lateral Raise', 3, '12–20', _l),
      ]);
      final press = WorkoutSchedule.getWorkoutForWeekday(6)
          .exercises
          .singleWhere((e) => e.name == 'Dumbbell Shoulder Press');
      expect(press.intensityNote, contains('Not to failure'));
      expect(
        WorkoutSchedule.getWorkoutForWeekday(6).exercises.map((e) => e.name),
        isNot(contains('Reverse Pec Deck')),
      );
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

    test('replaced exercises are gone from the plan', () {
      final names = {
        for (final day in WorkoutSchedule.weeklySchedule)
          for (final e in day.exercises) e.name,
      };
      for (final removed in [
        'Neutral-Grip Lat Pulldown',
        'Chest-Supported Dumbbell Row',
        'Chest-Supported T-Bar Row',
        'Seated / Lying Leg Curl',
        'Lying Leg Curl',
        'Standing Calf Raise',
        'Seated Dumbbell Shoulder Press',
        'Machine Shoulder Press',
        'Hanging Leg Raise',
      ]) {
        expect(names, isNot(contains(removed)), reason: removed);
      }
    });

    test('the plan trains no abs', () {
      for (final day in WorkoutSchedule.weeklySchedule) {
        for (final e in day.exercises) {
          final where = '${day.dayName} ${e.name}';
          expect(e.targetMuscle, isNot(contains('Abs')), reason: where);
          expect(
            [
              for (final label in e.primaryMuscles)
                MuscleAtlas.targetFor(label)?.group,
            ],
            isNot(contains(MuscleGroupId.absCore)),
            reason: where,
          );
        }
      }
    });

    test('shoulder pressing alternates Smith (Tue) and dumbbells (Sat)', () {
      final pressDays = {
        for (final day in WorkoutSchedule.weeklySchedule)
          for (final e in day.exercises)
            if (e.name.contains('Shoulder Press')) day.dayName: e.name,
      };
      expect(pressDays, {
        'Tuesday': 'Smith Machine Shoulder Press',
        'Saturday': 'Dumbbell Shoulder Press',
      });
    });

    test('target muscles match the plan', () {
      String target(int weekday, String name) => WorkoutSchedule
          .getWorkoutForWeekday(weekday)
          .exercises
          .singleWhere((e) => e.name == name)
          .targetMuscle;
      expect(target(1, 'Dumbbell Row / Seated Cable Row'), 'Mid Back / Lats');
      expect(target(1, 'Wrist Curl'), 'Forearms (Inner)');
      expect(target(1, 'Reverse Wrist Curl'), 'Forearms (Outer)');
      expect(target(2, 'Flat Bench Press'), 'Mid Chest');
      expect(target(2, 'Pec Deck Fly'), 'Overall Chest');
      expect(target(2, 'Smith Machine Shoulder Press'), 'Front Delts');
      expect(target(3, 'Hammer Curl'), 'Brachialis / Forearm');
      expect(target(3, 'Triceps Pushdown'), 'Triceps (Lateral/Medial)');
      expect(target(3, 'Overhead Dumbbell Triceps Extension'),
          'Triceps (Long Head)');
      expect(target(5, 'T-Bar Row'), 'Mid Back / Lats');
      expect(target(5, 'Lat Pulldown'), 'Lats');
      expect(target(5, 'Reverse Pec Deck'), 'Rear Delts');
      expect(target(5, 'Dumbbell Shrugs'), 'Upper Traps');
      expect(target(6, 'Flat Dumbbell Press'), 'Mid Chest');
      expect(target(6, 'Dumbbell Shoulder Press'), 'Front Delts');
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

  group('Wednesday arm day alternates every ISO week', () {
    List<String> names(DateTime date) => [
          for (final e in WorkoutSchedule.getWorkoutForDate(date).exercises)
            e.name,
        ];

    const bicepsFirst = [
      'Preacher Curl',
      'Barbell Curl',
      'Hammer Curl',
      'Triceps Pushdown',
      'Overhead Dumbbell Triceps Extension',
      'Lying Dumbbell Triceps Extension',
      'Push-Ups',
      'Pull-Ups',
    ];
    const tricepsFirst = [
      'Triceps Pushdown',
      'Overhead Dumbbell Triceps Extension',
      'Lying Dumbbell Triceps Extension',
      'Preacher Curl',
      'Barbell Curl',
      'Hammer Curl',
      'Push-Ups',
      'Pull-Ups',
    ];

    test('ISO week numbers, including year boundaries', () {
      int week(int y, int m, int d) =>
          WorkoutSchedule.isoWeekNumber(DateTime(y, m, d));
      expect(week(2026, 1, 1), 1); // Thursday
      expect(week(2025, 12, 29), 1); // Monday of 2026-W01
      expect(week(2021, 1, 1), 53); // Friday in 2020-W53
      expect(week(2024, 12, 30), 1); // Monday of 2025-W01
      expect(week(2026, 11, 18), 47);
      expect(week(2026, 11, 25), 48);
      expect(week(2026, 12, 30), 53); // 2026 has 53 ISO weeks
      expect(week(2027, 1, 3), 53); // Sunday still in 2026-W53
      expect(week(2027, 1, 4), 1);
      expect(
        WorkoutSchedule.isoWeekNumber(DateTime(2026, 11, 18, 23, 59)),
        47,
        reason: 'time of day does not matter',
      );
    });

    test('Week A (odd ISO week): triceps first, then biceps', () {
      final wednesday = DateTime(2026, 11, 18); // ISO week 47
      final workout = WorkoutSchedule.getWorkoutForDate(wednesday);
      expect(WorkoutSchedule.armDayOrderFor(wednesday),
          ArmDayOrder.tricepsFirst);
      expect(workout.orderLabel, 'Week A – Triceps first');
      expect(names(wednesday), tricepsFirst);
      expect(workout.title, 'Biceps + Triceps');
    });

    test('Week B (even ISO week): biceps first, then triceps', () {
      final wednesday = DateTime(2026, 11, 25); // ISO week 48
      final workout = WorkoutSchedule.getWorkoutForDate(wednesday);
      expect(WorkoutSchedule.armDayOrderFor(wednesday),
          ArmDayOrder.bicepsFirst);
      expect(workout.orderLabel, 'Week B – Biceps first');
      expect(names(wednesday), bicepsFirst);
    });

    test('every Wednesday of the year follows its ISO week', () {
      var date = DateTime(2026, 1, 7); // first Wednesday of 2026
      while (date.year == 2026) {
        final odd = WorkoutSchedule.isoWeekNumber(date).isOdd;
        expect(names(date), odd ? tricepsFirst : bicepsFirst,
            reason: '$date');
        date = DateTime(date.year, date.month, date.day + 7);
      }
    });

    test('only the order changes: same exercises, sets, reps and intensity',
        () {
      final base = WorkoutSchedule.getWorkoutForWeekday(DateTime.wednesday);
      for (final date in [DateTime(2026, 11, 18), DateTime(2026, 11, 25)]) {
        final week = WorkoutSchedule.getWorkoutForDate(date);
        expect(week.exercises.toSet(), base.exercises.toSet());
        expect(week.exercises.length, base.exercises.length);
        expect((week.weekday, week.title, week.previousTitles),
            (base.weekday, base.title, base.previousTitles));
      }
    });

    test('the weekday plan and other days have a fixed order and no label',
        () {
      final wednesday =
          WorkoutSchedule.getWorkoutForWeekday(DateTime.wednesday);
      expect(wednesday.orderLabel, isNull);
      expect(wednesday.exercises.map((e) => e.name), bicepsFirst);
      // 2026-11-16 … 2026-11-22: Monday to Sunday of an odd (Week A) week.
      for (var day = 16; day <= 22; day++) {
        final date = DateTime(2026, 11, day);
        if (date.weekday == DateTime.wednesday) continue;
        final workout = WorkoutSchedule.getWorkoutForDate(date);
        expect(workout, WorkoutSchedule.getWorkoutForWeekday(date.weekday));
        expect(workout.orderLabel, isNull, reason: workout.dayName);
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
        expect(pullUps.isOptional, isTrue, reason: day.dayName);
      }
      // Every day, including Friday, offers both and requires neither.
      for (final day in WorkoutSchedule.weeklySchedule) {
        expect(_optionalNames(day.weekday), ['Push-Ups', 'Pull-Ups'],
            reason: day.dayName);
        expect(_plan(day.weekday).map((e) => e.$1),
            isNot(anyOf(contains('Push-Ups'), contains('Pull-Ups'))),
            reason: day.dayName);
      }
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
          'Seated Leg Curl',
          ['Hamstrings'],
          ['Gastrocnemius (Calves)'],
          'Curl your heels down and back, focusing on the back of your thighs.',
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
