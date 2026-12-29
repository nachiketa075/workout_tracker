import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/guide/data/muscle_atlas.dart';
import 'package:workout_tracker/features/guide/domain/muscle_group.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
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

Exercise _exercise(int weekday, String name) => WorkoutSchedule
    .getWorkoutForWeekday(weekday)
    .exercises
    .singleWhere((e) => e.name == name);

bool _isCore(Exercise e) => [
      for (final label in e.primaryMuscles) MuscleAtlas.targetFor(label)?.group,
    ].contains(MuscleGroupId.absCore);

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
      for (final weekday in [1, 2, 3, 6, 7]) {
        expect(WorkoutSchedule.getWorkoutForWeekday(weekday).previousTitles,
            isEmpty,
            reason: '$weekday');
      }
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

    test('the plan cannot be changed at runtime', () {
      expect(() => WorkoutSchedule.weeklySchedule.removeLast(),
          throwsUnsupportedError);
      for (final day in WorkoutSchedule.weeklySchedule) {
        expect(() => day.exercises.removeLast(), throwsUnsupportedError,
            reason: day.dayName);
      }
      expect(
        () => WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 18))
            .exercises
            .removeLast(),
        throwsUnsupportedError,
      );
    });
  });

  group('Exercises, order, sets, reps and intensity', () {
    test('Monday — Back + Forearms with compulsory Pull-Ups and a plank', () {
      expect(_plan(1), [
        ('Deadlift', 3, '5', _h),
        ('Pull-Ups', 4, '6–10', _m),
        ('Dumbbell Row / Seated Cable Row', 4, '8–12', _m),
        ('Lat Pulldown', 3, '8–12', _m),
        ('Wrist Curl', 2, '12–15', _l),
        ('Reverse Wrist Curl', 2, '12–15', _l),
        ('Plank', 3, '30 sec', _l),
      ]);
      final deadlift = WorkoutSchedule.getWorkoutForWeekday(1).exercises.first;
      expect(deadlift.name, 'Deadlift');
      expect(deadlift.intensityNote,
          'Technique-focused. Go heavy only after medical clearance.');
      expect(_exercise(1, 'Pull-Ups').isOptional, isFalse);
    });

    test('Tuesday — Chest + Shoulders with Weighted Dips and leg raises', () {
      expect(_plan(2), [
        ('Incline Dumbbell Press', 3, '6–10', _h),
        ('Flat Bench Press', 3, '8–10', _m),
        ('Weighted Dips', 3, '6–10', _h),
        ('Dumbbell Shoulder Press', 3, '8–10', _m),
        ('Dumbbell Lateral Raise', 3, '12–15', _l),
        ('Lying Leg Raise', 3, '10–12', _l),
      ]);
      expect(_exercise(2, 'Weighted Dips').targetDescription,
          contains('Log only the weight you add'));
    });

    test('Wednesday — arm day listed biceps first, Crunches last', () {
      expect(_plan(3), [
        ('Barbell Curl', 4, '8–10', _m),
        ('Hammer Curl', 3, '10–12', _m),
        ('Triceps Pushdown', 4, '10–12', _m),
        ('Overhead Dumbbell Triceps Extension', 3, '10–12', _m),
        ('Crunches', 3, '15', _l),
      ]);
    });

    test('Thursday — Legs, finishing with squats and a side plank', () {
      expect(_plan(4), [
        ('Barbell Back Squat', 4, '6–8', _h),
        ('Leg Press', 3, '10–12', _m),
        ('Seated Leg Curl', 3, '10–12', _m),
        ('Seated Calf Raise', 4, '12–15', _m),
        ('Bodyweight Squats', 2, '20–25', _l),
        ('Side Plank', 2, '20 sec', _l),
      ]);
      expect(_exercise(4, 'Leg Press').isOptional, isFalse);
    });

    test('Friday — Back + Rear Delts: Chin-Ups, no shoulder press', () {
      expect(_plan(5), [
        ('T-Bar Row', 4, '8–10', _m),
        ('Chin-Ups', 4, '6–10', _m),
        ('Seated Cable Row', 3, '10–12', _m),
        ('Dumbbell Rear Delt Fly', 3, '12–15', _l),
        ('Dumbbell Shrugs', 3, '12–15', _m),
        ('Hanging Knee Raise', 3, '8–10', _l),
      ]);
      final friday = WorkoutSchedule.getWorkoutForWeekday(5).exercises;
      expect(
        friday.map((e) => e.name),
        everyElement(isNot(contains('Shoulder Press'))),
        reason: 'Friday presses nothing overhead',
      );
      expect(_exercise(5, 'Pull-Ups').isOptional, isTrue,
          reason: 'Pull-Ups are compulsory on Monday only');
    });

    test('Saturday — Chest + Shoulders with compulsory Push-Ups', () {
      expect(_plan(6), [
        ('Flat Bench Press', 4, '6–8', _h),
        ('Incline Bench Press', 2, '8–10', _m),
        ('Push-Ups', 2, '10–20', _m),
        ('Dumbbell Shoulder Press', 2, '10–12', _m),
        ('Dumbbell Lateral Raise', 3, '12–15', _l),
        ('Walking Lunges', 3, '10', _m),
        ('Crunches', 3, '15', _l),
      ]);
      final pushUps = _exercise(6, 'Push-Ups');
      expect(pushUps.isOptional, isFalse);
      expect(pushUps.intensityNote, 'Stop 1–2 reps before failure.');
      expect(_exercise(6, 'Dumbbell Shoulder Press').intensityNote,
          contains('Not to failure'));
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
        // Earlier plans.
        'Neutral-Grip Lat Pulldown',
        'Chest-Supported Dumbbell Row',
        'Chest-Supported T-Bar Row',
        'Seated / Lying Leg Curl',
        'Lying Leg Curl',
        'Standing Calf Raise',
        'Seated Dumbbell Shoulder Press',
        'Machine Shoulder Press',
        'Hanging Leg Raise',
        // This plan.
        'Straight-Arm Pulldown',
        'Decline Dumbbell Press',
        'Pec Deck Fly',
        'Smith Machine Shoulder Press',
        'Flat Dumbbell Press',
        'Preacher Curl',
        'Lying Dumbbell Triceps Extension',
        'Leg Extension',
        'Reverse Pec Deck',
      ]) {
        expect(names, isNot(contains(removed)), reason: removed);
      }
    });

    test('every training day ends its compulsory work with core', () {
      final core = {
        for (final day in WorkoutSchedule.weeklySchedule)
          day.dayName: [
            for (final e in day.exercises)
              if (!e.isOptional && _isCore(e)) e.name,
          ],
      };
      expect(core, {
        'Monday': ['Plank'],
        'Tuesday': ['Lying Leg Raise'],
        'Wednesday': ['Crunches'],
        'Thursday': ['Side Plank'],
        'Friday': ['Hanging Knee Raise'],
        'Saturday': ['Crunches'],
        'Sunday': <String>[],
      });
      for (final day in WorkoutSchedule.weeklySchedule) {
        if (day.isRestDay) continue;
        final compulsory = day.exercises.where((e) => !e.isOptional);
        expect(core[day.dayName], [compulsory.last.name], reason: day.dayName);
      }
    });

    test('shoulder pressing is Dumbbell Shoulder Press on Tuesday and Saturday',
        () {
      final pressDays = {
        for (final day in WorkoutSchedule.weeklySchedule)
          for (final e in day.exercises)
            if (e.name.contains('Shoulder Press')) day.dayName: e.name,
      };
      expect(pressDays, {
        'Tuesday': 'Dumbbell Shoulder Press',
        'Saturday': 'Dumbbell Shoulder Press',
      });
    });

    test('target muscles match the plan', () {
      expect(_exercise(1, 'Dumbbell Row / Seated Cable Row').targetMuscle,
          'Mid Back / Lats');
      expect(_exercise(1, 'Lat Pulldown').targetMuscle, 'Lats');
      expect(_exercise(1, 'Wrist Curl').targetMuscle, 'Forearms (Inner)');
      expect(_exercise(1, 'Reverse Wrist Curl').targetMuscle,
          'Forearms (Outer)');
      expect(_exercise(1, 'Plank').targetMuscle, 'Abs / Core');
      expect(_exercise(2, 'Flat Bench Press').targetMuscle, 'Mid Chest');
      expect(_exercise(2, 'Weighted Dips').targetMuscle,
          'Lower Chest / Triceps');
      expect(_exercise(2, 'Dumbbell Shoulder Press').targetMuscle,
          'Front Delts');
      expect(_exercise(3, 'Hammer Curl').targetMuscle, 'Brachialis / Forearm');
      expect(_exercise(3, 'Triceps Pushdown').targetMuscle,
          'Triceps (Lateral/Medial)');
      expect(_exercise(3, 'Overhead Dumbbell Triceps Extension').targetMuscle,
          'Triceps (Long Head)');
      expect(_exercise(4, 'Side Plank').targetMuscle, 'Obliques');
      expect(_exercise(5, 'T-Bar Row').targetMuscle, 'Mid Back / Lats');
      expect(_exercise(5, 'Chin-Ups').targetMuscle, 'Lats / Biceps');
      expect(_exercise(5, 'Seated Cable Row').targetMuscle, 'Mid Back / Lats');
      expect(_exercise(5, 'Dumbbell Rear Delt Fly').targetMuscle, 'Rear Delts');
      expect(_exercise(5, 'Dumbbell Shrugs').targetMuscle, 'Upper Traps');
      expect(_exercise(6, 'Walking Lunges').targetMuscle, 'Quads / Glutes');
      expect(_exercise(6, 'Crunches').targetMuscle, 'Abs');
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

  group('No exercise is listed twice on one day', () {
    void expectNoDuplicates(String where, List<Exercise> exercises) {
      final names = exercises.map((e) => e.name).toList();
      final repeated = {
        for (final name in names)
          if (names.where((n) => n == name).length > 1) name,
      };
      expect(repeated, isEmpty, reason: '$where lists $repeated twice');
    }

    test('in the weekly plan', () {
      for (final day in WorkoutSchedule.weeklySchedule) {
        expectNoDuplicates(day.dayName, day.exercises);
      }
    });

    test('on every date of the year, including both Wednesday orders', () {
      for (var date = DateTime(2026, 1, 1);
          date.year == 2026;
          date = DateTime(date.year, date.month, date.day + 1)) {
        expectNoDuplicates(
          '$date',
          WorkoutSchedule.getWorkoutForDate(date).exercises,
        );
      }
    });
  });

  group('Wednesday arm day alternates every ISO week', () {
    List<String> names(DateTime date) => [
          for (final e in WorkoutSchedule.getWorkoutForDate(date).exercises)
            e.name,
        ];

    List<String> compulsoryNames(DateTime date) => [
          for (final e in WorkoutSchedule.getWorkoutForDate(date).exercises)
            if (!e.isOptional) e.name,
        ];

    const bicepsFirst = [
      'Barbell Curl',
      'Hammer Curl',
      'Triceps Pushdown',
      'Overhead Dumbbell Triceps Extension',
      'Crunches',
      'Push-Ups',
      'Pull-Ups',
    ];
    const tricepsFirst = [
      'Triceps Pushdown',
      'Overhead Dumbbell Triceps Extension',
      'Barbell Curl',
      'Hammer Curl',
      'Crunches',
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

    test('Crunches are the last compulsory exercise in Week A and Week B', () {
      final crunches = _exercise(DateTime.wednesday, 'Crunches');
      expect(crunches.isOptional, isFalse);
      for (final (label, wednesday) in [
        ('Week A', DateTime(2026, 11, 18)),
        ('Week B', DateTime(2026, 11, 25)),
      ]) {
        final exercises = WorkoutSchedule.getWorkoutForDate(wednesday).exercises;
        expect(compulsoryNames(wednesday).last, 'Crunches', reason: label);
        expect(exercises.where((e) => e.name == 'Crunches').single, crunches,
            reason: '$label keeps the same Crunches prescription');
        // Only optional extras may follow it.
        final after = exercises.skip(exercises.indexOf(crunches) + 1);
        expect(after.every((e) => e.isOptional), isTrue, reason: label);
      }
    });

    test('every Wednesday of the year follows its ISO week', () {
      var date = DateTime(2026, 1, 7); // first Wednesday of 2026
      while (date.year == 2026) {
        final odd = WorkoutSchedule.isoWeekNumber(date).isOdd;
        expect(names(date), odd ? tricepsFirst : bicepsFirst,
            reason: '$date');
        expect(compulsoryNames(date).last, 'Crunches', reason: '$date');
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

  group('Push-Ups and Pull-Ups', () {
    test('each is compulsory on one day and an optional extra on the rest',
        () {
      String status(int weekday, String name) {
        final e = _exercise(weekday, name);
        return e.isOptional ? 'optional' : 'compulsory';
      }

      for (final day in WorkoutSchedule.weeklySchedule) {
        expect(status(day.weekday, 'Push-Ups'),
            day.weekday == DateTime.saturday ? 'compulsory' : 'optional',
            reason: day.dayName);
        expect(status(day.weekday, 'Pull-Ups'),
            day.weekday == DateTime.monday ? 'compulsory' : 'optional',
            reason: day.dayName);
      }
    });

    test('the optional extras offered each day', () {
      expect(
        {
          for (final day in WorkoutSchedule.weeklySchedule)
            day.dayName: _optionalNames(day.weekday),
        },
        {
          'Monday': ['Push-Ups'],
          'Tuesday': ['Push-Ups', 'Pull-Ups'],
          'Wednesday': ['Push-Ups', 'Pull-Ups'],
          'Thursday': ['Push-Ups', 'Pull-Ups'],
          'Friday': ['Push-Ups', 'Pull-Ups'],
          'Saturday': ['Pull-Ups'],
          'Sunday': ['Push-Ups', 'Pull-Ups'],
        },
      );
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

    test('the compulsory and optional versions are one exercise', () {
      for (final (name, compulsoryDay) in [
        ('Push-Ups', DateTime.saturday),
        ('Pull-Ups', DateTime.monday),
      ]) {
        List<Object> mapping(Exercise e) => [
              e.targetMuscle,
              e.primaryMuscles,
              e.secondaryMuscles,
              e.targetDescription,
            ];
        expect(
          mapping(_exercise(compulsoryDay, name)),
          mapping(_exercise(DateTime.sunday, name)),
          reason: name,
        );
      }
    });
  });

  group('Timed exercises', () {
    test('Plank and Side Plank are the only timed exercises', () {
      final timed = {
        for (final day in WorkoutSchedule.weeklySchedule)
          for (final e in day.exercises)
            if (e.isTimed) e.name: e.reps,
      };
      expect(timed, {'Plank': '30 sec', 'Side Plank': '20 sec'});
    });

    test('they say how to log them: seconds in the reps field', () {
      for (final (weekday, name) in [
        (DateTime.monday, 'Plank'),
        (DateTime.thursday, 'Side Plank'),
      ]) {
        final description = _exercise(weekday, name).targetDescription;
        expect(description, contains('seconds'), reason: name);
        expect(description, contains('reps field'), reason: name);
      }
      expect(_exercise(DateTime.thursday, 'Side Plank').targetDescription,
          contains('per side'));
    });

    test('Walking Lunges reps are per leg', () {
      expect(_exercise(DateTime.saturday, 'Walking Lunges').targetDescription,
          contains('per leg'));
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

    test('every exercise has secondary muscles', () {
      for (final (day, e) in allExercises) {
        expect(e.secondaryMuscles, isNotEmpty, reason: '$day ${e.name}');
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
      for (final (day, e) in allExercises) {
        final mapping = [
          e.targetMuscle,
          e.primaryMuscles,
          e.secondaryMuscles,
          e.targetDescription,
        ];
        expect(byName.putIfAbsent(e.name, () => mapping), mapping,
            reason: '$day ${e.name}');
      }
      // The exercises this plan schedules on more than one day.
      final days = <String, Set<String>>{};
      for (final (day, e) in allExercises) {
        days.putIfAbsent(e.name, () => {}).add(day);
      }
      expect(
        {
          for (final entry in days.entries)
            if (entry.value.length > 1) entry.key,
        },
        {
          'Push-Ups',
          'Pull-Ups',
          'Flat Bench Press',
          'Dumbbell Shoulder Press',
          'Dumbbell Lateral Raise',
          'Crunches',
        },
      );
    });

    test('key exercises map to the specified primary and secondary muscles', () {
      const row = (
        [
          'Latissimus Dorsi (Lats)',
          'Rhomboids (Mid Back)',
          'Middle Trapezius (Mid Traps)',
        ],
        ['Biceps', 'Posterior Deltoids (Rear Delts)'],
      );
      const legs = (
        ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
        ['Hamstrings', 'Adductors (Inner Thighs)'],
      );
      const abs = (
        ['Rectus Abdominis (Abs)'],
        ['Obliques (Side Abs)'],
      );
      const raises = (
        ['Rectus Abdominis (Abs)'],
        ['Hip Flexors (Iliopsoas)'],
      );
      final spec = <(String, (List<String>, List<String>))>[
        (
          'Incline Dumbbell Press',
          (
            ['Upper Chest (Clavicular Head of Pectoralis Major)'],
            ['Anterior Deltoids (Front Delts)', 'Triceps'],
          ),
        ),
        (
          'Lat Pulldown',
          (['Latissimus Dorsi (Lats)'], ['Biceps', 'Brachialis', 'Teres Major']),
        ),
        (
          'Dumbbell Lateral Raise',
          (
            ['Lateral Deltoids (Side Delts)'],
            ['Supraspinatus (Rotator Cuff)', 'Upper Trapezius (Upper Traps)'],
          ),
        ),
        (
          'Overhead Dumbbell Triceps Extension',
          (
            ['Triceps Long Head'],
            ['Triceps Lateral Head', 'Triceps Medial Head'],
          ),
        ),
        (
          'Leg Press',
          (
            ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
            ['Adductors (Inner Thighs)', 'Hamstrings'],
          ),
        ),
        ('Seated Leg Curl', (['Hamstrings'], ['Gastrocnemius (Calves)'])),
        // New in this plan.
        (
          'Weighted Dips',
          (
            ['Lower Chest Emphasis (Sternocostal Fibres of Pectoralis Major)'],
            ['Triceps', 'Anterior Deltoids (Front Delts)'],
          ),
        ),
        ('Dumbbell Row / Seated Cable Row', row),
        ('Seated Cable Row', row),
        (
          'Dumbbell Rear Delt Fly',
          (
            ['Posterior Deltoids (Rear Delts)'],
            ['Rhomboids (Mid Back)', 'Middle Trapezius (Mid Traps)'],
          ),
        ),
        (
          'Chin-Ups',
          (['Latissimus Dorsi (Lats)', 'Biceps'], ['Brachialis', 'Upper Back']),
        ),
        ('Walking Lunges', legs),
        ('Bodyweight Squats', legs),
        ('Plank', abs),
        ('Crunches', abs),
        ('Side Plank', (['Obliques (Side Abs)'], ['Rectus Abdominis (Abs)'])),
        ('Lying Leg Raise', raises),
        ('Hanging Knee Raise', raises),
      ];

      for (final (name, (primary, secondary)) in spec) {
        final e = allExercises.firstWhere((x) => x.$2.name == name).$2;
        expect(e.primaryMuscles, primary, reason: name);
        expect(e.secondaryMuscles, secondary, reason: name);
      }

      String description(String name) =>
          allExercises.firstWhere((x) => x.$2.name == name).$2.targetDescription;
      expect(description('Incline Dumbbell Press'),
          'Focus on the upper chest while pressing the dumbbells upward.');
      expect(description('Lat Pulldown'),
          'Drive your elbows downward and focus on contracting your lats.');
      expect(description('Leg Press'),
          'Push through your feet while maintaining controlled knee movement.');
    });
  });
}
