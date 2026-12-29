import '../domain/models/daily_workout.dart';
import '../domain/models/exercise.dart';
import '../domain/models/exercise_intensity.dart';

/// Order of the Wednesday arm day, which alternates every ISO week.
enum ArmDayOrder {
  /// Week A (odd ISO week number): triceps exercises first.
  tricepsFirst('Week A – Triceps first'),

  /// Week B (even ISO week number): biceps exercises first.
  bicepsFirst('Week B – Biceps first');

  const ArmDayOrder(this.label);

  /// Short label shown on the day (e.g. 'Week A – Triceps first').
  final String label;
}

/// Centralized local repository providing the immutable 7-day workout schedule:
/// six training days plus a complete rest day on Sunday.
///
/// This is the single source of truth for exercises, sets, reps, intensity and
/// muscle targets; the Guide reads it rather than keeping its own copy.
///
/// [weeklySchedule] lists Wednesday's arm day biceps first; use
/// [getWorkoutForDate] for the order of a specific week.
abstract final class WorkoutSchedule {
  // ---------------------------------------------------------------------------
  // Exercises scheduled on more than one day. One definition keeps the name
  // and muscle targets identical wherever the exercise appears, so its logged
  // history and records stay under a single name. Where the volume differs
  // between days, each day adds its own with [Exercise.copyWith].
  // ---------------------------------------------------------------------------

  /// Compulsory on Saturday, an optional extra on every other day.
  static const Exercise _pushUps = Exercise(
    name: 'Push-Ups',
    targetMuscle: 'Chest',
    primaryMuscles: ['Pectoralis Major (Chest)'],
    secondaryMuscles: [
      'Triceps',
      'Anterior Deltoids (Front Delts)',
      'Serratus Anterior (Side Ribs)',
    ],
    targetDescription:
        'Keep your body straight and lower yourself with control, focusing on your chest.',
  );

  /// Compulsory on Monday, an optional extra on every other day.
  static const Exercise _pullUps = Exercise(
    name: 'Pull-Ups',
    targetMuscle: 'Lats / Upper Back',
    primaryMuscles: ['Latissimus Dorsi (Lats)', 'Teres Major'],
    secondaryMuscles: ['Biceps', 'Brachialis', 'Upper Back'],
    targetDescription:
        'Pull your elbows down toward your sides and focus on your lats.',
  );

  // Optional extras carry suggested volume only; they never need to be logged
  // for a workout to be completed.
  static final Exercise _optionalPushUps = _pushUps.copyWith(
    isOptional: true,
    sets: 1,
    reps: '10–15',
    intensity: ExerciseIntensity.moderate,
  );

  static final Exercise _optionalPullUps = _pullUps.copyWith(
    isOptional: true,
    sets: 1,
    reps: '3–5',
    intensity: ExerciseIntensity.moderate,
  );

  /// Tuesday (moderate) and Saturday (heavy).
  static const Exercise _flatBenchPress = Exercise(
    name: 'Flat Bench Press',
    targetMuscle: 'Mid Chest',
    primaryMuscles: ['Mid/Overall Chest (Pectoralis Major)'],
    secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
    targetDescription:
        'Focus on the chest while lowering and pressing the bar.',
  );

  /// Tuesday and Saturday, with different volume; moderate on both days.
  static const Exercise _dumbbellShoulderPress = Exercise(
    name: 'Dumbbell Shoulder Press',
    targetMuscle: 'Front Delts',
    intensityNote: 'Not to failure.',
    primaryMuscles: ['Anterior Deltoids (Front Delts)'],
    secondaryMuscles: ['Lateral Deltoids (Side Delts)', 'Triceps'],
    targetDescription:
        'Press the dumbbells overhead in a smooth path and stop a rep or two short of failure.',
  );

  /// Tuesday and Saturday, same volume.
  static const Exercise _dumbbellLateralRaise = Exercise(
    name: 'Dumbbell Lateral Raise',
    targetMuscle: 'Side Delts',
    sets: 3,
    reps: '12–15',
    intensity: ExerciseIntensity.light,
    primaryMuscles: ['Lateral Deltoids (Side Delts)'],
    secondaryMuscles: [
      'Supraspinatus (Rotator Cuff)',
      'Upper Trapezius (Upper Traps)',
    ],
    targetDescription:
        'Raise your arms out to the sides to target your side shoulders.',
  );

