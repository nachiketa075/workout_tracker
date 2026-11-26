import 'package:flutter/material.dart';

import '../../../../core/persistence/persistence_service.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/domain/models/achievement.dart';
import '../../../demo/data/demo_data_service.dart';
import '../../../logging/data/in_memory_log_repository.dart';
import '../../../logging/domain/models/workout_set.dart';
import '../../../logging/presentation/widgets/set_details.dart';
import '../../../today/data/in_memory_bodyweight_repository.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../../workouts/domain/services/session_editor.dart';
import 'compare_sessions_screen.dart';
import 'edit_workout_screen.dart';
import 'history_screen.dart' show HistoryFormats;

/// Breakdown of a completed [WorkoutSession]: every exercise with its sets,
/// plus the personal records earned in that session. Workouts from the last
/// [SessionEditor.editableDays] days can be edited from here.
class HistorySessionDetailScreen extends StatefulWidget {
  const HistorySessionDetailScreen({super.key, required this.session});

  final WorkoutSession session;

  @override
  State<HistorySessionDetailScreen> createState() =>
      _HistorySessionDetailScreenState();
}

class _HistorySessionDetailScreenState
    extends State<HistorySessionDetailScreen> {
  /// The workout as last saved (it changes when the workout is edited).
  late WorkoutSession session = widget.session;

  Future<void> _openEditor() async {
    final updated = await Navigator.of(context).push<WorkoutSession>(
      MaterialPageRoute(builder: (_) => EditWorkoutScreen(session: session)),
    );
    if (updated != null && mounted) setState(() => session = updated);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this workout?'),
        content: Text(
          '${session.workoutName} on ${HistoryFormats.longDate(session.date)} '
          'and the personal records earned in it will be removed. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    InMemoryWorkoutSessionRepository.instance.deleteSession(session.id);
    // Today's sets go too, so a deleted workout never comes back from the
    // Today tab.
    InMemoryLogRepository.instance.removeSets(session.setIds);
    InMemoryAchievementRepository.instance
        .removeAchievementsForSession(session.id);
    // Rebuild every tab (Today, History, Progress) from the updated data.
    DemoDataService.instance.dataVersion.value++;
    String message = 'Deleted ${session.workoutName} workout.';
    try {
      await PersistenceService.instance.saveNow();
    } catch (error) {
      message = 'Deleted here, but not saved yet: '
          '${PersistenceService.describeError(error)} It will retry '
          'automatically.';
    }
    navigator.pop(true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final records = session.exerciseRecords;
    final prs = InMemoryAchievementRepository.instance
        .getAchievementsForSession(session.id);
    final bodyweight = InMemoryBodyweightRepository.instance.getWeightForDate(
      session.date,
    );
    // Earlier sessions of the same routine this one can be compared with.
    final previousCount = InMemoryWorkoutSessionRepository.instance
        .getAllSessions()
        .where(
          (s) =>
              s.id != session.id &&
              s.workoutDayIdentifier == session.workoutDayIdentifier &&
              s.date.isBefore(session.date),
        )
        .length;
    final totalVolume = records.fold<double>(
      0,
      (sum, record) =>
          sum + record.sets.fold<double>(0, (s, set) => s + set.volume),
    );
    final canEdit = SessionEditor.canEdit(session.date);
    final now = DateTime.now();
    final isToday = session.date.year == now.year &&
        session.date.month == now.month &&
        session.date.day == now.day;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: BackButton(color: AppColors.textPrimary),
        actions: [
          if (canEdit)
            IconButton(
              key: const ValueKey('appbar_edit_workout_button'),
              tooltip: 'Edit workout',
              icon: Icon(Icons.edit_outlined, color: AppColors.primary),
              onPressed: _openEditor,
            ),
          IconButton(
            tooltip: 'Delete workout',
            icon: Icon(Icons.delete_outline_rounded, color: AppColors.error),
            onPressed: () => _confirmDelete(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                HistoryFormats.longDate(session.date).toUpperCase(),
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
              const SizedBox(height: AppTokens.spaceMd),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  StatusChip(
                    label:
                        '${records.length} ${records.length == 1 ? 'exercise' : 'exercises'}',
                  ),
                  StatusChip(label: '${session.totalSets} sets'),
                  StatusChip(
                    label: '${HistoryFormats.compactKg(totalVolume)} volume',
                  ),
                  if (bodyweight != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusChip(
                          label:
                              'Bodyweight ${Achievement.formatWeight(bodyweight)} kg',
                        ),
                        IconButton(
                          tooltip: 'Remove bodyweight',
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                          padding: const EdgeInsets.only(left: 4),
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Remove bodyweight?'),
                                content: Text(
                                  'Remove bodyweight entry (${Achievement.formatWeight(bodyweight)} kg) for this day?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: Text(
                                      'Remove',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              InMemoryBodyweightRepository.instance.setBodyweight(
                                session.date,
                                null,
                              );
                              await PersistenceService.instance.saveNow();
                              if (mounted) setState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                ],
              ),
              if (canEdit) ...[
                const SizedBox(height: AppTokens.spaceLg),
                PremiumButton(
                  key: const ValueKey('edit_workout_button'),
                  label: 'Edit workout',
                  icon: Icons.edit_outlined,
                  variant: PremiumButtonVariant.primary,
                  onPressed: _openEditor,
                ),
              ] else ...[
                const SizedBox(height: AppTokens.spaceMd),
                Text(
                  isToday
                      ? "To change today's workout, edit its sets on the "
                          'Today tab and tap Complete Workout again.'
                      : 'Only workouts from the last '
                          '${SessionEditor.editableDays} days can be edited.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              if (previousCount > 0) ...[
                const SizedBox(height: AppTokens.spaceSm),
                PremiumButton(
                  label: 'Compare with previous sessions',
                  icon: Icons.compare_arrows_rounded,
                  variant: PremiumButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CompareSessionsScreen(
                        initialGroupId: session.workoutDayIdentifier,
                        upTo: session.date,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceXl),
              if (prs.isNotEmpty) ...[
                const SectionHeader(title: 'Personal Records'),
                PremiumCard(
                  hasShadow: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (var i = 0; i < prs.length; i++) ...[
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Container(
                              height: 1,
                              color: AppColors.borderSubtle,
                            ),
                          ),
                        _PrRow(achievement: prs[i]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
              ],
              const SectionHeader(title: 'Exercises'),
              for (var i = 0; i < records.length; i++) ...[
                if (i > 0) const SizedBox(height: AppTokens.spaceMd),
                FadeSlideIn(
                  index: i + 1,
                  child: _ExerciseRecordCard(record: records[i]),
                ),
              ],
              const SizedBox(height: AppTokens.space2xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrRow extends StatelessWidget {
  const _PrRow({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          child: Icon(
            Icons.emoji_events_rounded,
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${achievement.exerciseName} · ${achievement.type.label}',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${achievement.performanceSummary} (was ${achievement.previousBest})',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExerciseRecordCard extends StatelessWidget {
  const _ExerciseRecordCard({required this.record});

  final WorkoutExerciseRecord record;

  String _effortSummary(WorkoutSet set) {
    final parts = <String>[
      if (set.easyReps > 0) '${set.easyReps} easy',
      if (set.mediumReps > 0) '${set.mediumReps} medium',
      if (set.hardReps > 0) '${set.hardReps} hard',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record.exerciseName,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          for (var i = 0; i < record.sets.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      'Set ${i + 1}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${Achievement.formatWeight(record.sets[i].weightKg)} kg × ${record.sets[i].reps}',
                              style: AppTypography.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (record.sets[i].isDropSet) const DropSetBadge(),
                          ],
                        ),
                        if (equipmentNote(record.sets[i]) case final note?)
                          Text(
                            note,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        // Drops are part of this one set.
                        if (record.sets[i].drops.isNotEmpty)
                          DropStagesSummary(set: record.sets[i]),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Text(
                      _effortSummary(record.sets[i]),
                      textAlign: TextAlign.end,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
