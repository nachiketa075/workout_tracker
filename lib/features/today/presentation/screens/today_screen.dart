import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/selectable_chip.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/domain/models/achievement.dart';
import '../../../achievements/domain/services/personal_record_service.dart';
import '../../../achievements/presentation/screens/achievements_screen.dart';
import '../../../bodyweight/presentation/screens/bodyweight_history_screen.dart';
import '../../../demo/data/demo_data_service.dart';
import '../../../history/presentation/screens/edit_workout_screen.dart';
import '../../../history/presentation/screens/history_screen.dart' show HistoryFormats;
import '../../../logging/data/in_memory_log_repository.dart';
import '../../../logging/domain/models/exercise_equipment.dart';
import '../../../logging/domain/models/workout_set.dart';
import '../../../logging/domain/services/equipment_preferences.dart';
import '../../../logging/presentation/screens/exercise_logging_screen.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/data/workout_schedule.dart';
import '../../../workouts/domain/models/daily_workout.dart';
import '../../../workouts/domain/models/exercise.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../../workouts/domain/services/draft_carryover.dart';
import '../../../workouts/domain/services/progression_suggestion_service.dart';
import '../../../workouts/domain/services/session_editor.dart';
import '../../data/in_memory_bodyweight_repository.dart';
import '../../domain/today_active_day.dart';
import '../widgets/bodyweight_input_card.dart';
import '../widgets/exercise_card.dart';

