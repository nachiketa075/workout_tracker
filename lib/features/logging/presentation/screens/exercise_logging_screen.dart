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
import '../../../../core/widgets/selectable_chip.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/presentation/screens/exercise_pr_history_screen.dart';
import '../../../progress/domain/services/exercise_progress_calculator.dart';
import '../../../progress/presentation/widgets/exercise_progress_section.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/data/workout_session_repository.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../../workouts/domain/services/session_editor.dart';
import '../../data/in_memory_log_repository.dart';
import '../../data/set_log.dart';
import '../../domain/models/drop_stage.dart';
import '../../domain/models/exercise_equipment.dart';
import '../../domain/models/workout_set.dart';
import '../../domain/services/equipment_preferences.dart';
import '../../domain/services/rest_timer.dart';
import '../widgets/edit_set_dialog.dart';
import '../widgets/last_time_sets.dart';
import '../widgets/logged_set_card.dart';
import '../widgets/rep_effort_breakdown_input.dart';
import '../widgets/rest_timer_card.dart';
import '../widgets/set_details.dart';

/// Exercise Logging screen supporting weight, total reps, and per-rep
/// Easy / Medium / Hard effort breakdown with strict sum validation,
/// plus completed-session progression graphs below logged sets.
class ExerciseLoggingScreen extends StatefulWidget {
  const ExerciseLoggingScreen({
    super.key,
    required this.exercise,
    this.sessionRepository,
    this.editor,
  });

  final Exercise exercise;
  final WorkoutSessionRepository? sessionRepository;

  /// Set when editing a past workout: sets are read from and written to
  /// this working copy instead of today's sets, and nothing is saved until
  /// the edit is saved.
  final SessionEditor? editor;

  @override
  State<ExerciseLoggingScreen> createState() => _ExerciseLoggingScreenState();
}

class _ExerciseLoggingScreenState extends State<ExerciseLoggingScreen> {
  late final SetLog _repository =
      widget.editor ?? InMemoryLogRepository.instance;

  /// Whether a past workout is being edited (see
  /// [ExerciseLoggingScreen.editor]).
  bool get _isEditingPast => widget.editor != null;

  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _easyController;
  late final TextEditingController _mediumController;
  late final TextEditingController _hardController;
  String? _validationError;

  final EquipmentPreferences _equipmentPrefs = EquipmentPreferences.instance;

  /// Equipment choices for this exercise (empty for most exercises; `null`
  /// stands for "Total weight").
  late final List<ExerciseEquipment?> _equipmentOptions;
  ExerciseEquipment? _equipment;

  /// This exercise's own bar, used instead of the default bar when on.
  bool _useCustomBar = false;
  late final TextEditingController _customBarController;

  /// Lets the default bar weight be entered here when it isn't set yet.
  late final TextEditingController _defaultBarController;
  late final bool _askForDefaultBar;

  /// Whether the set being logged is a drop set (main + drops = one set).
  bool _isDropSet = false;
  final DropStagesController _drops = DropStagesController();

  bool get _isBarbell => _equipment == ExerciseEquipment.barbell;

  /// Bar weight for the set being logged: this exercise's own bar, or the
  /// default bar weight.
  double? get _barKg => _useCustomBar
      ? parseKg(_customBarController.text)
      : _equipmentPrefs.defaultBarWeightKg ??
          parseKg(_defaultBarController.text);

  /// History matching the selected equipment (e.g. "Preacher Curl —
  /// Barbell"), so quick-fill, progress and records never mix equipment.
  String get _historyName =>
      ExerciseEquipment.historyName(widget.exercise.name, _equipment);

  @override
  void initState() {
    super.initState();
    final name = widget.exercise.name;
    final existingSets = _repository.getSetsForExercise(name);

    // Remembered equipment, default bar and this exercise's own bar.
    _equipmentOptions = ExerciseEquipment.optionsFor(name);
    // A past workout starts with the equipment its sets were done with.
    final loggedEquipment =
        existingSets.isEmpty ? null : existingSets.last.equipment;
    _equipment = _isEditingPast &&
            existingSets.isNotEmpty &&
            _equipmentOptions.contains(loggedEquipment)
        ? loggedEquipment
        : _equipmentPrefs.selectedFor(name);
    _useCustomBar = _equipmentPrefs.usesCustomBar(name);
    final customBar = _equipmentPrefs.choiceFor(name)?.customBarWeightKg;
    _customBarController = TextEditingController(
      text: customBar == null ? '' : formatKg(customBar),
    );
    _askForDefaultBar = _equipmentPrefs.defaultBarWeightKg == null;
    _defaultBarController = TextEditingController();

    if (existingSets.isNotEmpty) {
      final lastSet = existingSets.last;
      final weight = _isBarbell
          ? lastSet.plateWeightKg ?? lastSet.weightKg
          : lastSet.weightKg;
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
    _customBarController.dispose();
    _defaultBarController.dispose();
    _drops.dispose();
    super.dispose();
  }

  /// Most recent completed session before today (or before the workout
  /// being edited) that included this exercise, used for the "Last time"
  /// quick-fill.
  WorkoutSession? _lastSessionWithExercise() {
    final now = widget.editor?.original.date ?? DateTime.now();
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
      if (day.isBefore(today) &&
          session.id != widget.editor?.original.id &&
          session.hasExercise(_historyName)) {
        return session;
      }
    }
    return null;
  }

