import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/presentation/screens/exercise_pr_history_screen.dart';
import '../../../progress/domain/services/exercise_progress_calculator.dart';
import '../../../progress/presentation/widgets/exercise_progress_section.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/data/workout_session_repository.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../data/in_memory_log_repository.dart';
import '../../domain/models/workout_set.dart';
import '../../domain/services/rest_timer.dart';
import '../widgets/edit_set_dialog.dart';
import '../widgets/last_time_sets.dart';
import '../widgets/logged_set_card.dart';
import '../widgets/rep_effort_breakdown_input.dart';
import '../widgets/rest_timer_card.dart';

/// Exercise Logging screen supporting weight, total reps, and per-rep
/// Easy / Medium / Hard effort breakdown with strict sum validation,
/// plus completed-session progression graphs below logged sets.
class ExerciseLoggingScreen extends StatefulWidget {
  const ExerciseLoggingScreen({
    super.key,
    required this.exercise,
    this.sessionRepository,
  });

  final Exercise exercise;
  final WorkoutSessionRepository? sessionRepository;

  @override
  State<ExerciseLoggingScreen> createState() => _ExerciseLoggingScreenState();
}

class _ExerciseLoggingScreenState extends State<ExerciseLoggingScreen> {
  final InMemoryLogRepository _repository = InMemoryLogRepository.instance;

  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _easyController;
  late final TextEditingController _mediumController;
  late final TextEditingController _hardController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final existingSets = _repository.getSetsForExercise(widget.exercise.name);

    if (existingSets.isNotEmpty) {
      final lastSet = existingSets.last;
      final weight = lastSet.weightKg;
      _weightController = TextEditingController(
        text: weight % 1 == 0 ? weight.toInt().toString() : weight.toString(),
      );
      _repsController = TextEditingController(text: lastSet.reps.toString());
      _easyController = TextEditingController(
        text: lastSet.easyReps.toString(),
      );
      _mediumController = TextEditingController(
        text: lastSet.mediumReps.toString(),
      );
      _hardController = TextEditingController(
        text: lastSet.hardReps.toString(),
      );
    } else {
      _weightController = TextEditingController();
      _repsController = TextEditingController();
      _easyController = TextEditingController();
      _mediumController = TextEditingController();
      _hardController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _easyController.dispose();
    _mediumController.dispose();
    _hardController.dispose();
    super.dispose();
  }

