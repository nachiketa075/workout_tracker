import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../workouts/domain/models/workout_session.dart';

/// Month calendar marking the days with a completed workout. Tapping a
/// marked day opens that workout; arrows move between months.
class WorkoutCalendar extends StatefulWidget {
  const WorkoutCalendar({
    super.key,
    required this.sessions,
    required this.onOpenSession,
    this.onOpenEmptyDay,
    this.today,
  });

  final List<WorkoutSession> sessions;
  final ValueChanged<WorkoutSession> onOpenSession;

  /// Called when an uncompleted day on or before today is tapped, allowing a
  /// past workout to be filled in.
  final ValueChanged<DateTime>? onOpenEmptyDay;

  /// Reference date (defaults to now; overridable in tests).
  final DateTime? today;

  @override
  State<WorkoutCalendar> createState() => _WorkoutCalendarState();
}

class _WorkoutCalendarState extends State<WorkoutCalendar> {
  late DateTime _month;

  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  static const List<String> _weekdayLetters = [
    'M', 'T', 'W', 'T', 'F', 'S', 'S',
  ];

  DateTime get _today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _month = DateTime(_today.year, _today.month);
  }

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, WorkoutSession>{};
    for (final s in widget.sessions) {
      byDay.putIfAbsent(DateTime(s.date.year, s.date.month, s.date.day), () => s);
    }
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = DateTime(_month.year, _month.month).weekday - 1;
    final workoutsThisMonth = byDay.keys
        .where((d) => d.year == _month.year && d.month == _month.month)
        .length;
    final today = DateTime(_today.year, _today.month, _today.day);
    final isCurrentMonth =
        _month.year == today.year && _month.month == today.month;

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _shiftMonth(-1),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Column(
                    key: ValueKey(_month),
                    children: [
                      Text(
                        '${_monthNames[_month.month - 1]} ${_month.year}',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$workoutsThisMonth ${workoutsThisMonth == 1 ? 'workout' : 'workouts'}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: isCurrentMonth ? null : () => _shiftMonth(1),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: isCurrentMonth
                      ? AppColors.textMuted.withAlpha(90)
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Row(
            children: [
              for (final letter in _weekdayLetters)
                Expanded(
                  child: Center(
                    child: Text(
                      letter,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Column(
              key: ValueKey(_month),
              children: [
                for (var week = 0; week * 7 < leading + daysInMonth; week++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: _buildDay(
                            week * 7 + col - leading + 1,
                            daysInMonth,
                            byDay,
                            today,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDay(
    int day,
    int daysInMonth,
    Map<DateTime, WorkoutSession> byDay,
    DateTime today,
  ) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 40);
    final date = DateTime(_month.year, _month.month, day);
    final session = byDay[date];
    final isToday = date == today;
    final trained = session != null;
    final canLogPast = !trained &&
        !date.isAfter(today) &&
        widget.onOpenEmptyDay != null;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        button: trained || canLogPast,
        label: trained
            ? 'Workout on day $day'
            : (canLogPast ? 'Log workout for day $day' : null),
        child: InkWell(
          key: ValueKey('calendar-day-$day'),
          onTap: trained
              ? () => widget.onOpenSession(session)
              : (canLogPast ? () => widget.onOpenEmptyDay!(date) : null),
          customBorder: const CircleBorder(),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: trained ? AppColors.primary : null,
              border: isToday
                  ? Border.all(color: AppColors.primary, width: 1.5)
                  : null,
            ),
            child: Text(
              '$day',
              style: AppTypography.labelMedium.copyWith(
                color: trained
                    ? AppColors.onPrimary
                    : date.isAfter(today)
                        ? AppColors.textMuted.withAlpha(110)
                        : AppColors.textSecondary,
                fontWeight: trained || isToday ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
