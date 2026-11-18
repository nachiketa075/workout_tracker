/// Equipment a set can be logged with.
enum ExerciseEquipment {
  dumbbell('Dumbbell', 'Dumbbell'),
  barbell('Barbell / Rod', 'Barbell');

  const ExerciseEquipment(this.label, this.historyLabel);

  /// Shown in the equipment selector.
  final String label;

  /// Used in history names, e.g. "Preacher Curl — Barbell".
  final String historyLabel;

  /// Exercises done with either dumbbells (weight per hand) or a rod
  /// (total weight).
  static const Set<String> _dumbbellOrBarbell = {'Preacher Curl'};

  /// Barbell exercises: weight can be entered as a total, or as bar + plates.
  static const Set<String> _barbellExercises = {
    'Barbell Back Squat',
    'Barbell Curl',
    'Deadlift',
    'Flat Bench Press',
    'Incline Bench Press',
  };

  /// Equipment choices offered for [exerciseName]. `null` stands for
  /// "Total weight" (the whole weight entered directly). Empty when the
  /// exercise has no equipment choice.
  static List<ExerciseEquipment?> optionsFor(String exerciseName) {
    if (_dumbbellOrBarbell.contains(exerciseName)) {
      return const [dumbbell, barbell];
    }
    if (_barbellExercises.contains(exerciseName)) return const [null, barbell];
    return const [];
  }

  /// Selector label for an option (`null` = total weight).
  static String optionLabel(ExerciseEquipment? equipment) =>
      equipment?.label ?? 'Total weight';

  /// Whether this exercise's weights mean different things per equipment
  /// (per hand vs total), so their history must be kept apart.
  static bool splitsHistory(String exerciseName) =>
      optionsFor(exerciseName).contains(dumbbell);

  /// Name under which completed sets are stored. Exercises whose equipment
  /// changes what the weight means (e.g. Preacher Curl) get one history per
  /// equipment, so records and progression never mix them; for all others
  /// it is just the exercise name.
  static String historyName(
    String exerciseName,
    ExerciseEquipment? equipment,
  ) =>
      equipment == null || !splitsHistory(exerciseName)
          ? exerciseName
          : '$exerciseName — ${equipment.historyLabel}';

  /// The exercise a [historyName] belongs to (e.g. "Preacher Curl" for
  /// "Preacher Curl — Barbell"); other names are returned unchanged.
  static String exerciseNameOf(String historyName) {
    for (final equipment in values) {
      final suffix = ' — ${equipment.historyLabel}';
      if (!historyName.endsWith(suffix)) continue;
      final name =
          historyName.substring(0, historyName.length - suffix.length);
      if (splitsHistory(name)) return name;
    }
    return historyName;
  }

  static ExerciseEquipment? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
