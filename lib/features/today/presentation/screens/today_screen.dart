import 'package:flutter/material.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/domain/models/achievement.dart';
import '../../../achievements/domain/services/personal_record_service.dart';
import '../../../achievements/presentation/screens/achievements_screen.dart';
import '../../../bodyweight/presentation/screens/bodyweight_history_screen.dart';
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
import '../../../workouts/domain/services/progression_suggestion_service.dart';
import '../../data/in_memory_bodyweight_repository.dart';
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
  DateTime? _lastDate;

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

  @override
  void initState() {
    super.initState();
    final date = widget.selectedDate ?? DateTime.now();
    _lastDate = date;
    final savedWeight =
        InMemoryBodyweightRepository.instance.getWeightForDate(date);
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
    final currentDate = widget.selectedDate ?? DateTime.now();
    if (_lastDate == null ||
        _lastDate!.year != currentDate.year ||
        _lastDate!.month != currentDate.month ||
        _lastDate!.day != currentDate.day) {
      _lastDate = currentDate;
      final savedWeight =
          InMemoryBodyweightRepository.instance.getWeightForDate(currentDate);
      _bodyweightController.text = savedWeight != null
          ? (savedWeight % 1 == 0
              ? savedWeight.toInt().toString()
              : savedWeight.toString())
          : '';
    }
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
          content: Text('Log at least one set before completing the workout.'),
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

    final message = newPRs.isNotEmpty
        ? 'Workout "${workout.title}" completed · 🔥 New Personal Record'
        : 'Workout "${workout.title}" completed and saved!';

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildExerciseCard(
    int index,
    DailyWorkout workout,
    DateTime date,
  ) {
    final exercise = workout.exercises[index];
    return FadeSlideIn(
      index: index + 1,
      child: ExerciseCard(
      index: index + 1,
      exercise: exercise,
      comparison: ProgressionSuggestionService.instance.compareExerciseHistory(
        exerciseName:
            EquipmentPreferences.instance.historyNameFor(exercise.name),
        workoutName: workout.title,
        weekday: workout.weekday,
        currentDate: date,
        sessionRepository: InMemoryWorkoutSessionRepository.instance,
        workoutNameAliases: workout.previousTitles,
      ),
      loggedSetCount: InMemoryLogRepository.instance
          .getSetsForExercise(exercise.name)
          .length,
      onTap: () => _openExerciseLogging(exercise),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.selectedDate ?? DateTime.now();
    final DailyWorkout workout = WorkoutSchedule.getWorkoutForDate(date);
    final sessionId = _sessionKeyForDate(date, workout.weekday);
    final isCompleted =
        InMemoryWorkoutSessionRepository.instance.getSessionById(sessionId) !=
            null;
    final List<Achievement> sessionPRs = InMemoryAchievementRepository.instance
        .getAchievementsForSession(sessionId);
    final int totalPrCount =
        InMemoryAchievementRepository.instance.getAllAchievements().length;

    final int totalLoggedSets = workout.exercises.fold<int>(
      0,
      (sum, ex) =>
          sum +
          InMemoryLogRepository.instance.getSetsForExercise(ex.name).length,
    );

    final int completedExerciseCount = workout.exercises
        .where(
          (ex) => InMemoryLogRepository.instance
              .getSetsForExercise(ex.name)
              .isNotEmpty,
        )
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dashboard Hero Header
              ScreenTopHeader(
                eyebrow: 'TODAY',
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
                        : '${workout.exerciseCount} exercises',
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryContainer,
                  ),
                  if (totalLoggedSets > 0)
                    StatusChip(
                      label:
                          '$completedExerciseCount/${workout.exerciseCount} done · $totalLoggedSets ${totalLoggedSets == 1 ? 'set' : 'sets'}',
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

              // Workout Section Header
              SectionHeader(
                title: workout.isRestDay
                    ? 'OPTIONAL EXTRAS'
                    : "TODAY'S WORKOUT",
                useMicroLabel: true,
                trailingText: isCompleted
                    ? 'Completed'
                    : (completedExerciseCount > 0
                        ? '$completedExerciseCount/${workout.exerciseCount} logged'
                        : null),
              ),

              // Responsive Exercise Card List (1-column on phones, 2-column on wide screens)
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 680) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < workout.exercises.length; i++)
                          _buildExerciseCard(i, workout, date),
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (var i = 0; i < workout.exercises.length; i += 2) {
                    final hasSecond = i + 1 < workout.exercises.length;
                    rows.add(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildExerciseCard(i, workout, date),
                          ),
                          const SizedBox(width: AppTokens.spaceMd),
                          Expanded(
                            child: hasSecond
                                ? _buildExerciseCard(i + 1, workout, date)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(children: rows);
                },
              ),

              const SizedBox(height: AppTokens.spaceSm),

              // Complete Workout Action
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween(begin: 0.9, end: 1.0).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: PremiumButton(
                key: ValueKey(isCompleted),
                label:
                    isCompleted ? 'Workout Completed ✓' : 'Complete Workout',
                icon: isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                variant: isCompleted
                    ? PremiumButtonVariant.completed
                    : PremiumButtonVariant.primary,
                onPressed: () => _onCompleteWorkout(workout, date),
              ),
              ),
            ],
          ),
        ),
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
    'The exercises below are optional extras. Skip them freely.',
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
