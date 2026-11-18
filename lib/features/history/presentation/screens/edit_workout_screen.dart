import 'package:flutter/material.dart';

import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/domain/services/personal_record_service.dart';
import '../../../demo/data/demo_data_service.dart';
import '../../../logging/data/in_memory_log_repository.dart';
import '../../../logging/domain/models/exercise_equipment.dart';
import '../../../logging/presentation/screens/exercise_logging_screen.dart';
import '../../../today/presentation/widgets/exercise_card.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/data/workout_schedule.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../../workouts/domain/services/session_editor.dart';
import 'history_screen.dart' show HistoryFormats;

/// Edits a workout from the last few days: change, add or delete sets of
/// any exercise of that day. Nothing is saved until "Save changes"; the
/// screen pops with the saved [WorkoutSession].
class EditWorkoutScreen extends StatefulWidget {
  const EditWorkoutScreen({super.key, required this.session});

  final WorkoutSession session;

  @override
  State<EditWorkoutScreen> createState() => _EditWorkoutScreenState();
}

class _EditWorkoutScreenState extends State<EditWorkoutScreen> {
  late final SessionEditor _editor = SessionEditor(widget.session);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  /// That day's planned exercises (when the workout is that day's routine),
  /// then anything else that was logged.
  List<Exercise> _exercises() {
    final session = widget.session;
    final planned = WorkoutSchedule.getWorkoutForDate(session.date);
    final sameRoutine =
        planned.weekday == session.weekday &&
        (planned.title == session.workoutName ||
            planned.previousTitles.contains(session.workoutName));
    final exercises = <Exercise>[if (sameRoutine) ...planned.exercises];
    final names = {for (final e in exercises) e.name};
    final logged = {
      ...session.exerciseSets.keys.map(ExerciseEquipment.exerciseNameOf),
      ..._editor.loggedExercises,
    };
    for (final name in logged) {
      if (names.add(name)) exercises.add(_findExercise(name));
    }
    return exercises;
  }

  static Exercise _findExercise(String name) {
    for (final day in WorkoutSchedule.weeklySchedule) {
      for (final exercise in day.exercises) {
        if (exercise.name == name) return exercise;
      }
    }
    return Exercise(name: name, targetMuscle: '');
  }

  Future<void> _openExercise(Exercise exercise) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ExerciseLoggingScreen(exercise: exercise, editor: _editor),
      ),
    );
    if (mounted) setState(() => _error = null);
  }

  Future<void> _save() async {
    if (_editor.totalSets == 0) {
      setState(() {
        _error =
            'A workout needs at least one set. To remove this workout, '
            'delete it instead.';
      });
      return;
    }
    setState(() => _saving = true);

    final updated = _editor.buildSession();
    final sessions = InMemoryWorkoutSessionRepository.instance;
    sessions.saveSession(updated);
    // If today's workout was edited, keep Today tab draft sets in sync.
    final now = DateTime.now();
    if (updated.date.year == now.year &&
        updated.date.month == now.month &&
        updated.date.day == now.day) {
      final logs = InMemoryLogRepository.instance;
      logs.clear();
      for (final entry in updated.exerciseSets.entries) {
        final exerciseName = ExerciseEquipment.exerciseNameOf(entry.key);
        for (final s in entry.value) {
          logs.addSet(exerciseName, s);
        }
      }
    }
    // Later workouts were compared with this one, so their records are
    // worked out again too.
    PersonalRecordService.instance.recalculateFrom(
      from: updated.date,
      sessionRepository: sessions,
      achievementRepository: InMemoryAchievementRepository.instance,
    );
    // Rebuild every tab (Today, History, Progress) from the updated data.
    DemoDataService.instance.dataVersion.value++;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var message = 'Saved changes to ${updated.workoutName}.';
    try {
      await PersistenceService.instance.saveNow();
    } catch (error) {
      message =
          'Changes made, but not saved yet: '
          '${PersistenceService.describeError(error)} It will retry '
          'automatically.';
    }
    navigator.pop(updated);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your changes to this workout will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final exercises = _exercises();
    final hasChanges = _editor.hasChanges;
    final totalSets = _editor.totalSets;

    return PopScope(
      canPop: !hasChanges || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard()) navigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: BackButton(color: AppColors.textPrimary),
        ),
        body: MobilePageContainer(
          safeAreaBottom: true,
          child: SingleChildScrollView(
            padding: AppTokens.responsivePagePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'EDIT WORKOUT · '
                  '${HistoryFormats.longDate(session.date).toUpperCase()}',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  session.workoutName,
                  style: AppTypography.headlineLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  'Tap an exercise to change, add or delete its sets. '
                  'Nothing is saved until you tap Save changes.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: [
                    StatusChip(
                      label: '$totalSets ${totalSets == 1 ? 'set' : 'sets'}',
                    ),
                    if (hasChanges)
                      StatusChip(
                        label: 'Unsaved changes',
                        icon: Icons.edit_outlined,
                        color: AppColors.warning,
                        backgroundColor: AppColors.warningContainer,
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceXl),
                const SectionHeader(title: 'EXERCISES', useMicroLabel: true),
                for (var i = 0; i < exercises.length; i++)
                  ExerciseCard(
                    key: ValueKey('edit_exercise_${exercises[i].name}'),
                    index: i + 1,
                    exercise: exercises[i],
                    loggedSetCount: _editor
                        .getSetsForExercise(exercises[i].name)
                        .length,
                    onTap: () => _openExercise(exercises[i]),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: AppTokens.spaceSm),
                  Text(
                    _error!,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.spaceLg),
                PremiumButton(
                  label: 'Save changes',
                  icon: Icons.check_rounded,
                  onPressed: hasChanges && !_saving ? _save : null,
                ),
                const SizedBox(height: AppTokens.spaceSm),
                PremiumButton(
                  label: 'Cancel',
                  variant: PremiumButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: AppTokens.space2xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
