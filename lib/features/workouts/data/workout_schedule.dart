import '../domain/models/daily_workout.dart';
import '../domain/models/exercise.dart';
import '../domain/models/exercise_intensity.dart';

/// Centralized local repository providing the immutable 7-day workout schedule:
/// six training days plus a complete rest day on Sunday.
///
/// This is the single source of truth for exercises, sets, reps, intensity and
/// muscle targets; the Guide reads it rather than keeping its own copy.
abstract final class WorkoutSchedule {
  // ---------------------------------------------------------------------------
  // Daily optional exercises — appended to every day. Suggested volume only;
  // they never need to be logged for a workout to be completed.
  // ---------------------------------------------------------------------------
  static const Exercise _optionalPushUps = Exercise(
    name: 'Push-Ups',
    targetMuscle: 'Chest',
    isOptional: true,
    sets: 1,
    reps: '10–15',
    intensity: ExerciseIntensity.moderate,
    primaryMuscles: ['Pectoralis Major (Chest)'],
    secondaryMuscles: [
      'Triceps',
      'Anterior Deltoids (Front Delts)',
      'Serratus Anterior (Side Ribs)',
    ],
    targetDescription:
        'Keep your body straight and lower yourself with control, focusing on your chest.',
  );

  static const Exercise _optionalPullUps = Exercise(
    name: 'Pull-Ups',
    targetMuscle: 'Lats / Upper Back',
    isOptional: true,
    sets: 1,
    reps: '3–5',
    intensity: ExerciseIntensity.moderate,
    primaryMuscles: ['Latissimus Dorsi (Lats)', 'Teres Major'],
    secondaryMuscles: ['Biceps', 'Brachialis', 'Upper Back'],
    targetDescription:
        'Pull your elbows down toward your sides and focus on your lats.',
  );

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
          name: 'Deadlift',
          targetMuscle: 'Back / Posterior Chain',
          sets: 3,
          reps: '3–5',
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
        Exercise(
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
        // Shown in the plan as "Chest-Supported Row"; the existing name is
        // kept so its logged history, PRs and quick-fill carry over.
        Exercise(
          name: 'Chest-Supported Dumbbell Row',
          targetMuscle: 'Mid Back',
          sets: 3,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
            'Latissimus Dorsi (Lats)',
          ],
          secondaryMuscles: ['Biceps', 'Posterior Deltoids (Rear Delts)'],
          targetDescription:
              'Pull your elbows backward and focus on the middle back and lats.',
        ),
        Exercise(
          name: 'Straight-Arm Pulldown',
          targetMuscle: 'Lats',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Latissimus Dorsi (Lats)'],
          secondaryMuscles: ['Teres Major', 'Triceps Long Head'],
          targetDescription:
              'Keep your elbows slightly bent and pull using your lats.',
        ),
        Exercise(
          name: 'Wrist Curl',
          targetMuscle: 'Forearms',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Forearm Wrist Flexors (Inner Forearm)'],
          secondaryMuscles: ['Finger Flexors (Grip)'],
          targetDescription:
              'Curl your wrists upward to focus on the inner forearm.',
        ),
        Exercise(
          name: 'Reverse Wrist Curl',
          targetMuscle: 'Forearms',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Forearm Wrist Extensors (Outer Forearm)'],
          secondaryMuscles: ['Brachioradialis (Upper Forearm)'],
          targetDescription:
              'Extend your wrists upward to focus on the outer forearm.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ],
    ),

    // -------------------------------------------------------------------------
    // Tuesday — Chest + Shoulders (Upper Chest Priority)
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.tuesday,
      dayName: 'Tuesday',
      title: 'Chest + Shoulders',
      exercises: [
        Exercise(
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
        Exercise(
          name: 'Flat Bench Press',
          targetMuscle: 'Chest',
          sets: 3,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Mid/Overall Chest (Pectoralis Major)'],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
          targetDescription:
              'Focus on the chest while lowering and pressing the bar.',
        ),
        Exercise(
          name: 'Decline Dumbbell Press',
          targetMuscle: 'Lower Chest',
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Lower Chest Emphasis (Sternocostal Fibres of Pectoralis Major)',
          ],
          secondaryMuscles: ['Triceps', 'Anterior Deltoids (Front Delts)'],
          targetDescription: 'Focus on the lower chest while pressing upward.',
        ),
        Exercise(
          name: 'Pec Deck Fly',
          targetMuscle: 'Chest',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Pectoralis Major (Overall Chest)'],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)'],
          targetDescription:
              'Bring the arms together by contracting the chest.',
        ),
        Exercise(
          name: 'Smith Machine Shoulder Press',
          targetMuscle: 'Front / Side Delts',
          sets: 2,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Anterior Deltoids (Front Delts)'],
          secondaryMuscles: ['Lateral Deltoids (Side Delts)', 'Triceps'],
          targetDescription:
              'Focus on the front shoulders while pressing overhead.',
        ),
        Exercise(
          name: 'Dumbbell Lateral Raise',
          targetMuscle: 'Side Delts',
          sets: 3,
          reps: '12–20',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Lateral Deltoids (Side Delts)'],
          secondaryMuscles: [
            'Supraspinatus (Rotator Cuff)',
            'Upper Trapezius (Upper Traps)',
          ],
          targetDescription:
              'Raise your arms out to the sides to target your side shoulders.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ],
    ),

