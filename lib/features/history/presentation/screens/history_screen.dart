import 'package:flutter/material.dart';

import '../../../../core/animations/animated_count.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/screen_top_header.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../workouts/data/in_memory_workout_session_repository.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../domain/session_comparison.dart';
import 'compare_sessions_screen.dart';
import 'edit_workout_screen.dart';
import 'history_session_detail_screen.dart';
import '../widgets/workout_calendar.dart';
import '../../../workouts/data/workout_schedule.dart';

/// Date and number formatting shared by the history screens.
abstract final class HistoryFormats {
  static const List<String> months = [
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

  static const List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// e.g. `Thursday, Nov 12 2026`.
  static String longDate(DateTime date) =>
      '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day} ${date.year}';

  /// e.g. `Thu · Nov 12`, with the year appended when it differs from today.
  static String shortDate(DateTime date, {DateTime? relativeTo}) {
    final now = relativeTo ?? DateTime.now();
    final base =
        '${weekdays[date.weekday - 1].substring(0, 3)} · ${months[date.month - 1]} ${date.day}';
    return date.year == now.year ? base : '$base ${date.year}';
  }

  /// Compact kilogram amount: `3,240 kg`, or `12.5k kg` from 10,000 up.
  static String compactKg(double kg) {
    if (kg >= 10000) {
      final thousands = kg / 1000;
      final text = thousands >= 100
          ? thousands.round().toString()
          : thousands.toStringAsFixed(1);
      return '${text}k kg';
    }
    final whole = kg.round().toString();
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '$grouped kg';
  }
}

/// Chronological list of completed workout sessions with a lifetime summary.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Future<void> _openSession(WorkoutSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HistorySessionDetailScreen(session: session),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openEmptyDay(DateTime date) async {
    final planned = WorkoutSchedule.getWorkoutForDate(date);
    final session = WorkoutSession(
      id: WorkoutSession.sessionIdFor(date, planned.weekday),
      date: DateTime(date.year, date.month, date.day),
      weekday: planned.weekday,
      workoutName: planned.title,
      exerciseSets: const {},
    );
    final updated = await Navigator.of(context).push<WorkoutSession>(
      MaterialPageRoute(
        builder: (_) => EditWorkoutScreen(session: session),
      ),
    );
    if (updated != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _openCompare() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const CompareSessionsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final sessions = InMemoryWorkoutSessionRepository.instance.getAllSessions();
    final canCompare = SessionComparisonService.groupRoutines(sessions)
        .any((g) => g.sessions.length >= 2);
    final totalSets = sessions.fold<int>(0, (sum, s) => sum + s.totalSets);
    final totalVolume = sessions.fold<double>(
      0,
      (sum, s) =>
          sum +
          s.exerciseSets.values.fold<double>(
            0,
            (inner, sets) =>
                inner + sets.fold<double>(0, (v, set) => v + set.volume),
          ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTopHeader(eyebrow: 'HISTORY', title: 'History'),
              const SizedBox(height: AppTokens.spaceXl),
              if (sessions.isEmpty)
                const EmptyStateView(
                  icon: Icons.calendar_month_rounded,
                  title: 'No workouts yet',
                  message: 'Complete a workout from the Today tab and it will appear here.',
                )
              else ...[
                FadeSlideIn(child: _SummaryCard(
                  workoutCount: sessions.length,
                  totalSets: totalSets,
                  totalVolume: totalVolume,
                )),
                if (canCompare) ...[
                  const SizedBox(height: AppTokens.spaceMd),
                  PremiumButton(
                    label: 'Compare sessions',
                    icon: Icons.compare_arrows_rounded,
                    variant: PremiumButtonVariant.secondary,
                    onPressed: _openCompare,
                  ),
                ],
                const SizedBox(height: AppTokens.spaceXl),
                const SectionHeader(title: 'Calendar'),
                FadeSlideIn(
                  index: 1,
                  child: WorkoutCalendar(
                    sessions: sessions,
                    onOpenSession: _openSession,
                    onOpenEmptyDay: _openEmptyDay,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
                const SectionHeader(title: 'Completed Workouts'),
                for (var i = 0; i < sessions.length; i++) ...[
                  FadeSlideIn(
                    key: ValueKey('history-${sessions[i].id}'),
                    index: i + 2,
                    child: _SessionCard(
                      session: sessions[i],
                      onTap: () => _openSession(sessions[i]),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
              ],
              const SizedBox(height: AppTokens.spaceLg),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.workoutCount,
    required this.totalSets,
    required this.totalVolume,
  });

  final int workoutCount;
  final int totalSets;
  final double totalVolume;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Row(
        children: [
          _SummaryStat(
            label: 'Workouts',
            value: workoutCount.toDouble(),
            format: (v) => '${v.round()}',
          ),
          _divider(),
          _SummaryStat(
            label: 'Sets',
            value: totalSets.toDouble(),
            format: (v) => '${v.round()}',
          ),
          _divider(),
          _SummaryStat(
            label: 'Volume',
            value: totalVolume,
            format: HistoryFormats.compactKg,
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 32, color: AppColors.borderSubtle);
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.format,
  });

  final String label;

  /// Counted up from zero when the card first appears.
  final double value;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedCount(
              value: value,
              format: format,
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.onTap});

  final WorkoutSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final prCount = InMemoryAchievementRepository.instance
        .getAchievementsForSession(session.id)
        .length;
    final exerciseCount = session.exerciseSets.length;
    final dropSets = session.exerciseSets.values.fold<int>(
      0,
      (n, sets) => n + sets.where((s) => s.isDropSet).length,
    );

    return PremiumCard(
      onTap: onTap,
      hasShadow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  HistoryFormats.shortDate(session.date),
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Edit',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            session.workoutName,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              StatusChip(
                label:
                    '$exerciseCount ${exerciseCount == 1 ? 'exercise' : 'exercises'}',
              ),
              StatusChip(label: '${session.totalSets} sets'),
              if (dropSets > 0)
                StatusChip(
                  label: '$dropSets drop set${dropSets == 1 ? '' : 's'}',
                  icon: Icons.trending_down_rounded,
                  color: AppColors.warning,
                  backgroundColor: AppColors.warningContainer,
                ),
              if (prCount > 0)
                StatusChip(
                  label: '$prCount PR${prCount == 1 ? '' : 's'}',
                  icon: Icons.emoji_events_rounded,
                  color: AppColors.success,
                  backgroundColor: AppColors.successContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