  /// Most recent completed session before today that included this
  /// exercise, used for the "Last time" quick-fill.
  WorkoutSession? _lastSessionWithExercise() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo =
        widget.sessionRepository ?? InMemoryWorkoutSessionRepository.instance;
    final newestFirst = List<WorkoutSession>.from(repo.getAllSessions())
      ..sort((a, b) => b.date.compareTo(a.date));
    for (final session in newestFirst) {
      final day = DateTime(
        session.date.year,
        session.date.month,
        session.date.day,
      );
      if (day.isBefore(today) && session.hasExercise(widget.exercise.name)) {
        return session;
      }
    }
    return null;
  }

  /// Fills the inputs with a set from last time.
  void _fillFromSet(WorkoutSet set) {
    final w = set.weightKg;
    _weightController.text =
        w % 1 == 0 ? w.toInt().toString() : w.toString();
    _repsController.text = '${set.reps}';
    _easyController.text = '${set.easyReps}';
    _mediumController.text = '${set.mediumReps}';
    _hardController.text = '${set.hardReps}';
    _onInputChanged();
  }

  void _onInputChanged() {
    setState(() {
      _validationError = null;
    });
  }

  Future<void> _onAddSet() async {
    final weightText = _weightController.text.replaceAll(',', '.').trim();
    final repsText = _repsController.text.trim();

    final weight = weightText.isEmpty ? 0.0 : double.tryParse(weightText);
    final reps = int.tryParse(repsText) ?? 0;
    final easyReps = int.tryParse(_easyController.text.trim()) ?? 0;
    final mediumReps = int.tryParse(_mediumController.text.trim()) ?? 0;
    final hardReps = int.tryParse(_hardController.text.trim()) ?? 0;

    if (weight == null || weight < 0) {
      setState(() {
        _validationError = 'Please enter a valid weight (0 or greater).';
      });
      return;
    }

    final error = WorkoutSet.validateEffortBreakdown(
      totalReps: reps,
      easyReps: easyReps,
      mediumReps: mediumReps,
      hardReps: hardReps,
    );

    if (error != null) {
      setState(() {
        _validationError = error;
      });
      return;
    }

    final newSet = WorkoutSet(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      weightKg: weight,
      reps: reps,
      easyReps: easyReps,
      mediumReps: mediumReps,
      hardReps: hardReps,
    );

    setState(() {
      _validationError = null;
      _repository.addSet(widget.exercise.name, newSet);
    });
    if (RestTimer.instance.autoStart) {
      RestTimer.instance.start();
    }
    await _saveOrWarn();
  }

  /// Saves right away; tells the user if the device could not store it.
  /// Returns whether the save was confirmed.
  Future<bool> _saveOrWarn() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PersistenceService.instance.saveNow();
      return true;
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Not saved yet: ${PersistenceService.describeError(error)} '
            'It will retry automatically.',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      return false;
    }
  }

  Future<void> _onEditSet(int index, WorkoutSet set) async {
    final updated = await showModalBottomSheet<WorkoutSet>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditSetBottomSheet(
        setIndex: index + 1,
        workoutSet: set,
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _repository.updateSet(widget.exercise.name, updated);
      });
      await _saveOrWarn();
    }
  }

  Future<void> _onDeleteSet(String setId) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _repository.deleteSet(widget.exercise.name, setId);
    });
    if (!await _saveOrWarn()) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Set deleted.'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _openPrHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExercisePrHistoryScreen(
          exerciseName: widget.exercise.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sets = _repository.getSetsForExercise(widget.exercise.name);
    final hasSets = sets.isNotEmpty;
    final setCountLabel = hasSets
        ? '${sets.length} ${sets.length == 1 ? 'set' : 'sets'} logged'
        : 'No sets logged';
    final totalRepsInput = int.tryParse(_repsController.text.trim()) ?? 0;
    final lastSession = _lastSessionWithExercise();
    final progressData = ExerciseProgressCalculator.instance
        .calculateFromRepository(
      exerciseName: widget.exercise.name,
      sessionRepository:
          widget.sessionRepository ?? InMemoryWorkoutSessionRepository.instance,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        safeAreaBottom: true,
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTokens.subtleShadow,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      child: InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceXs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (widget.exercise.isOptional)
                          StatusChip(
                            label: 'OPTIONAL',
                            fontSize: 10,
                            letterSpacing: 0.5,
                            color: AppColors.textSecondary,
                            backgroundColor: AppColors.surface,
                            showBorder: true,
                          ),
                        InkWell(
                          onTap: _openPrHistory,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusPill),
                          child: StatusChip(
                            label: 'PR History',
                            icon: Icons.emoji_events_outlined,
                            color: AppColors.primary,
                            backgroundColor: AppColors.primaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                'EXERCISE',
                style: AppTypography.sectionLabel.copyWith(
                  color: AppColors.primary,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                widget.exercise.name,
                style: AppTypography.displayMedium,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.exercise.targetMuscle,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  StatusChip(
                    label: setCountLabel,
                    icon: hasSets ? Icons.check_circle_rounded : null,
                    color: hasSets ? AppColors.success : AppColors.textMuted,
                    backgroundColor: hasSets
                        ? AppColors.successContainer
                        : AppColors.surfaceElevated,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXl),
              PremiumCard(
                hasShadow: true,
                padding: AppTokens.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(
                      title: 'ADD SET',
                      useMicroLabel: true,
                      padding: EdgeInsets.only(bottom: AppTokens.spaceMd),
                    ),
                    if (lastSession != null) ...[
                      LastTimeSets(
                        sets: lastSession.getSetsForExercise(
                          widget.exercise.name,
                        ),
                        date: lastSession.date,
                        nextIndex: sets.length,
                        onPick: _fillFromSet,
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Weight (kg)',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                key: const ValueKey('weight_input'),
                                controller: _weightController,
                                onChanged: (_) => _onInputChanged(),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: false,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*[\.,]?\d{0,2}'),
                                  ),
                                ],
                                textAlign: TextAlign.center,
                                style: AppTypography.metricValue,
                                decoration:
                                    buildLoggingNumericDecoration(suffix: 'kg'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Reps',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                key: const ValueKey('total_reps_input'),
                                controller: _repsController,
                                onChanged: (_) => _onInputChanged(),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                textAlign: TextAlign.center,
                                style: AppTypography.metricValue,
                                decoration: buildLoggingNumericDecoration(
                                  suffix: 'reps',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    RepEffortBreakdownInput(
                      easyController: _easyController,
                      mediumController: _mediumController,
                      hardController: _hardController,
                      totalReps: totalRepsInput,
                      onChanged: _onInputChanged,
                      validationError: _validationError,
                      easyFieldKey: const ValueKey('easy_reps_input'),
                      mediumFieldKey: const ValueKey('medium_reps_input'),
                      hardFieldKey: const ValueKey('hard_reps_input'),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    PremiumButton(
                      label: 'Add Set',
                      icon: Icons.add_rounded,
                      onPressed: _onAddSet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              const RestTimerCard(),
              const SizedBox(height: AppTokens.space2xl),
              SectionHeader(
                title: 'CURRENT SETS (${sets.length})',
                useMicroLabel: true,
                trailingText: sets.isNotEmpty ? 'Tap to edit' : null,
              ),
              if (sets.isEmpty)
                PremiumCard(
                  hasShadow: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceLg,
                    vertical: AppTokens.spaceXl,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusMd),
                        ),
                        child: Icon(
                          Icons.fitness_center_outlined,
                          size: 22,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        'No sets logged yet',
                        style: AppTypography.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter weight, total reps, and rep effort breakdown above to log your first set.',
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < sets.length; i++)
                  LoggedSetCard(
                    setIndex: i + 1,
                    workoutSet: sets[i],
                    onEdit: () => _onEditSet(i, sets[i]),
                    onDelete: () => _onDeleteSet(sets[i].id),
                  ),
              const SizedBox(height: AppTokens.spaceXl),
              ExerciseProgressSection(data: progressData),
            ],
          ),
        ),
      ),
    );
  }
}