    // -------------------------------------------------------------------------
    // Wednesday — Biceps + Triceps (dedicated arm day)
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.wednesday,
      dayName: 'Wednesday',
      title: 'Biceps + Triceps',
      exercises: [
        Exercise(
          name: 'Preacher Curl',
          targetMuscle: 'Biceps',
          sets: 3,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Biceps Brachii'],
          secondaryMuscles: ['Brachialis'],
          targetDescription:
              'Keep your upper arms supported and contract your biceps while curling.',
        ),
        Exercise(
          name: 'Barbell Curl',
          targetMuscle: 'Biceps',
          sets: 2,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Biceps Brachii (Long and Short Heads)'],
          secondaryMuscles: ['Brachialis', 'Brachioradialis (Upper Forearm)'],
          targetDescription:
              'Focus on bending the elbow and contracting the biceps.',
        ),
        Exercise(
          name: 'Hammer Curl',
          targetMuscle: 'Brachialis / Brachioradialis',
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Brachialis', 'Brachioradialis (Upper Forearm)'],
          secondaryMuscles: ['Biceps Brachii'],
          targetDescription:
              'Maintain a neutral grip and focus on the upper forearm and brachialis.',
        ),
        Exercise(
          name: 'Triceps Pushdown',
          targetMuscle: 'Triceps',
          sets: 3,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Triceps Lateral Head', 'Triceps Medial Head'],
          secondaryMuscles: ['Triceps Long Head'],
          targetDescription:
              'Extend your elbows and focus on contracting the triceps.',
        ),
        // Shown in the plan as "Overhead Dumbbell Extension"; the existing
        // name is kept so its logged history, PRs and quick-fill carry over.
        Exercise(
          name: 'Overhead Dumbbell Triceps Extension',
          targetMuscle: 'Long Head Triceps',
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Triceps Long Head'],
          secondaryMuscles: ['Triceps Lateral Head', 'Triceps Medial Head'],
          targetDescription:
              'Extend your elbows while keeping your upper arms stable.',
        ),
        Exercise(
          name: 'Lying Dumbbell Triceps Extension',
          targetMuscle: 'Triceps',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Triceps Brachii'],
          secondaryMuscles: ['Anconeus (Small Elbow Extensor)'],
          targetDescription:
              'Bend and extend your elbows while keeping your upper arms controlled.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ],
    ),

    // -------------------------------------------------------------------------
    // Thursday — Legs + Abs
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.thursday,
      dayName: 'Thursday',
      title: 'Legs + Abs',
      previousTitles: ['Legs'],
      exercises: [
        Exercise(
          name: 'Barbell Back Squat',
          targetMuscle: 'Quads / Glutes',
          sets: 3,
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
        Exercise(
          name: 'Leg Press',
          targetMuscle: 'Quads / Glutes',
          sets: 3,
          reps: '10–15',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Quadriceps (Quads)', 'Gluteus Maximus (Glutes)'],
          secondaryMuscles: ['Adductors (Inner Thighs)', 'Hamstrings'],
          targetDescription:
              'Push through your feet while maintaining controlled knee movement.',
        ),
        Exercise(
          name: 'Leg Extension',
          targetMuscle: 'Quads',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: [
            'Quadriceps (Rectus Femoris, Vastus Lateralis, Vastus Medialis, Vastus Intermedius)',
          ],
          // No significant secondary movers: the quadriceps act in isolation.
          secondaryMuscles: [],
          targetDescription:
              'Straighten your knees and contract your quadriceps.',
        ),
        // Shown in the plan as "Seated Leg Curl"; the existing name is kept
        // so its logged history, PRs and quick-fill carry over.
        Exercise(
          name: 'Seated / Lying Leg Curl',
          targetMuscle: 'Hamstrings',
          sets: 3,
          reps: '10–15',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Hamstrings'],
          secondaryMuscles: ['Gastrocnemius (Calves)'],
          targetDescription:
              'Curl your heels downward and focus on the back of your thighs.',
        ),
        Exercise(
          name: 'Standing Calf Raise',
          targetMuscle: 'Calves',
          sets: 3,
          reps: '12–20',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Gastrocnemius (Calves)'],
          secondaryMuscles: ['Soleus (Deep Calf)'],
          targetDescription:
              'Rise onto your toes and focus on contracting your calves.',
        ),
        Exercise(
          name: 'Hanging Leg Raise',
          targetMuscle: 'Abs',
          sets: 2,
          reps: '10–15',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Rectus Abdominis (Abs)'],
          secondaryMuscles: [
            'Hip Flexors (Iliopsoas)',
            'Obliques (Side Abs)',
            'Forearms (Grip)',
          ],
          targetDescription:
              'Control the movement and focus on your abdominal muscles without swinging.',
        ),
        _optionalPushUps,
        _optionalPullUps,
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
        // Pull-Ups are a regular exercise on Friday, so no extra optional
        // Pull-Ups are added to this day.
        Exercise(
          name: 'Pull-Ups',
          targetMuscle: 'Lats / Upper Back',
          isOptional: false,
          sets: 3,
          reps: '6–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Latissimus Dorsi (Lats)', 'Teres Major'],
          secondaryMuscles: ['Biceps', 'Brachialis', 'Upper Back'],
          targetDescription:
              'Pull your elbows down toward your sides and focus on your lats.',
        ),
        Exercise(
          name: 'Chest-Supported T-Bar Row',
          targetMuscle: 'Mid Back / Rhomboids',
          sets: 3,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
          ],
          secondaryMuscles: [
            'Latissimus Dorsi (Lats)',
            'Biceps',
            'Posterior Deltoids (Rear Delts)',
          ],
          targetDescription:
              'Squeeze the shoulder blades together while pulling.',
        ),
        Exercise(
          name: 'Neutral-Grip Lat Pulldown',
          targetMuscle: 'Lats',
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Latissimus Dorsi (Lats)'],
          secondaryMuscles: ['Biceps', 'Brachialis', 'Teres Major'],
          targetDescription:
              'Drive your elbows down while focusing on your lats.',
        ),
        Exercise(
          name: 'Reverse Pec Deck',
          targetMuscle: 'Rear Delts',
          sets: 3,
          reps: '12–20',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Posterior Deltoids (Rear Delts)'],
          secondaryMuscles: [
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
          ],
          targetDescription:
              'Open your arms outward and focus on the rear shoulders.',
        ),
        Exercise(
          name: 'Dumbbell Shrugs',
          targetMuscle: 'Traps',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Upper Trapezius (Upper Traps)'],
          secondaryMuscles: ['Levator Scapulae (Side of Neck)'],
          targetDescription:
              'Elevate your shoulders vertically and focus on the upper traps.',
        ),
        _optionalPushUps,
      ],
    ),

    // -------------------------------------------------------------------------
    // Saturday — Chest + Shoulders (Lower Chest Priority)
    // -------------------------------------------------------------------------
    DailyWorkout(
      weekday: DateTime.saturday,
      dayName: 'Saturday',
      title: 'Chest + Shoulders',
      exercises: [
        Exercise(
          name: 'Incline Bench Press',
          targetMuscle: 'Upper Chest',
          sets: 3,
          reps: '8–10',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Upper Chest (Clavicular Head of Pectoralis Major)',
          ],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
          targetDescription:
              'Focus on the upper chest throughout the pressing movement.',
        ),
        Exercise(
          name: 'Decline Dumbbell Press',
          targetMuscle: 'Lower Chest',
          sets: 3,
          reps: '8–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: [
            'Lower Chest Emphasis (Sternocostal Fibres of Pectoralis Major)',
          ],
          secondaryMuscles: ['Triceps', 'Anterior Deltoids (Front Delts)'],
          targetDescription: 'Focus on the lower chest while pressing upward.',
        ),
        Exercise(
          name: 'Flat Dumbbell Press',
          targetMuscle: 'Chest',
          sets: 2,
          reps: '10–12',
          intensity: ExerciseIntensity.moderate,
          primaryMuscles: ['Mid/Overall Chest (Pectoralis Major)'],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)', 'Triceps'],
          targetDescription:
              'Squeeze the chest as you press the dumbbells upward.',
        ),
        Exercise(
          name: 'Pec Deck Fly',
          targetMuscle: 'Chest',
          sets: 2,
          reps: '12–15',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Pectoralis Major (Overall Chest)'],
          secondaryMuscles: ['Anterior Deltoids (Front Delts)'],
          targetDescription:
              'Bring the arms together by contracting the chest.',
        ),
        Exercise(
          name: 'Dumbbell Lateral Raise',
          targetMuscle: 'Side Delts',
          sets: 3,
          reps: '12–20',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Lateral Deltoids (Side Delts)'],
          secondaryMuscles: [
            'Supraspinatus (Rotator Cuff)',
            'Upper Trapezius (Upper Traps)',
          ],
          targetDescription:
              'Raise your arms out to the sides to target your side shoulders.',
        ),
        Exercise(
          name: 'Reverse Pec Deck',
          targetMuscle: 'Rear Delts',
          sets: 2,
          reps: '15–20',
          intensity: ExerciseIntensity.light,
          primaryMuscles: ['Posterior Deltoids (Rear Delts)'],
          secondaryMuscles: [
            'Rhomboids (Mid Back)',
            'Middle Trapezius (Mid Traps)',
          ],
          targetDescription:
              'Open your arms outward and focus on the rear shoulders.',
        ),
        _optionalPushUps,
        _optionalPullUps,
      ],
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
      exercises: [
        _optionalPushUps,
        _optionalPullUps,
      ],
    ),
  ];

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

  /// Retrieves the scheduled [DailyWorkout] for a given [date].
  static DailyWorkout getWorkoutForDate(DateTime date) {
    return getWorkoutForWeekday(date.weekday);
  }
}