/// Today screen displaying today's workout overview, bodyweight metric card,
/// exercise list cards, workout completion action, and PR celebration banner.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    this.selectedDate,
  });

  /// Optional date override for testability. If null, uses [DateTime.now()].
  final DateTime? selectedDate;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final TextEditingController _bodyweightController;
  late DateTime _activeDate;
  DateTime? _lastWidgetDate;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  DateTime get _effectiveToday {
    final base = widget.selectedDate ?? DateTime.now();
    return DateTime(base.year, base.month, base.day);
  }

  bool get _isToday =>
      _activeDate.year == _effectiveToday.year &&
      _activeDate.month == _effectiveToday.month &&
      _activeDate.day == _effectiveToday.day;

  bool get _isYesterday {
    final y = _effectiveToday.subtract(const Duration(days: 1));
    return _activeDate.year == y.year &&
        _activeDate.month == y.month &&
        _activeDate.day == y.day;
  }

  /// The day this tab was last switched to, when it is still one of the
  /// days that can be shown (today or up to a year back).
  DateTime? _rememberedDay(DateTime today) {
    final remembered = TodayActiveDay.dayFor(today);
    if (remembered == null) return null;
    final oldest = today.subtract(const Duration(days: 365));
    if (remembered.isAfter(today) || remembered.isBefore(oldest)) return null;
    return remembered;
  }

  @override
  void initState() {
    super.initState();
    final today = _effectiveToday;
    // Reopen on the day the tab was switched to: completing, logging or
    // editing a past workout rebuilds this tab from scratch, and without
    // this it would jump back to today.
    _activeDate = _rememberedDay(today) ?? today;
    _lastWidgetDate = widget.selectedDate;
    TodayActiveDay.remember(_activeDate, today: today);
    _startToday();
    final savedWeight =
        InMemoryBodyweightRepository.instance.getWeightForDate(_activeDate);
    _bodyweightController = TextEditingController(
      text: savedWeight != null
          ? (savedWeight % 1 == 0
              ? savedWeight.toInt().toString()
              : savedWeight.toString())
          : '',
    );
  }

  @override
  void didUpdateWidget(TodayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != _lastWidgetDate) {
      _lastWidgetDate = widget.selectedDate;
      if (widget.selectedDate != null) {
        _setDate(widget.selectedDate!);
      }
    }
  }

  void _shiftDate(int deltaDays) {
    final target = _activeDate.add(Duration(days: deltaDays));
    final targetDay = DateTime(target.year, target.month, target.day);
    if (targetDay.isAfter(_effectiveToday)) return;
    _setDate(targetDay);
  }

  void _goToToday() => _setDate(_effectiveToday);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _activeDate,
      firstDate: _effectiveToday.subtract(const Duration(days: 365)),
      lastDate: _effectiveToday,
    );
    if (picked != null) {
      _setDate(DateTime(picked.year, picked.month, picked.day));
    }
  }

  void _setDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    // Showing today again (e.g. the app stayed open past midnight): only
    // sets logged today count as today's.
    if (day == _effectiveToday) _startToday();
    setState(() {
      _activeDate = day;
      TodayActiveDay.remember(_activeDate, today: _effectiveToday);
      final savedWeight =
          InMemoryBodyweightRepository.instance.getWeightForDate(_activeDate);
      final text = savedWeight != null
          ? (savedWeight % 1 == 0
              ? savedWeight.toInt().toString()
              : savedWeight.toString())
          : '';
      _bodyweightController.text = text;
    });
  }

  /// Makes sure only sets logged today count as today's workout: sets left
  /// from an earlier day are saved into that day's own workout instead (see
  /// [DraftCarryover]) and the user is told. Returns whether any were moved.
  bool _startToday() {
    final moved = DraftCarryover.run(today: _effectiveToday);
    if (moved.isEmpty) return false;
    // May run while building: refresh the tabs and show the message once
    // this frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_saveQuietly());
      DemoDataService.instance.dataVersion.value++;
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(_carriedOverMessage(moved)),
          duration: const Duration(seconds: 4),
        ),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
    return true;
  }

  static String _carriedOverMessage(List<CarriedOverDraft> moved) {
    final count = moved.fold<int>(0, (sum, m) => sum + m.setCount);
    final sets = count == 1 ? '1 set' : '$count sets';
    final verb = count == 1 ? 'was' : 'were';
    if (moved.length > 1) {
      return '$sets from earlier days $verb saved to the days they were '
          'logged on.';
    }
    final only = moved.single;
    final day = HistoryFormats.shortDate(only.day);
    return only.createdWorkout
        ? "$sets logged on $day $verb saved as that day's "
            '${only.workoutName} workout.'
        : "$sets logged on $day $verb added to that day's "
            '${only.workoutName} workout.';
  }

  /// Saves now; a failure is reported by the app's save warning and the
  /// save is retried on the next change.
  static Future<void> _saveQuietly() async {
    try {
      await PersistenceService.instance.saveNow();
    } catch (_) {}
  }

  @override
  void dispose() {
    _bodyweightController.dispose();
    super.dispose();
  }

  void _onBodyweightChanged(DateTime date, String value) {
    final normalized = value.replaceAll(',', '.').trim();
    if (normalized.isEmpty) {
      InMemoryBodyweightRepository.instance.setBodyweight(date, null);
    } else {
      final parsed = double.tryParse(normalized);
      if (parsed != null && parsed > 0) {
        InMemoryBodyweightRepository.instance.setBodyweight(date, parsed);
      } else {
        InMemoryBodyweightRepository.instance.setBodyweight(date, null);
      }
    }
  }

  String _formatDate(DateTime date, String dayName) {
    final monthName = _months[date.month - 1];
    return '$dayName, $monthName ${date.day}';
  }

  Future<void> _openExerciseLogging(Exercise exercise) async {
    _startToday();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ExerciseLoggingScreen(exercise: exercise),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openBodyweightHistory(DateTime date) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BodyweightHistoryScreen()),
    );
    if (!mounted) return;
    // Today's entry may have been deleted from the history screen.
    final saved = InMemoryBodyweightRepository.instance.getWeightForDate(date);
    final text = saved == null
        ? ''
        : (saved % 1 == 0 ? saved.toInt().toString() : saved.toString());
    if (_bodyweightController.text != text) {
      _bodyweightController.text = text;
    }
    setState(() {});
  }

  Future<void> _openAchievements() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AchievementsScreen(),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  String _sessionKeyForDate(DateTime date, int weekday) =>
      WorkoutSession.sessionIdFor(date, weekday);

  Future<void> _onCompleteWorkout(DailyWorkout workout, DateTime date) async {
    // Sets left from an earlier day go to that day, never into today's.
    if (_startToday()) return;

    // Saves exactly what was logged: exercises or sets that were skipped
    // are simply not part of the workout.
    // Sets done with chosen equipment are stored under the equipment's
    // history name (e.g. "Preacher Curl — Barbell"), so history, records and
    // progression never mix equipment. Other sets keep the exercise name.
    final Map<String, List<WorkoutSet>> exerciseSets = {};
    for (final exercise in workout.exercises) {
      final sets =
          InMemoryLogRepository.instance.getSetsForExercise(exercise.name);
      for (final set in sets) {
        exerciseSets
            .putIfAbsent(
              ExerciseEquipment.historyName(exercise.name, set.equipment),
              () => [],
            )
            .add(set);
      }
    }

    if (exerciseSets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Log at least one set first. A part-done workout saves fine.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final sessionId = _sessionKeyForDate(date, workout.weekday);
    final session = WorkoutSession(
      id: sessionId,
      date: DateTime(date.year, date.month, date.day),
      weekday: workout.weekday,
      workoutName: workout.title,
      exerciseSets: exerciseSets,
    );

    InMemoryWorkoutSessionRepository.instance.saveSession(session);
    final newPRs = PersonalRecordService.instance.evaluateAndRecordSessionPRs(
      completedSession: session,
      sessionRepository: InMemoryWorkoutSessionRepository.instance,
      achievementRepository: InMemoryAchievementRepository.instance,
    );

    setState(() {});

    // Only report success once the device has confirmed the save.
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PersistenceService.instance.saveNow();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Workout completed, but it could not be saved yet: '
            '${PersistenceService.describeError(error)} It will retry '
            'automatically.',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    final setCount =
        exerciseSets.values.fold<int>(0, (sum, sets) => sum + sets.length);
    final planned = [
      for (final exercise in workout.exercises)
        if (!exercise.isOptional) exercise,
    ];
    final plannedDone = planned
        .where(
          (exercise) => InMemoryLogRepository.instance
              .getSetsForExercise(exercise.name)
              .isNotEmpty,
        )
        .length;
    final message = [
      'Saved "${workout.title}"',
      setCount == 1 ? '1 set' : '$setCount sets',
      if (plannedDone < planned.length)
        '$plannedDone/${planned.length} exercises',
      if (newPRs.isNotEmpty) '🔥 New Personal Record',
    ].join(' · ');

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<WorkoutSet> _setsForPastExercise(
    WorkoutSession? session,
    String exerciseName,
  ) {
    if (session == null) return const [];
    final direct = session.exerciseSets[exerciseName];
    if (direct != null && direct.isNotEmpty) return direct;
    for (final entry in session.exerciseSets.entries) {
      if (ExerciseEquipment.exerciseNameOf(entry.key) == exerciseName) {
        return entry.value;
      }
    }
    return const [];
  }

  Future<void> _openPastExerciseLogging(
    Exercise exercise,
    DailyWorkout workout,
    WorkoutSession? existingSession,
  ) async {
    final sessionToEdit = existingSession ??
        WorkoutSession(
          id: WorkoutSession.sessionIdFor(_activeDate, workout.weekday),
          date: DateTime(_activeDate.year, _activeDate.month, _activeDate.day),
          weekday: workout.weekday,
          workoutName: workout.title,
          exerciseSets: const {},
        );

    final editor = SessionEditor(sessionToEdit);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ExerciseLoggingScreen(
          exercise: exercise,
          editor: editor,
        ),
      ),
    );
    if (!mounted) return;

    if (editor.hasChanges) {
      if (editor.totalSets == 0) {
        if (existingSession != null) {
          InMemoryWorkoutSessionRepository.instance
              .deleteSession(existingSession.id);
          // A deleted workout's sets never come back from the Today log.
          InMemoryLogRepository.instance.removeSets(existingSession.setIds);
          InMemoryAchievementRepository.instance
              .removeAchievementsForSession(existingSession.id);
          PersonalRecordService.instance.recalculateFrom(
            from: existingSession.date,
            sessionRepository: InMemoryWorkoutSessionRepository.instance,
            achievementRepository: InMemoryAchievementRepository.instance,
          );
          DemoDataService.instance.dataVersion.value++;
          await PersistenceService.instance.saveNow();
        }
      } else {
        final updated = editor.buildSession();
        InMemoryWorkoutSessionRepository.instance.saveSession(updated);
        PersonalRecordService.instance.recalculateFrom(
          from: updated.date,
          sessionRepository: InMemoryWorkoutSessionRepository.instance,
          achievementRepository: InMemoryAchievementRepository.instance,
        );
        DemoDataService.instance.dataVersion.value++;
        await PersistenceService.instance.saveNow();
      }
      setState(() {});
    }
  }

  Future<void> _openPastWorkoutEditor(
    DailyWorkout workout,
    WorkoutSession? existingSession,
  ) async {
    final sessionToEdit = existingSession ??
        WorkoutSession(
          id: WorkoutSession.sessionIdFor(_activeDate, workout.weekday),
          date: DateTime(_activeDate.year, _activeDate.month, _activeDate.day),
          weekday: workout.weekday,
          workoutName: workout.title,
          exerciseSets: const {},
        );
    final updated = await Navigator.of(context).push<WorkoutSession>(
      MaterialPageRoute(
        builder: (_) => EditWorkoutScreen(session: sessionToEdit),
      ),
    );
    if (updated != null && mounted) {
      DemoDataService.instance.dataVersion.value++;
      setState(() {});
    }
  }

  Future<void> _confirmDeletePastWorkout(WorkoutSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this workout?'),
        content: Text(
          '${session.workoutName} on ${HistoryFormats.longDate(session.date)} '
          'and the personal records earned in it will be removed. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    InMemoryWorkoutSessionRepository.instance.deleteSession(session.id);
    // A deleted workout's sets never come back from the Today log.
    InMemoryLogRepository.instance.removeSets(session.setIds);
    InMemoryAchievementRepository.instance
        .removeAchievementsForSession(session.id);
    PersonalRecordService.instance.recalculateFrom(
      from: session.date,
      sessionRepository: InMemoryWorkoutSessionRepository.instance,
      achievementRepository: InMemoryAchievementRepository.instance,
    );
    DemoDataService.instance.dataVersion.value++;
    await PersistenceService.instance.saveNow();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted ${session.workoutName} workout.'),
          duration: const Duration(seconds: 2),
        ),
      );
      setState(() {});
    }
  }

  Widget _buildExerciseCard(
    int index,
    Exercise exercise,
    DailyWorkout workout,
    DateTime date,
    WorkoutSession? pastSession,
  ) {
    final loggedSetCount = _isToday
        ? InMemoryLogRepository.instance
            .getSetsForExercise(exercise.name)
            .length
        : _setsForPastExercise(pastSession, exercise.name).length;

    return FadeSlideIn(
      index: index + 1,
      child: ExerciseCard(
        index: index + 1,
        exercise: exercise,
        comparison:
            ProgressionSuggestionService.instance.compareExerciseHistory(
          exerciseName:
              EquipmentPreferences.instance.historyNameFor(exercise.name),
          workoutName: workout.title,
          weekday: workout.weekday,
          currentDate: date,
          sessionRepository: InMemoryWorkoutSessionRepository.instance,
          workoutNameAliases: workout.previousTitles,
        ),
        loggedSetCount: loggedSetCount,
        onTap: () {
          if (_isToday) {
            _openExerciseLogging(exercise);
          } else {
            _openPastExerciseLogging(exercise, workout, pastSession);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = _activeDate;
    final DailyWorkout workout = WorkoutSchedule.getWorkoutForDate(date);
    final sessionId = _sessionKeyForDate(date, workout.weekday);
    final allSessions =
        InMemoryWorkoutSessionRepository.instance.getAllSessions();
    final pastSession = allSessions.where((s) {
      return s.date.year == date.year &&
          s.date.month == date.month &&
          s.date.day == date.day;
    }).firstOrNull ??
        InMemoryWorkoutSessionRepository.instance.getSessionById(sessionId);

    final isCompleted = pastSession != null;
    final List<Achievement> sessionPRs = isCompleted
        ? InMemoryAchievementRepository.instance
            .getAchievementsForSession(pastSession.id)
        : const [];
    final int totalPrCount =
        InMemoryAchievementRepository.instance.getAllAchievements().length;

    // Optional extras (Push-Ups, Pull-Ups) are not listed by default: they
    // are added from the "Optional extras" card on days they are done, and
    // listed once they have sets for this day.
    bool isLogged(Exercise exercise) =>
        (_isToday &&
            InMemoryLogRepository.instance
                .getSetsForExercise(exercise.name)
                .isNotEmpty) ||
        _setsForPastExercise(pastSession, exercise.name).isNotEmpty;
    final exercises = [
      for (final exercise in workout.exercises)
        if (!exercise.isOptional || isLogged(exercise)) exercise,
    ];
    final addableExtras = [
      for (final exercise in workout.exercises)
        if (exercise.isOptional && !isLogged(exercise)) exercise,
    ];

    final int totalLoggedSets = _isToday
        ? (InMemoryLogRepository.instance.getAllSets().isNotEmpty
            ? exercises.fold<int>(
                0,
                (sum, ex) =>
                    sum +
                    InMemoryLogRepository.instance
                        .getSetsForExercise(ex.name)
                        .length,
              )
            : (pastSession?.totalSets ?? 0))
        : (pastSession?.totalSets ?? 0);

    final int completedExerciseCount = _isToday
        ? (InMemoryLogRepository.instance.getAllSets().isNotEmpty
            ? exercises
                .where(
                  (ex) => InMemoryLogRepository.instance
                      .getSetsForExercise(ex.name)
                      .isNotEmpty,
                )
                .length
            : exercises
                .where(
                  (ex) =>
                      _setsForPastExercise(pastSession, ex.name).isNotEmpty,
                )
                .length)
        : exercises
            .where(
              (ex) =>
                  _setsForPastExercise(pastSession, ex.name).isNotEmpty,
            )
            .length;

    final eyebrowText = _isToday
        ? 'TODAY'
        : (_isYesterday ? 'YESTERDAY' : 'PAST WORKOUT');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date Navigator Strip
              Container(
                margin: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const ValueKey('prev_day_button'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: AppColors.textPrimary,
                      tooltip: 'Previous day',
                      onPressed: () => _shiftDate(-1),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: _isToday
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _isToday
                                      ? 'Today · ${_months[_activeDate.month - 1]} ${_activeDate.day}'
                                      : (_isYesterday
                                          ? 'Yesterday · ${_months[_activeDate.month - 1]} ${_activeDate.day}'
                                          : HistoryFormats.shortDate(_activeDate)),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: AppTypography.labelLarge.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: _isToday
                                        ? AppColors.textPrimary
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('next_day_button'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: _activeDate.isBefore(_effectiveToday)
                          ? AppColors.textPrimary
                          : AppColors.textMuted.withValues(alpha: 0.3),
                      tooltip: 'Next day',
                      onPressed: _activeDate.isBefore(_effectiveToday)
                          ? () => _shiftDate(1)
                          : null,
                    ),
                    if (!_isToday)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          key: const ValueKey('jump_today_button'),
                          onTap: _goToToday,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusPill),
                            ),
                            child: Text(
                              'Today',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Dashboard Hero Header
              ScreenTopHeader(
                eyebrow: eyebrowText,
                subtitle: _formatDate(date, workout.dayName),
                title: workout.title,
                trailing: InkWell(
                  onTap: _openAchievements,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  child: StatusChip(
                    label: totalPrCount > 0
                        ? 'Achievements ($totalPrCount)'
                        : 'Achievements',
                    icon: Icons.emoji_events_outlined,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm + 2),

              // Exercise Count & Active Progress Summary Strip
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                children: [
                  StatusChip(
                    label: workout.isRestDay
                        ? 'Rest day'
                        : '${exercises.length} exercises',
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryContainer,
                  ),
                  // Wednesday's arm day alternates its order every week.
                  if (workout.orderLabel case final orderLabel?)
                    StatusChip(
                      key: const ValueKey('workout_order_label'),
                      label: orderLabel,
                      icon: Icons.swap_vert_rounded,
                      color: AppColors.textSecondary,
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  if (totalLoggedSets > 0)
                    StatusChip(
                      label:
                          '$completedExerciseCount/${exercises.length} done · $totalLoggedSets ${totalLoggedSets == 1 ? 'set' : 'sets'}',
                      icon: Icons.check_circle_rounded,
                      color: AppColors.success,
                      backgroundColor: AppColors.successContainer,
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Bodyweight Summary Card
              BodyweightInputCard(
                controller: _bodyweightController,
                onChanged: (val) => _onBodyweightChanged(date, val),
                onViewHistory: () => _openBodyweightHistory(date),
              ),

              // Subtle PR Celebration Card when current completed session unlocked PRs
              if (sessionPRs.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceLg),
                _PersonalRecordSummaryBanner(
                  records: sessionPRs,
                  onViewAll: _openAchievements,
                ),
              ],

              const SizedBox(height: AppTokens.space2xl),

              // Recovery guidance on rest days (exercises below are optional).
              if (workout.isRestDay) ...[
                const _RestDayCard(),
                const SizedBox(height: AppTokens.space2xl),
              ],

              // Workout Section Header (a rest day lists nothing until an
              // optional extra is added).
              if (exercises.isNotEmpty)
                SectionHeader(
                  title: workout.isRestDay
                      ? 'OPTIONAL EXTRAS'
                      : (_isToday
                          ? "TODAY'S WORKOUT"
                          : (_isYesterday
                              ? "YESTERDAY'S WORKOUT"
                              : "WORKOUT ON ${_months[_activeDate.month - 1].toUpperCase()} ${_activeDate.day}")),
                  useMicroLabel: true,
                  trailingText: isCompleted
                      ? 'Completed'
                      : (completedExerciseCount > 0
                          ? '$completedExerciseCount/${exercises.length} logged'
                          : null),
                ),

              // Responsive Exercise Card List (1-column on phones, 2-column on wide screens)
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 680) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < exercises.length; i++)
                          _buildExerciseCard(
                              i, exercises[i], workout, date, pastSession),
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (var i = 0; i < exercises.length; i += 2) {
                    final hasSecond = i + 1 < exercises.length;
                    rows.add(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildExerciseCard(
                                i, exercises[i], workout, date, pastSession),
                          ),
                          const SizedBox(width: AppTokens.spaceMd),
                          Expanded(
                            child: hasSecond
                                ? _buildExerciseCard(i + 1, exercises[i + 1],
                                    workout, date, pastSession)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(children: rows);
                },
              ),

              if (addableExtras.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSm),
                _AddExtrasCard(
                  extras: addableExtras,
                  onAdd: (exercise) => _isToday
                      ? _openExerciseLogging(exercise)
                      : _openPastExerciseLogging(
                          exercise, workout, pastSession),
                ),
                const SizedBox(height: AppTokens.spaceLg),
              ],

              const SizedBox(height: AppTokens.spaceSm),

              if (_isToday)
                // Complete Workout Action for Today
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: Tween(begin: 0.9, end: 1.0).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: PremiumButton(
                    key: ValueKey(isCompleted),
                    label: isCompleted
                        ? 'Workout Completed ✓'
                        : 'Complete Workout',
                    icon: isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    variant: isCompleted
                        ? PremiumButtonVariant.completed
                        : PremiumButtonVariant.primary,
                    onPressed: () => _onCompleteWorkout(workout, date),
                  ),
                )
              else if (isCompleted) ...[
                // Past completed workout actions: Edit or Delete
                PremiumButton(
                  key: const ValueKey('edit_past_workout_button'),
                  label: 'Edit Workout (${workout.title})',
                  icon: Icons.edit_outlined,
                  variant: PremiumButtonVariant.primary,
                  onPressed: () =>
                      _openPastWorkoutEditor(workout, pastSession),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                PremiumButton(
                  key: const ValueKey('delete_past_workout_button'),
                  label: 'Delete This Workout',
                  icon: Icons.delete_outline_rounded,
                  variant: PremiumButtonVariant.secondary,
                  onPressed: () => _confirmDeletePastWorkout(pastSession),
                ),
              ] else ...[
                // Past unlogged day: Log workout
                PremiumButton(
                  key: const ValueKey('log_past_workout_button'),
                  label: _isYesterday
                      ? 'Log Workout for Yesterday'
                      : 'Log Workout for ${_months[_activeDate.month - 1]} ${_activeDate.day}',
                  icon: Icons.add_rounded,
                  variant: PremiumButtonVariant.primary,
                  onPressed: () => _openPastWorkoutEditor(workout, null),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Adds an optional extra (Push-Ups, Pull-Ups) to the shown day: they are
/// not listed by default, only on days they are done.
class _AddExtrasCard extends StatelessWidget {
  const _AddExtrasCard({required this.extras, required this.onAdd});

  final List<Exercise> extras;
  final ValueChanged<Exercise> onAdd;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      key: const ValueKey('add_extras_card'),
      hasShadow: true,
      padding: AppTokens.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Optional extras', style: AppTypography.titleSmall),
          const SizedBox(height: 2),
          Text(
            'Add them only on days you do them.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              for (final exercise in extras)
                SelectableChip(
                  key: ValueKey('add_extra_${exercise.name}'),
                  label: exercise.name,
                  icon: Icons.add_rounded,
                  selected: false,
                  onTap: () => onAdd(exercise),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Rest-day guidance shown instead of a compulsory workout.
class _RestDayCard extends StatelessWidget {
  const _RestDayCard();

  static const _points = [
    'No compulsory weight training today.',
    'Prioritise sleep and recovery.',
    'Optional: light walking and mobility work.',
    'Optional: add push-ups or pull-ups below if you do them.',
  ];

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: AppTokens.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bedtime_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Text('Recovery day', style: AppTypography.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          for (final point in _points)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '•  $point',
                style: AppTypography.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _PersonalRecordSummaryBanner extends StatelessWidget {
  const _PersonalRecordSummaryBanner({
    required this.records,
    required this.onViewAll,
  });

  final List<Achievement> records;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onViewAll,
      hasShadow: true,
      padding: AppTokens.compactCardPadding,
      borderRadius: AppTokens.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '🔥 New Personal Record',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'View All',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          for (final pr in records)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${pr.exerciseName} · ${pr.type.label} (${pr.performanceSummary})',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