  /// Wednesday (always the last compulsory exercise) and Saturday.
  static const Exercise _crunches = Exercise(
    name: 'Crunches',
    targetMuscle: 'Abs',
    sets: 3,
    reps: '15',
    intensity: ExerciseIntensity.light,
    primaryMuscles: ['Rectus Abdominis (Abs)'],
    secondaryMuscles: ['Obliques (Side Abs)'],
    targetDescription:
        'Curl your ribs toward your hips and squeeze your abs, keeping your lower back on the floor.',
  );

  // Monday's Dumbbell Row / Seated Cable Row and Friday's Seated Cable Row
  // are logged separately but train the same muscles.
  static const List<String> _rowPrimaryMuscles = [
    'Latissimus Dorsi (Lats)',
    'Rhomboids (Mid Back)',
    'Middle Trapezius (Mid Traps)',
  ];
  static const List<String> _rowSecondaryMuscles = [
    'Biceps',
    'Posterior Deltoids (Rear Delts)',
  ];

  // ---------------------------------------------------------------------------
  // Wednesday arm day. The order alternates every ISO week (see
  // [getWorkoutForDate]): Week A (odd) triceps first, Week B (even) biceps
  // first. Crunches always follow the arm exercises.
  // ---------------------------------------------------------------------------
  static const List<Exercise> _bicepsExercises = [
    Exercise(
      name: 'Barbell Curl',
      targetMuscle: 'Biceps',
      sets: 4,
      reps: '8–10',
      intensity: ExerciseIntensity.moderate,
      primaryMuscles: ['Biceps Brachii (Long and Short Heads)'],
      secondaryMuscles: ['Brachialis', 'Brachioradialis (Upper Forearm)'],
      targetDescription:
          'Focus on bending the elbow and contracting the biceps.',
    ),
    Exercise(
      name: 'Hammer Curl',
      targetMuscle: 'Brachialis / Forearm',
      sets: 3,
      reps: '10–12',
      intensity: ExerciseIntensity.moderate,
      primaryMuscles: ['Brachialis', 'Brachioradialis (Upper Forearm)'],
      secondaryMuscles: ['Biceps Brachii'],
      targetDescription:
          'Maintain a neutral grip and focus on the upper forearm and brachialis.',
    ),
  ];

  static const List<Exercise> _tricepsExercises = [
    Exercise(
      name: 'Triceps Pushdown',
      targetMuscle: 'Triceps (Lateral/Medial)',
      sets: 4,
      reps: '10–12',
      intensity: ExerciseIntensity.moderate,
      primaryMuscles: ['Triceps Lateral Head', 'Triceps Medial Head'],
      secondaryMuscles: ['Triceps Long Head'],
      targetDescription:
          'Extend your elbows and focus on contracting the triceps.',
    ),
    Exercise(
      name: 'Overhead Dumbbell Triceps Extension',
      targetMuscle: 'Triceps (Long Head)',
      sets: 3,
      reps: '10–12',
      intensity: ExerciseIntensity.moderate,
      primaryMuscles: ['Triceps Long Head'],
      secondaryMuscles: ['Triceps Lateral Head', 'Triceps Medial Head'],
      targetDescription:
          'Extend your elbows while keeping your upper arms stable.',
    ),
  ];