  /// Fills the inputs with a set from last time (a drop set fills its
  /// drops too).
  void _fillFromSet(WorkoutSet set) {
    final bar = _isBarbell ? set.rodWeightKg : null;
    final w = bar == null ? set.weightKg : set.weightKg - bar;
    _weightController.text =
        w % 1 == 0 ? w.toInt().toString() : w.toString();
    _repsController.text = '${set.reps}';
    _easyController.text = '${set.easyReps}';
    _mediumController.text = '${set.mediumReps}';
    _hardController.text = '${set.hardReps}';
    _isDropSet = set.isDropSet && set.drops.isNotEmpty;
    if (_isDropSet) {
      _drops.setFrom(set.drops, barKg: bar);
    } else {
      _drops.clear();
    }
    _onInputChanged();
  }

  void _onInputChanged() {
    setState(() {
      _validationError = null;
    });
  }

  void _selectEquipment(ExerciseEquipment? equipment) {
    setState(() {
      _equipment = equipment;
      _validationError = null;
    });
    // Editing a past workout leaves today's remembered equipment alone.
    if (!_isEditingPast) {
      _equipmentPrefs.setEquipment(widget.exercise.name, equipment);
    }
  }

  void _setSetType(bool isDropSet) {
    setState(() {
      _isDropSet = isDropSet;
      _validationError = null;
      if (isDropSet && _drops.length == 0) _drops.add();
    });
  }

  /// Switches between the default bar and this exercise's own bar. Never
  /// changes the default bar weight.
  void _setUseCustomBar(bool useCustom) {
    setState(() {
      _useCustomBar = useCustom;
      _validationError = null;
    });
    _equipmentPrefs.setCustomBar(
      widget.exercise.name,
      useCustom: useCustom,
      weightKg: parseKg(_customBarController.text),
    );
  }

  void _onCustomBarChanged(String text) {
    final kg = parseKg(text);
    if (kg != null && kg >= 0) {
      _equipmentPrefs.setCustomBar(
        widget.exercise.name,
        useCustom: true,
        weightKg: kg,
      );
    }
    _onInputChanged();
  }

  /// The default bar weight entered here (only shown while it isn't set).
  void _onDefaultBarChanged(String text) {
    final kg = parseKg(text);
    if (kg != null && kg >= 0) _equipmentPrefs.setDefaultBarWeight(kg);
    _onInputChanged();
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

    double? bar;
    if (_isBarbell) {
      bar = _barKg;
      if (bar == null || bar < 0) {
        setState(() {
          _validationError = _useCustomBar
              ? 'Enter this exercise\'s bar weight (0 kg or more).'
              : 'Enter the default bar weight (0 kg or more).';
        });
        return;
      }
    }

    // Main stage keeps the existing effort validation.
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

    var drops = const <DropStage>[];
    if (_isDropSet) {
      final (parsed, dropError) = _drops.read(barKg: bar);
      if (dropError != null) {
        setState(() {
          _validationError = dropError;
        });
        return;
      }
      drops = parsed;
    }

    final newSet = WorkoutSet(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      // Barbell sets store the total (bar + plates); dumbbell sets the
      // weight per hand.
      weightKg: bar == null ? weight : bar + weight,
      reps: reps,
      easyReps: easyReps,
      mediumReps: mediumReps,
      hardReps: hardReps,
      isDropSet: _isDropSet,
      drops: drops,
      equipment: _equipment,
      rodWeightKg: bar,
    );

    setState(() {
      _validationError = null;
      // The whole drop set (main + drops) is ONE logged set.
      _repository.addSet(widget.exercise.name, newSet);
      _isDropSet = false;
      _drops.clear();
    });
    if (RestTimer.instance.autoStart && !_isEditingPast) {
      RestTimer.instance.start();
    }
    await _saveOrWarn();
  }