  static final List<DailyWorkout> weeklySchedule = List.unmodifiable([
    // -------------------------------------------------------------------------
    // Monday — Back + Forearms
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.monday,
      dayName: 'Monday',
      title: 'Back + Forearms',
      exercises: List.unmodifiable([
        const Exercise(
          name: 'Deadlift',
          targetMuscle: 'Back / Posterior Chain',
          sets: 3,
          reps: '5',
          intensity: ExerciseIntensity.heavy,
          intensityNote:
              'Technique-focused. Go heavy only after medical clearance.',
          primaryMuscles: [
            'Gluteus Maximus (Glutes)',
            'Hamstrings',
            'Spinal Erectors (Lower Back)',
          ],
          secondaryMuscles: [
            'Trapezius (Traps)',
            'Upper Back',
            'Forearms (Grip)',
            'Quadriceps (Quads)',
          ],
          targetDescription:
              'Focus on hip extension and maintaining a stable spine while lifting.',
        ),
        _pullUps.copyWith(
          sets: 4,
          reps: '6–10',
          intensity: ExerciseIntensity.moderate,
        ),
        // One-Arm Dumbbell Row, or Seated Cable Row as the alternative. The
        // app has no exercise swaps, so both share this one entry.
        const Exercise(
          name: 'Dumbbell Row / Seated Cable Row',
          targetMuscle: 'Mid Back / Lats',
          sets: 4,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: _rowPrimaryMuscles,
          secondaryMuscles: _rowSecondaryMuscles,
          targetDescription:
              'Pull your elbow back toward your hip and squeeze your lats and mid back.',
        ),
        const Exercise(
          name: 'Lat Pulldown',
          targetMuscle: 'Lats',
          sets: 3,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Latissimus Dorsi (Lats)'],
          secondaryMuscles: ['Biceps', 'Brachialis', 'Teres Major'],
          targetDescription:
              'Drive your elbows downward and focus on contracting your lats.',
        ),
        const Exercise(
          name: 'Wrist Curl',
          targetMuscle: 'Forearms (Inner)',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Forearm Wrist Flexors (Inner Forearm)'],
          secondaryMuscles: ['Finger Flexors (Grip)'],
          targetDescription:
              'Curl your wrists upward to focus on the inner forearm.',
        ),
        const Exercise(
          name: 'Reverse Wrist Curl',
          targetMuscle: 'Forearms (Outer)',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Forearm Wrist Extensors (Outer Forearm)'],
          secondaryMuscles: ['Brachioradialis (Upper Forearm)'],
          targetDescription:
              'Extend your wrists upward to focus on the outer forearm.',
        ),
        const Exercise(
          name: 'Plank',
          targetMuscle: 'Abs / Core',
          sets: 3,
          reps: '30 sec',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Rectus Abdominis (Abs)'],
          secondaryMuscles: ['Obliques (Side Abs)'],
          targetDescription:
              'Hold a straight line from head to heels and brace your abs. '
              'Log the seconds you hold in the reps field.',
        ),
        _optionalPushUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Tuesday — Chest + Shoulders (upper chest first)
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.tuesday,
      dayName: 'Tuesday',
      title: 'Chest + Shoulders',
      exercises: List.unmodifiable([
        const Exercise(
          name: 'Incline Dumbbell Press',
          targetMuscle: 'Upper Chest',
          sets: 3,
          reps: '6–10',
          intensity: ExerciseIntensity.heavy,
          primaryMuscles: [
            'Upper Chest (Clavicular Head of Pectoralis Major)',
          ],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
          targetDescription:
              'Focus on the upper chest while pressing the dumbbells upward.',
        ),
        _flatBenchPress.copyWith(
          sets: 3,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
        ),
        const Exercise(
          name: 'Weighted Dips',
          targetMuscle: 'Lower Chest / Triceps',
          sets: 3,
          reps: '6–10',
          intensity: ExerciseIntensity.heavy,
          primaryMuscles: [
            'Lower Chest Emphasis (Sternocostal Fibres of Pectoralis Major)',
          ],
          secondaryMuscles: ['Triceps', 'Anterior Deltoids (Front Delts)'],
          targetDescription:
              'Lean slightly forward and lower until you feel a stretch in your '
              'lower chest, then press up. Log only the weight you add, not '
              'your bodyweight.',
        ),
        _dumbbellShoulderPress.copyWith(
          sets: 3,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
        ),
        _dumbbellLateralRaise,
        const Exercise(
          name: 'Lying Leg Raise',
          targetMuscle: 'Abs',
          sets: 3,
          reps: '10–12',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Rectus Abdominis (Abs)'],
          secondaryMuscles: ['Hip Flexors (Iliopsoas)'],
          targetDescription:
              'Keep your lower back pressed down and raise your legs by curling '
              'your pelvis up with your abs.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Wednesday — Biceps + Triceps (arm order alternates weekly), then Crunches
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.wednesday,
      dayName: 'Wednesday',
      title: 'Biceps + Triceps',
      exercises: List.unmodifiable([
        ..._bicepsExercises,
        ..._tricepsExercises,
        _crunches,
        _optionalPushUps,
        _optionalPullUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Thursday — Legs, finishing with a side plank
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.thursday,
      dayName: 'Thursday',
      title: 'Legs',
      previousTitles: const ['Legs + Abs'],
      exercises: List.unmodifiable([
        const Exercise(
          name: 'Barbell Back Squat',
          targetMuscle: 'Quads / Glutes',
          sets: 4,
          reps: '6–8',
          intensity: ExerciseIntensity.heavy,
          primaryMuscles: ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          secondaryMuscles: [
            'Adductors (Inner Thighs)',
            'Hamstrings',
            'Spinal Erectors (Lower Back)',
          ],
          targetDescription:
              'Focus on driving through your legs while maintaining a stable torso.',
        ),
        const Exercise(
          name: 'Leg Press',
          targetMuscle: 'Quads / Glutes',
          sets: 3,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          secondaryMuscles: ['Adductors (Inner Thighs)', 'Hamstrings'],
          targetDescription:
              'Push through your feet while maintaining controlled knee movement.',
        ),
        const Exercise(
          name: 'Seated Leg Curl',
          targetMuscle: 'Hamstrings',
          sets: 3,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Hamstrings'],
          secondaryMuscles: ['Gastrocnemius (Calves)'],
          targetDescription:
              'Curl your heels down and back, focusing on the back of your thighs.',
        ),
        const Exercise(
          name: 'Seated Calf Raise',
          targetMuscle: 'Calves',
          sets: 4,
          reps: '12–15',
          intensity: ExerciseIntensity.moderate,
          // Bent knees shift the work from the gastrocnemius to the soleus.
          primaryMuscles: ['Soleus (Deep Calf)'],
          secondaryMuscles: ['Gastrocnemius (Calves)'],
          targetDescription:
              'Push up onto the balls of your feet with knees bent and squeeze your calves.',
        ),
        const Exercise(
          name: 'Bodyweight Squats',
          targetMuscle: 'Quads / Glutes',
          sets: 2,
          reps: '20–25',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          secondaryMuscles: ['Hamstrings', 'Adductors (Inner Thighs)'],
          targetDescription:
              'Sit down between your heels and stand up by driving through your '
              'whole foot, keeping your chest up.',
        ),
        const Exercise(
          name: 'Side Plank',
          targetMuscle: 'Obliques',
          sets: 2,
          reps: '20 sec',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Obliques (Side Abs)'],
          secondaryMuscles: ['Rectus Abdominis (Abs)'],
          targetDescription:
              'Lift your hips into a straight line and brace the side of your '
              'waist. Hold the time per side, and log the seconds per side in '
              'the reps field.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Friday — Back + Rear Delts, finishing with hanging knee raises. No
    // shoulder press: Tuesday and Saturday cover pressing.
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.friday,
      dayName: 'Friday',
      title: 'Back + Rear Delts',
      previousTitles: const ['Back + Shoulders + Abs'],
      exercises: List.unmodifiable([
        // Standard (not chest-supported) T-Bar Row.
        const Exercise(
          name: 'T-Bar Row',
          targetMuscle: 'Mid Back / Lats',
          sets: 4,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Latissimus Dorsi (Lats)',
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
          ],
          secondaryMuscles: [
            'Spinal Erectors (Lower Back)',
            'Biceps',
            'Posterior Deltoids (Rear Delts)',
          ],
          targetDescription:
              'Keep a flat back and row the bar toward your lower chest, squeezing your mid back.',
        ),
        const Exercise(
          name: 'Chin-Ups',
          targetMuscle: 'Lats / Biceps',
          sets: 4,
          reps: '6–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Latissimus Dorsi (Lats)', 'Biceps'],
          secondaryMuscles: ['Brachialis', 'Upper Back'],
          targetDescription:
              'With your palms facing you, pull your elbows down to your sides '
              'and focus on your lats and biceps.',
        ),
        const Exercise(
          name: 'Seated Cable Row',
          targetMuscle: 'Mid Back / Lats',
          sets: 3,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: _rowPrimaryMuscles,
          secondaryMuscles: _rowSecondaryMuscles,
          targetDescription:
              'Sit tall and pull the handle to your stomach, driving your '
              'elbows back and squeezing your mid back.',
        ),
        const Exercise(
          name: 'Dumbbell Rear Delt Fly',
          targetMuscle: 'Rear Delts',
          sets: 3,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Posterior Deltoids (Rear Delts)'],
          secondaryMuscles: [
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
          ],
          targetDescription:
              'Hinge forward and open your arms out wide, focusing on the rear '
              'shoulders.',
        ),
        const Exercise(
          name: 'Dumbbell Shrugs',
          targetMuscle: 'Upper Traps',
          sets: 3,
          reps: '12–15',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Upper Trapezius (Upper Traps)'],
          secondaryMuscles: ['Levator Scapulae (Side of Neck)'],
          targetDescription:
              'Elevate your shoulders vertically and focus on the upper traps.',
        ),
        const Exercise(
          name: 'Hanging Knee Raise',
          targetMuscle: 'Abs',
          sets: 3,
          reps: '8–10',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Rectus Abdominis (Abs)'],
          secondaryMuscles: ['Hip Flexors (Iliopsoas)'],
          targetDescription:
              'Hang still and bring your knees up by curling your pelvis toward '
              'your ribs with your abs.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Saturday — Chest + Shoulders, then lunges and crunches
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.saturday,
      dayName: 'Saturday',
      title: 'Chest + Shoulders',
      exercises: List.unmodifiable([
        _flatBenchPress.copyWith(
          sets: 4,
          reps: '6–8',
          intensity: ExerciseIntensity.heavy,
        ),
        const Exercise(
          name: 'Incline Bench Press',
          targetMuscle: 'Upper Chest',
          sets: 2,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Upper Chest (Clavicular Head of Pectoralis Major)',
          ],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
          targetDescription:
              'Focus on the upper chest throughout the pressing movement.',
        ),
        _pushUps.copyWith(
          sets: 2,
          reps: '10–20',
          intensity: ExerciseIntensity.moderate,
          intensityNote: 'Stop 1–2 reps before failure.',
        ),
        _dumbbellShoulderPress.copyWith(
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
        ),
        _dumbbellLateralRaise,
        const Exercise(
          name: 'Walking Lunges',
          targetMuscle: 'Quads / Glutes',
          sets: 3,
          reps: '10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          secondaryMuscles: ['Hamstrings', 'Adductors (Inner Thighs)'],
          targetDescription:
              'Step forward and lower under control, then drive through your '
              'front heel into the next step. The reps are per leg.',
        ),
        _crunches,
        _optionalPullUps,
      ]),
    ),

    // -------------------------------------------------------------------------
    // Sunday — Complete Rest. No compulsory training; the daily optional
    // exercises stay available but never turn this into a required workout.
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.sunday,
      dayName: 'Sunday',
      title: 'Complete Rest',
      isRestDay: true,
      exercises: List.unmodifiable([
        _optionalPushUps,
        _optionalPullUps,
      ]),
    ),
  ]);

  /// Weekdays (1 = Monday … 7 = Sunday) scheduled as rest days.
  static Set<int> get restWeekdays => {
        for (final day in weeklySchedule)
          if (day.isRestDay) day.weekday,
      };

  /// Retrieves the scheduled [DailyWorkout] for a given [weekday] (1 = Monday, 7 = Sunday).
  static DailyWorkout getWorkoutForWeekday(int weekday) {
    // Normalize into 1..7
    final normalized = ((weekday - 1) % 7 + 7) % 7 + 1;
    return weeklySchedule.firstWhere((workout) => workout.weekday == normalized);
  }

  /// Retrieves the scheduled [DailyWorkout] for a given [date]. On Wednesday
  /// the arm day's order follows [armDayOrderFor] and carries its label.
  static DailyWorkout getWorkoutForDate(DateTime date) {
    final workout = getWorkoutForWeekday(date.weekday);
    if (workout.weekday != DateTime.wednesday) return workout;
    final order = armDayOrderFor(date);
    final arms = order == ArmDayOrder.tricepsFirst
        ? [..._tricepsExercises, ..._bicepsExercises]
        : [..._bicepsExercises, ..._tricepsExercises];
    return DailyWorkout(
      weekday: workout.weekday,
      dayName: workout.dayName,
      title: workout.title,
      isRestDay: workout.isRestDay,
      previousTitles: workout.previousTitles,
      orderLabel: order.label,
      exercises: List.unmodifiable([
        ...arms,
        // Everything else keeps its place after the arm exercises: Crunches
        // stay the last compulsory exercise, then the optional extras.
        ...workout.exercises.where((e) => !arms.contains(e)),
      ]),
    );
  }

  /// Wednesday's order in the week of [date]: Week A (odd ISO week number)
  /// trains triceps first, Week B (even) biceps first.
  static ArmDayOrder armDayOrderFor(DateTime date) => isoWeekNumber(date).isOdd
      ? ArmDayOrder.tricepsFirst
      : ArmDayOrder.bicepsFirst;

  /// ISO-8601 week number (1–53) of [date]: weeks start on Monday and week 1
  /// is the week containing the year's first Thursday.
  static int isoWeekNumber(DateTime date) {
    // Calendar date in UTC, so daylight-saving changes never shift the count.
    final day = DateTime.utc(date.year, date.month, date.day);
    final thursday = day.add(Duration(days: DateTime.thursday - day.weekday));
    final firstOfYear = DateTime.utc(thursday.year, 1, 1);
    return thursday.difference(firstOfYear).inDays ~/ 7 + 1;
  }
}