  /// Saves right away; tells the user if the device could not store it.
  /// Returns whether the save was confirmed.
  Future<bool> _saveOrWarn() async {
    // A past workout is saved when its edit is saved.
    if (_isEditingPast) return true;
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
          exerciseName: _historyName,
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
      exerciseName: _historyName,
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
                        if (widget.editor case final editor?)
                          StatusChip(
                            key: const ValueKey('editing_past_chip'),
                            label:
                                'Editing · ${formatShortDay(editor.original.date)}',
                            icon: Icons.edit_calendar_outlined,
                            color: AppColors.warning,
                            backgroundColor: AppColors.warningContainer,
                          ),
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
                    if (_equipmentOptions.isNotEmpty) ...[
                      Text(
                        'Equipment',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceSm,
                        children: [
                          for (final option in _equipmentOptions)
                            SelectableChip(
                              key: ValueKey(
                                'equipment_${option?.name ?? 'total'}',
                              ),
                              label: ExerciseEquipment.optionLabel(option),
                              selected: _equipment == option,
                              onTap: () => _selectEquipment(option),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                    ],
                    if (lastSession != null) ...[
                      LastTimeSets(
                        sets: lastSession.getSetsForExercise(_historyName),
                        date: lastSession.date,
                        nextIndex: sets.length,
                        onPick: _fillFromSet,
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                    ],
                    SetTypeSelector(
                      isDropSet: _isDropSet,
                      onChanged: _setSetType,
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    if (_isBarbell) ...[
                      _BarWeightSection(
                        exerciseName: widget.exercise.name,
                        defaultBarKg: _equipmentPrefs.defaultBarWeightKg,
                        askForDefault: _askForDefaultBar,
                        useCustomBar: _useCustomBar,
                        customBarController: _customBarController,
                        defaultBarController: _defaultBarController,
                        onUseCustomBar: _setUseCustomBar,
                        onCustomBarChanged: _onCustomBarChanged,
                        onDefaultBarChanged: _onDefaultBarChanged,
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                    ],
                    if (_isDropSet) ...[
                      Text(
                        'MAIN',
                        style: AppTypography.sectionLabel.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                weightFieldLabel(_equipment),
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
                    if (_isBarbell) ...[
                      const SizedBox(height: AppTokens.spaceSm),
                      BarbellTotalLine(
                        rodKg: _barKg,
                        plateKg: parseKg(_weightController.text, emptyValue: 0),
                      ),
                    ],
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
                    if (_isDropSet) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      Text(
                        'DROPS',
                        style: AppTypography.sectionLabel.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      DropStagesEditor(
                        controller: _drops,
                        weightSuffix: _isBarbell
                            ? 'plates kg'
                            : _equipment == ExerciseEquipment.dumbbell
                                ? 'kg / hand'
                                : 'kg',
                        onChanged: _onInputChanged,
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceLg),
                    PremiumButton(
                      label: _isDropSet ? 'Add Drop Set' : 'Add Set',
                      icon: Icons.add_rounded,
                      onPressed: _onAddSet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              // No rest timer while filling in a past workout.
              if (!_isEditingPast) ...[
                const RestTimerCard(),
                const SizedBox(height: AppTokens.space2xl),
              ] else
                const SizedBox(height: AppTokens.spaceSm),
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

/// Bar weight for barbell sets: the default bar (set in Settings, or here
/// the first time) or this exercise's own bar.
class _BarWeightSection extends StatelessWidget {
  const _BarWeightSection({
    required this.exerciseName,
    required this.defaultBarKg,
    required this.askForDefault,
    required this.useCustomBar,
    required this.customBarController,
    required this.defaultBarController,
    required this.onUseCustomBar,
    required this.onCustomBarChanged,
    required this.onDefaultBarChanged,
  });

  final String exerciseName;
  final double? defaultBarKg;
  final bool askForDefault;
  final bool useCustomBar;
  final TextEditingController customBarController;
  final TextEditingController defaultBarController;
  final ValueChanged<bool> onUseCustomBar;
  final ValueChanged<String> onCustomBarChanged;
  final ValueChanged<String> onDefaultBarChanged;

  @override
  Widget build(BuildContext context) {
    final hintStyle = AppTypography.bodySmall.copyWith(
      color: AppColors.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bar weight',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          children: [
            SelectableChip(
              key: const ValueKey('bar_default'),
              label: defaultBarKg == null
                  ? 'Default bar'
                  : 'Default · ${formatKg(defaultBarKg!)} kg',
              selected: !useCustomBar,
              onTap: () => onUseCustomBar(false),
            ),
            SelectableChip(
              key: const ValueKey('bar_custom'),
              label: 'Custom bar',
              selected: useCustomBar,
              onTap: () => onUseCustomBar(true),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm),
        if (useCustomBar)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: KgField(
                  label: 'Custom bar weight (kg)',
                  controller: customBarController,
                  fieldKey: const ValueKey('custom_bar_input'),
                  onChanged: onCustomBarChanged,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Only for $exerciseName. Your default bar stays the same.',
                    style: hintStyle,
                  ),
                ),
              ),
            ],
          )
        else if (askForDefault)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: KgField(
                  label: 'Default bar weight (kg)',
                  controller: defaultBarController,
                  fieldKey: const ValueKey('default_bar_input'),
                  onChanged: onDefaultBarChanged,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Saved for all barbell exercises. Change it in Settings.',
                    style: hintStyle,
                  ),
                ),
              ),
            ],
          )
        else
          Text(
            'Using your default bar from Settings.',
            style: hintStyle,
          ),
      ],
    );
  }
}
